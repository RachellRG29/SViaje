const { test, before, after } = require('node:test');
const assert = require('node:assert');
const fs = require('fs');
const path = require('path');
const { newDb } = require('pg-mem');
const { createApp } = require('../src/app');
const { tipoCofre } = require('../src/cofres');
const V = require('../src/validadores');

let base, pool, server;
let azarValor = 0.1; // 0.1 = siempre cae premio
const azarFijo = () => azarValor;
const call = async (m, p, body, token) => {
    const r = await fetch(base + p, {
        method: m,
        headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) },
        body: body ? JSON.stringify(body) : undefined,
    });
    return { s: r.status, j: await r.json() };
};
const ok = {
    nombre: 'María López', email: 'Maria@Correo.com', password: 'Viaje2026x', sexo: 'Femenino',
    departamento: 'San Salvador', fechaNacimiento: '2000-05-10', aceptaTerminos: true
};

before(async () => {
    const db = newDb();
    db.public.none(fs.readFileSync(path.join(__dirname, '../sql/001_schema.sql'), 'utf8'));
    db.public.none(fs.readFileSync(path.join(__dirname, '../sql/003_progreso.sql'), 'utf8'));
    const { Pool } = db.adapters.createPg();
    pool = new Pool();
    const app = createApp({
        pool, jwtSecret: 'secreto-de-prueba-largo', dev: true, limites: false, bcryptCosto: 4,
        azar: () => azarFijo(),
        verificarGoogle: async (t) => {
            if (t.startsWith('bueno')) return { sub: 'g-123', email: 'gil@gmail.com', email_verified: true, name: 'Gilberto Lizama' };
            throw new Error('mal');
        },
    });
    await new Promise((r) => { server = app.listen(0, () => { base = `http://127.0.0.1:${server.address().port}`; r(); }); });
});
after(() => server.close());

test('validadores de nombre y contraseña', () => {
    assert.ok(V.validarNombre('Juan'));
    assert.ok(V.validarNombre('Juan 3'));
    assert.ok(V.validarNombre('A B'));
    assert.ok(V.validarNombre('a b c d e'));
    assert.equal(V.validarNombre('José Ñúñez'), null);
    assert.equal(V.nombreCorto('juan carlos PÉREZ lópez'), 'Juan Pérez');
    assert.equal(V.nombreCorto('ana maría lópez'), 'Ana López');
    assert.ok(V.validarPassword('corta1A'));
    assert.ok(V.validarPassword('sinmayuscula1'));
    assert.ok(V.validarPassword('SINMINUSCULA1'));
    assert.ok(V.validarPassword('SinNumeros'));
    assert.ok(V.validarPassword('Password1'));
    assert.equal(V.validarPassword('Viaje2026x'), null);
});

test('cofres por nivel y plan', () => {
    assert.equal(tipoCofre(0, false).tipo, 'comun');
    assert.equal(tipoCofre(30, false).tipo, 'comun');
    assert.equal(tipoCofre(31, false).tipo, 'pcomun');
    assert.equal(tipoCofre(90, false).tipo, 'raro');
    assert.deepEqual(tipoCofre(100, false), { tipo: 'raro', bloqueadoPorPlan: true, tipoPremium: 'especial' });
    assert.equal(tipoCofre(100, true).tipo, 'especial');
    assert.equal(tipoCofre(150, true).tipo, 'legendario');
    assert.equal(tipoCofre(200, true).tipo, 'ethereal');
});

test('registro valida campos', async () => {
    const r = await call('POST', '/auth/register', { ...ok, nombre: 'Maria', password: 'abc' });
    assert.equal(r.s, 422);
    assert.ok(r.j.error.campos.nombre && r.j.error.campos.password);
    const t = await call('POST', '/auth/register', { ...ok, aceptaTerminos: false });
    assert.equal(t.s, 422);
});

