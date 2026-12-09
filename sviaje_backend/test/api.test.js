const { test, before, after } = require('node:test');
const assert = require('node:assert');
const fs = require('fs');
const path = require('path');
const { newDb } = require('pg-mem');
const { createApp } = require('../src/app');
const { tipoCofre } = require('../src/cofres');
const V = require('../src/validadores');

let base, pool, server;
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
    const { Pool } = db.adapters.createPg();
    pool = new Pool();
    const app = createApp({
        pool, jwtSecret: 'secreto-de-prueba-largo', dev: true, limites: false, bcryptCosto: 4,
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