test('registro, duplicado, login, /me, refresh con rotación', async () => {
    const r = await call('POST', '/auth/register', ok);
    assert.equal(r.s, 201);
    assert.equal(r.j.usuario.nombreCorto, 'María López');
    assert.equal(r.j.usuario.tipoCofre, 'comun');
    assert.equal(r.j.usuario.plan, 'registrado');
    assert.equal(r.j.usuario.avatar, 'avatares/t-pred-m.png'); // Femenino
    assert.equal(r.j.usuario.xpSiguiente, 100);
    assert.equal((await call('POST', '/auth/register', { ...ok, email: 'maria@correo.com' })).s, 409);

    const l = await call('POST', '/auth/login', { email: 'MARIA@correo.com', password: 'Viaje2026x' });
    assert.equal(l.s, 200);
    const me = await call('GET', '/me', null, l.j.accessToken);
    assert.equal(me.j.usuario.email, 'maria@correo.com');
    assert.equal((await call('GET', '/me')).s, 401);

    const rf = await call('POST', '/auth/refresh', { refreshToken: l.j.refreshToken });
    assert.equal(rf.s, 200);
    // reutilizar el token viejo debe fallar y revocar el nuevo
    assert.equal((await call('POST', '/auth/refresh', { refreshToken: l.j.refreshToken })).s, 401);
    assert.equal((await call('POST', '/auth/refresh', { refreshToken: rf.j.refreshToken })).s, 401);
});

test('login incorrecto y bloqueo tras 5 intentos', async () => {
    await call('POST', '/auth/register', { ...ok, email: 'bloq@correo.com' });
    for (let i = 0; i < 5; i++) {
        const r = await call('POST', '/auth/login', { email: 'bloq@correo.com', password: 'Mala12345' });
        assert.equal(r.s, 401);
        assert.equal(r.j.error.message, 'Correo o contraseña incorrectos');
    }
    const b = await call('POST', '/auth/login', { email: 'bloq@correo.com', password: 'Viaje2026x' });
    assert.equal(b.s, 423);
    assert.equal((await call('POST', '/auth/login', { email: 'noexiste@correo.com', password: 'Mala12345' })).s, 401);
});

test('Google: crea cuenta, reingresa, token malo, vincula', async () => {
    const g = await call('POST', '/auth/google', { idToken: 'bueno'.padEnd(30, 'x') });
    assert.equal(g.s, 201);
    assert.equal(g.j.usuario.nombreCorto, 'Gilberto Lizama');
    assert.equal(g.j.usuario.avatar, 'avatares/t-invitado.png');
    assert.equal((await call('POST', '/auth/google', { idToken: 'bueno'.padEnd(30, 'y') })).s, 200);
    assert.equal((await call('POST', '/auth/google', { idToken: 'malo'.padEnd(30, 'x') })).s, 401);
    const l = await call('POST', '/auth/login', { email: 'gil@gmail.com', password: 'Cualquiera1' });
    assert.equal(l.j.error.code, 'usa_google');
});

test('premium: cofres especiales y ruta protegida', async () => {
    const l = await call('POST', '/auth/login', { email: 'maria@correo.com', password: 'Viaje2026x' });
    const t = l.j.accessToken;
    assert.equal((await call('GET', '/premium/ping', null, t)).s, 403);
    const a = await call('POST', '/dev/plan', { plan: 'registrado', nivel: 100 }, t);
    assert.equal(a.j.usuario.tipoCofre, 'raro');
    assert.equal(a.j.usuario.cofrePremiumBloqueado, true);
    const b = await call('POST', '/dev/plan', { plan: 'premium', nivel: 100 }, t);
    assert.equal(b.j.usuario.tipoCofre, 'especial');
    assert.equal((await call('GET', '/premium/ping', null, t)).s, 200);
});

test('avatar por sexo y cambio de avatar', async () => {
    const h = await call('POST', '/auth/register', { ...ok, email: 'hombre@correo.com', sexo: 'Masculino' });
    assert.equal(h.j.usuario.avatar, 'avatares/t-pred-h.png');
    const n = await call('POST', '/auth/register', { ...ok, email: 'nd@correo.com', sexo: 'No definido' });
    assert.equal(n.j.usuario.avatar, 'avatares/t-invitado.png');
    assert.equal((await call('POST', '/auth/register', { ...ok, email: 'otro@correo.com', sexo: 'Otro' })).s, 422);

    const t = h.j.accessToken;
    const c = await call('PATCH', '/me/avatar', { avatar: 'avatares/t-surfista.png' }, t);
    assert.equal(c.j.usuario.avatar, 'avatares/t-surfista.png');
    assert.equal((await call('PATCH', '/me/avatar', { avatar: '../../etc/passwd' }, t)).s, 422);
    assert.equal((await call('GET', '/me', null, t)).j.usuario.avatar, 'avatares/t-surfista.png');
    assert.equal((await call('PATCH', '/me/avatar', { avatar: 'avatares/t-surfista.png' })).s, 401);
});

// ------------------------------------------------------------ progreso
const nuevo = async (email, extra = {}) => {
    const r = await call('POST', '/auth/register', { ...ok, email, ...extra });
    return r.j.accessToken;
};

test('progreso nuevo: monedas, colección vacía y marco/fondo por defecto', async () => {
    const t = await nuevo('prog1@correo.com');
    const r = await call('GET', '/me/progreso', null, t);
    assert.equal(r.s, 200);
    assert.deepEqual(r.j.progreso.coleccion, []);
    assert.equal(r.j.progreso.marcoSel, 'azul');
    assert.equal(r.j.progreso.fondoSel, 'predeterminado');
    assert.equal(r.j.progreso.monedas, 500);
    assert.equal((await call('GET', '/me/progreso')).s, 401);
});

test('cofre del mapa: premio, XP, monedas y subir de nivel', async () => {
    const t = await nuevo('prog2@correo.com');
    azarValor = 0.1;
    const a = await call('POST', '/cofres/abrir', { origen: 'mapa' }, t);
    assert.equal(a.s, 200);
    assert.equal(a.j.tipoCofre, 'comun');
    assert.ok(a.j.premio && a.j.premio.clave);
    assert.equal(a.j.xpGanada, 20);
    assert.equal(a.j.usuario.xp, 20);
    assert.equal(a.j.usuario.monedas, 510);
    assert.ok(a.j.progreso.coleccion.includes(a.j.premio.clave));
    // sin suerte no hay premio
    azarValor = 0.99;
    const b = await call('POST', '/cofres/abrir', { origen: 'mapa' }, t);
    assert.equal(b.j.premio, null);
    assert.equal(b.j.usuario.xp, 40);
    // 100 de XP suben el nivel 0 -> 1
    for (let i = 0; i < 2; i++) await call('POST', '/cofres/abrir', { origen: 'mapa' }, t);
    const c = await call('POST', '/cofres/abrir', { origen: 'mapa' }, t);
    assert.equal(c.j.usuario.nivel, 1);
    assert.equal(c.j.subioNivel, 1);
    assert.equal((await call('POST', '/cofres/abrir', { origen: 'otro' }, t)).s, 422);
    assert.equal((await call('POST', '/cofres/abrir', { origen: 'mapa' })).s, 401);
});

test('un registrado nunca recibe marcos/stickers Plus de un cofre', async () => {
    const t = await nuevo('prog3@correo.com');
    await call('POST', '/dev/plan', { plan: 'registrado', nivel: 100 }, t);
    azarValor = 0.5; // siempre cae premio (raro 70 %)
    for (let i = 0; i < 12; i++) {
        const r = await call('POST', '/cofres/abrir', { origen: 'mapa' }, t);
        azarValor = (azarValor + 0.137) % 0.69;
        if (r.j.premio) {
            assert.ok(!r.j.premio.clave.includes('p-morado-premium'), r.j.premio.clave);
            assert.notEqual(r.j.premio.clave, 'marco:explorador');
        }
    }
    azarValor = 0.1;
});

test('SViajito: llegada, un cofre por año y reclamo', async () => {
    const t = await nuevo('prog4@correo.com');
    assert.equal((await call('POST', '/cofres/abrir', { origen: 'sviajito' }, t)).s, 409); // sin llegada
    azarValor = 0.0;
    const l = await call('POST', '/cofres/sviajito/llegada', {}, t);
    assert.equal(l.s, 200);
    assert.equal(l.j.tipoCofre, 'comun');
    const l2 = await call('POST', '/cofres/sviajito/llegada', {}, t); // idempotente
    assert.equal(l2.j.tipoCofre, 'comun');
    azarValor = 0.99;
    const a = await call('POST', '/cofres/abrir', { origen: 'sviajito' }, t);
    assert.equal(a.s, 200);
    assert.equal(a.j.tipoCofre, 'comun');
    assert.equal(a.j.xpGanada, 120); // 20 + 100 extra
    assert.equal((await call('POST', '/cofres/abrir', { origen: 'sviajito' }, t)).s, 409); // ya reclamado
    azarValor = 0.1;
});

test('tienda: compra, saldo, duplicado, plus y recarga de prueba', async () => {
    const t = await nuevo('prog5@correo.com');
    const a = await call('POST', '/tienda/comprar', { articulo: 'm-pupusas' }, t);
    assert.equal(a.s, 200);
    assert.equal(a.j.usuario.monedas, 380);
    assert.ok(a.j.progreso.coleccion.includes('marco:pupusas'));
    assert.equal((await call('POST', '/tienda/comprar', { articulo: 'm-pupusas' }, t)).s, 409);
    assert.equal((await call('POST', '/tienda/comprar', { articulo: 'inventado' }, t)).s, 404);
    assert.equal((await call('POST', '/tienda/comprar', { articulo: 'm-explorador' }, t)).s, 403);
    const b = await call('POST', '/tienda/comprar', { articulo: 'pk-botanica' }, t);
    assert.equal(b.s, 200);
    assert.equal(b.j.usuario.monedas, 180);
    assert.ok(b.j.progreso.coleccion.includes('sticker:p-botanica/loto'));
    // no alcanza: nada se entrega ni se cobra
    const c = await call('POST', '/tienda/comprar', { articulo: 'f-playa' }, t);
    assert.equal(c.s, 402);
    const me = await call('GET', '/me/progreso', null, t);
    assert.equal(me.j.progreso.monedas, 180);
    assert.ok(!me.j.progreso.coleccion.includes('fondo:playa'));
    assert.ok(!me.j.progreso.coleccion.includes('articulo:f-playa'));
    await call('POST', '/dev/monedas', { cantidad: 500 }, t);
    assert.equal((await call('POST', '/tienda/comprar', { articulo: 'f-playa' }, t)).s, 200);
});

test('elegir marco y fondo: solo los desbloqueados', async () => {
    const t = await nuevo('prog6@correo.com');
    assert.equal((await call('PATCH', '/me/personalizacion', { marco: 'azul-punteado' }, t)).s, 200);
    assert.equal((await call('PATCH', '/me/personalizacion', { marco: 'pupusas' }, t)).s, 403);
    assert.equal((await call('PATCH', '/me/personalizacion', { fondo: 'playa' }, t)).s, 403);
    await call('POST', '/tienda/comprar', { articulo: 'f-playa' }, t);
    const r = await call('PATCH', '/me/personalizacion', { fondo: 'playa' }, t);
    assert.equal(r.s, 200);
    assert.equal(r.j.progreso.fondoSel, 'playa');
    assert.equal(r.j.progreso.marcoSel, 'azul-punteado');
});

test('intercambio: valida dueño, categoría y repetidos', async () => {
    const t = await nuevo('prog7@correo.com');
    await call('POST', '/tienda/comprar', { articulo: 'f-botanica' }, t);
    await call('PATCH', '/me/personalizacion', { fondo: 'botanica' }, t);
    assert.equal((await call('POST', '/coleccion/intercambiar', { mia: 'fondo:playa', suya: 'fondo:creador' }, t)).s, 403); // no es mío
    assert.equal((await call('POST', '/coleccion/intercambiar', { mia: 'fondo:botanica', suya: 'sticker:p-playa/sol' }, t)).s, 422); // otra categoría
    assert.equal((await call('POST', '/coleccion/intercambiar', { mia: 'fondo:botanica', suya: 'sticker:p-morado-premium/vela-m' }, t)).s, 422);
    const r = await call('POST', '/coleccion/intercambiar', { mia: 'fondo:botanica', suya: 'fondo:creador' }, t);
    assert.equal(r.s, 200);
    assert.ok(r.j.progreso.coleccion.includes('fondo:creador'));
    assert.ok(!r.j.progreso.coleccion.includes('fondo:botanica'));
    assert.equal(r.j.progreso.fondoSel, 'predeterminado'); // el que tenía puesto se entregó
    assert.equal((await call('POST', '/coleccion/intercambiar', { mia: 'fondo:predeterminado', suya: 'fondo:playa' }, t)).s, 422);
});