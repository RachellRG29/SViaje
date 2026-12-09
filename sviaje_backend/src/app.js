const crypto = require('crypto');
const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const rateLimit = require('express-rate-limit');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { OAuth2Client } = require('google-auth-library');
const V = require('./validadores');
const { tipoCofre } = require('./cofres');
const { ITEMS, INICIALES, ARTICULOS } = require('./catalogo');
const P = require('./progreso');

const ACCESS_MIN = 15;
const REFRESH_DIAS = 30;
const MAX_INTENTOS = 5;
const BLOQUEO_MIN = 15;
const BCRYPT_COSTO = 12;
const xpSiguiente = P.xpSiguiente;
const MAX_APERTURAS_DIA = 40;
// Hash falso para igualar el tiempo de respuesta cuando el correo no existe.
const HASH_FALSO = bcrypt.hashSync('no-existe', 4);

class ApiError extends Error {
    constructor(status, code, message, campos) {
        super(message);
        Object.assign(this, { status, code, campos });
    }
}
const sha = (s) => crypto.createHash('sha256').update(s).digest('hex');
const asyncH = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

function createApp({ pool, jwtSecret, googleClientId, dev = false, verificarGoogle, limites = true, bcryptCosto = BCRYPT_COSTO, azar = Math.random }) {
    if (!jwtSecret || jwtSecret.length < 16) throw new Error('JWT_SECRET debe tener al menos 16 caracteres');
    const app = express();
    app.disable('x-powered-by');
    app.set('trust proxy', 1);
    app.use(helmet());
    app.use(cors());
    app.use(express.json({ limit: '20kb' }));

    const google = new OAuth2Client();
    const verificarIdToken = verificarGoogle || (async (idToken) => {
        const t = await google.verifyIdToken({ idToken, audience: googleClientId });
        return t.getPayload();
    });

    const limAuth = limites
        ? rateLimit({
            windowMs: 15 * 60 * 1000, limit: 30, standardHeaders: true, legacyHeaders: false,
            handler: (_q, _r, next) => next(new ApiError(429, 'demasiados_intentos', 'Demasiados intentos. Espera unos minutos.'))
        })
        : (_q, _r, n) => n();

    // ---------------------------------------------------------------- helpers
    const publico = (u) => {
        const premium = u.plan === 'premium' && (!u.premium_hasta || new Date(u.premium_hasta) > new Date());
        const c = tipoCofre(u.nivel, premium);
        return {
            id: u.id,
            nombre: u.nombre_completo,
            nombreCorto: u.nombre_corto,
            email: u.email,
            plan: premium ? 'premium' : 'registrado',
            nivel: u.nivel,
            xp: u.xp,
            xpSiguiente: xpSiguiente(u.nivel),
            avatar: u.avatar || V.AVATAR_INVITADO,
            monedas: u.monedas,
            tipoCofre: c.tipo,
            cofrePremiumBloqueado: c.bloqueadoPorPlan,
            tipoCofrePremium: c.tipoPremium,
        };
    };

    const emitirTokens = async (u) => {
        const accessToken = jwt.sign({ sub: u.id }, jwtSecret, { expiresIn: `${ACCESS_MIN}m` });
        const refreshToken = crypto.randomBytes(40).toString('hex');
        await pool.query(
            'INSERT INTO refresh_tokens (id, usuario_id, token_hash, expira_en) VALUES ($1,$2,$3,$4)',
            [crypto.randomUUID(), u.id, sha(refreshToken), new Date(Date.now() + REFRESH_DIAS * 864e5)],
        );
        return { accessToken, refreshToken, expiraEnSegundos: ACCESS_MIN * 60 };
    };

    const respuestaSesion = async (u, status, res) => {
        res.status(status).json({ usuario: publico(u), ...(await emitirTokens(u)) });
    };

    const porEmail = async (email) =>
        (await pool.query('SELECT * FROM usuarios WHERE email = $1', [email])).rows[0];

    // ------------------------------------------------------------------ auth
    app.get('/salud', (_q, r) => r.json({ ok: true }));

    app.post('/auth/register', limAuth, asyncH(async (req, res) => {
        const b = req.body || {};
        const campos = V.errores(b);
        if (Object.keys(campos).length) {
            throw new ApiError(422, 'validacion', Object.values(campos)[0], campos);
        }
        const email = b.email.trim().toLowerCase();
        if (await porEmail(email)) {
            throw new ApiError(409, 'email_en_uso', 'Ese correo ya tiene una cuenta. Inicia sesión.', { email: 'Ese correo ya está registrado' });
        }
        const nombre = b.nombre.trim().replace(/\s+/g, ' ');
        const hash = await bcrypt.hash(b.password, bcryptCosto);
        let u;
        try {
            u = (await pool.query(
                `INSERT INTO usuarios (id, nombre_completo, nombre_corto, email, password_hash, sexo, departamento, fecha_nacimiento, avatar)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9) RETURNING *`,
                [crypto.randomUUID(), nombre, V.nombreCorto(nombre), email, hash, b.sexo, b.departamento, b.fechaNacimiento, V.avatarPorSexo(b.sexo)],
            )).rows[0];
        } catch (e) {
            if (e.code === '23505') throw new ApiError(409, 'email_en_uso', 'Ese correo ya tiene una cuenta. Inicia sesión.', { email: 'Ese correo ya está registrado' });
            throw e;
        }
        await respuestaSesion(u, 201, res);
    }));

    app.post('/auth/login', limAuth, asyncH(async (req, res) => {
        const p = V.loginSchema.safeParse(req.body);
        if (!p.success) throw new ApiError(422, 'validacion', 'Escribe tu correo y contraseña');
        const email = p.data.email.trim().toLowerCase();
        if (V.validarEmail(email)) throw new ApiError(422, 'validacion', 'El correo no es válido', { email: 'El correo no es válido' });
        if (!p.data.password) throw new ApiError(422, 'validacion', 'Escribe tu contraseña', { password: 'Escribe tu contraseña' });

        const u = await porEmail(email);
        if (u && u.bloqueado_hasta && new Date(u.bloqueado_hasta) > new Date()) {
            const min = Math.ceil((new Date(u.bloqueado_hasta) - Date.now()) / 60000);
            throw new ApiError(423, 'cuenta_bloqueada', `Demasiados intentos fallidos. Intenta de nuevo en ${min} min.`);
        }
        const ok = await bcrypt.compare(p.data.password, u?.password_hash || HASH_FALSO);
        if (!u || !u.password_hash || !ok) {
            if (u) {
                const n = u.intentos_fallidos + 1;
                await pool.query(
                    'UPDATE usuarios SET intentos_fallidos=$1, bloqueado_hasta=$2 WHERE id=$3',
                    [n >= MAX_INTENTOS ? 0 : n, n >= MAX_INTENTOS ? new Date(Date.now() + BLOQUEO_MIN * 60000) : null, u.id],
                );
            }
            if (u && !u.password_hash) {
                throw new ApiError(401, 'usa_google', 'Esta cuenta se creó con Google. Usa “Inicia con Google”.');
            }
            throw new ApiError(401, 'credenciales', 'Correo o contraseña incorrectos');
        }
        await pool.query('UPDATE usuarios SET intentos_fallidos=0, bloqueado_hasta=NULL WHERE id=$1', [u.id]);
        await respuestaSesion(u, 200, res);
    }));

    app.post('/auth/google', limAuth, asyncH(async (req, res) => {
        const p = V.tokenSchema.safeParse(req.body);
        if (!p.success) throw new ApiError(422, 'validacion', 'Falta el token de Google');
        let info;
        try { info = await verificarIdToken(p.data.idToken); } catch { info = null; }
        if (!info || !info.sub || !info.email) throw new ApiError(401, 'google_invalido', 'No pudimos verificar tu cuenta de Google');
        if (info.email_verified === false) throw new ApiError(401, 'google_no_verificado', 'Tu correo de Google no está verificado');

        const email = info.email.toLowerCase();
        let u = (await pool.query('SELECT * FROM usuarios WHERE google_id=$1', [info.sub])).rows[0];
        let status = 200;
        if (!u) {
            u = await porEmail(email);
            if (u) { // misma persona con correo ya registrado: se vincula Google
                u = (await pool.query('UPDATE usuarios SET google_id=$1, actualizado_en=now() WHERE id=$2 RETURNING *', [info.sub, u.id])).rows[0];
            } else {
                let nombre = String(info.name || '').trim().replace(/\s+/g, ' ');
                if (V.validarNombre(nombre)) nombre = `${info.given_name || 'Viajero'} ${info.family_name || 'SViaje'}`.trim();
                if (V.validarNombre(nombre)) nombre = 'Viajero SViaje';
                u = (await pool.query(
                    `INSERT INTO usuarios (id, nombre_completo, nombre_corto, email, google_id) VALUES ($1,$2,$3,$4,$5) RETURNING *`,
                    [crypto.randomUUID(), nombre, V.nombreCorto(nombre), email, info.sub],
                )).rows[0];
                status = 201;
            }
        }
        await respuestaSesion(u, status, res);
    }));

    // Rotación: cada refresh token sirve una sola vez; reutilizarlo revoca todas las sesiones.
    app.post('/auth/refresh', limAuth, asyncH(async (req, res) => {
        const p = V.refreshSchema.safeParse(req.body);
        if (!p.success) throw new ApiError(401, 'sesion_expirada', 'Tu sesión expiró. Inicia sesión de nuevo.');
        const row = (await pool.query('SELECT * FROM refresh_tokens WHERE token_hash=$1', [sha(p.data.refreshToken)])).rows[0];
        if (!row || new Date(row.expira_en) < new Date()) throw new ApiError(401, 'sesion_expirada', 'Tu sesión expiró. Inicia sesión de nuevo.');
        if (row.revocado_en) {
            await pool.query('UPDATE refresh_tokens SET revocado_en=now() WHERE usuario_id=$1 AND revocado_en IS NULL', [row.usuario_id]);
            throw new ApiError(401, 'sesion_expirada', 'Tu sesión expiró. Inicia sesión de nuevo.');
        }
        await pool.query('UPDATE refresh_tokens SET revocado_en=now() WHERE id=$1', [row.id]);
        const u = (await pool.query('SELECT * FROM usuarios WHERE id=$1', [row.usuario_id])).rows[0];
        if (!u) throw new ApiError(401, 'sesion_expirada', 'Tu sesión expiró. Inicia sesión de nuevo.');
        await respuestaSesion(u, 200, res);
    }));

    app.post('/auth/logout', asyncH(async (req, res) => {
        const t = req.body?.refreshToken;
        if (typeof t === 'string' && t.length < 200) {
            await pool.query('UPDATE refresh_tokens SET revocado_en=now() WHERE token_hash=$1 AND revocado_en IS NULL', [sha(t)]);
        }
        res.json({ ok: true });
    }));

    // ------------------------------------------------------------- protegido
    const auth = asyncH(async (req, _res, next) => {
        const h = req.headers.authorization || '';
        const t = h.startsWith('Bearer ') ? h.slice(7) : '';
        try {
            const { sub } = jwt.verify(t, jwtSecret);
            const u = (await pool.query('SELECT * FROM usuarios WHERE id=$1', [sub])).rows[0];
            if (!u) throw new Error('sin usuario');
            req.usuario = u;
            next();
        } catch {
            next(new ApiError(401, 'no_autorizado', 'Inicia sesión para continuar'));
        }
    });
    const soloPremium = (req, _res, next) => {
        if (publico(req.usuario).plan !== 'premium') return next(new ApiError(403, 'requiere_premium', 'Esta función es para miembros Plus'));
        next();
    };

    app.get('/me', auth, (req, res) => res.json({ usuario: publico(req.usuario) }));

    app.patch('/me/avatar', auth, asyncH(async (req, res) => {
        const a = req.body?.avatar;
        if (typeof a !== 'string' || !V.AVATARES.has(a)) throw new ApiError(422, 'validacion', 'Ese avatar no existe');
        const u = (await pool.query('UPDATE usuarios SET avatar=$1, actualizado_en=now() WHERE id=$2 RETURNING *', [a, req.usuario.id])).rows[0];
        res.json({ usuario: publico(u) });
    }));


    // ------------------------------------------------------ progreso y colección
    const premiumDe = (u) => publico(u).plan === 'premium';

    /** Ejecuta [fn] dentro de una transacción (todo o nada). */
    const tx = async (fn) => {
        const c = await pool.connect();
        try {
            await c.query('BEGIN');
            const r = await fn(c);
            await c.query('COMMIT');
            return r;
        } catch (e) {
            try { await c.query('ROLLBACK'); } catch { /* ya cerrada */ }
            throw e;
        } finally {
            c.release();
        }
    };

    const clavesDe = async (db, id) =>
        (await db.query('SELECT clave FROM coleccion WHERE usuario_id=$1', [id])).rows.map((r) => r.clave);

    const progresoDe = async (db, u) => ({
        coleccion: await clavesDe(db, u.id),
        marcoSel: u.marco_sel,
        fondoSel: u.fondo_sel,
        monedas: u.monedas,
    });

    /** Lo que la persona tiene = lo guardado + lo que viene abierto desde el inicio. */
    const tieneDe = async (db, id) => new Set([...INICIALES, ...(await clavesDe(db, id))]);

    app.get('/me/progreso', auth, asyncH(async (req, res) => {
        res.json({ usuario: publico(req.usuario), progreso: await progresoDe(pool, req.usuario) });
    }));

    // Elegir marco y fondo del perfil (solo los que ya tiene).
    app.patch('/me/personalizacion', auth, asyncH(async (req, res) => {
        const { marco, fondo } = req.body || {};
        const tiene = await tieneDe(pool, req.usuario.id);
        let m = req.usuario.marco_sel;
        let f = req.usuario.fondo_sel;
        if (marco !== undefined) {
            if (typeof marco !== 'string' || !tiene.has(`marco:${marco}`)) throw new ApiError(403, 'bloqueado', 'Ese marco aún no es tuyo');
            m = marco;
        }
        if (fondo !== undefined) {
            if (typeof fondo !== 'string' || !tiene.has(`fondo:${fondo}`)) throw new ApiError(403, 'bloqueado', 'Ese fondo aún no es tuyo');
            f = fondo;
        }
        const u = (await pool.query('UPDATE usuarios SET marco_sel=$1, fondo_sel=$2, actualizado_en=now() WHERE id=$3 RETURNING *', [m, f, req.usuario.id])).rows[0];
        res.json({ usuario: publico(u), progreso: await progresoDe(pool, u) });
    }));

    // SViajito llegó al destino: el servidor sortea el cofre (una vez al año).
    app.post('/cofres/sviajito/llegada', auth, asyncH(async (req, res) => {
        const u = req.usuario;
        const anio = new Date().getFullYear();
        const row = (await pool.query('SELECT * FROM eventos_sviajito WHERE usuario_id=$1 AND anio=$2', [u.id, anio])).rows[0];
        const premium = premiumDe(u);
        const c = tipoCofre(u.nivel, premium);
        const sorteo = () => P.cofreSViajito(premium ? c.tipo : null, azar);
        if (row && row.reclamado && !dev) {
            throw new ApiError(409, 'evento_reclamado', 'Ya acompañaste a SViajito este año. ¡Vuelve el próximo!');
        }
        if (!row) {
            const tipo = sorteo();
            await pool.query('INSERT INTO eventos_sviajito (usuario_id, anio, tipo) VALUES ($1,$2,$3)', [u.id, anio, tipo]);
            return res.json({ tipoCofre: tipo });
        }
        if (row.reclamado) { // solo en desarrollo: permite repetir el evento
            const tipo = sorteo();
            await pool.query('UPDATE eventos_sviajito SET tipo=$1, reclamado=false WHERE usuario_id=$2 AND anio=$3', [tipo, u.id, anio]);
            return res.json({ tipoCofre: tipo });
        }
        res.json({ tipoCofre: row.tipo });
    }));

    // Abrir un cofre: el servidor decide el premio, la XP y las monedas.
    app.post('/cofres/abrir', auth, asyncH(async (req, res) => {
        const origen = req.body?.origen;
        if (origen !== 'mapa' && origen !== 'sviajito') throw new ApiError(422, 'validacion', 'Origen de cofre no válido');
        const u0 = req.usuario;
        const hoy = (await pool.query('SELECT count(*)::int AS n FROM aperturas WHERE usuario_id=$1 AND creado_en > $2', [u0.id, new Date(Date.now() - 864e5)])).rows[0].n;
        if (hoy >= MAX_APERTURAS_DIA) throw new ApiError(429, 'limite_diario', 'Ya abriste muchos cofres hoy. Sigue explorando mañana.');

        const out = await tx(async (db) => {
            const premium = premiumDe(u0);
            let tipo;
            if (origen === 'sviajito') {
                const anio = new Date().getFullYear();
                const ev = (await db.query('UPDATE eventos_sviajito SET reclamado=true WHERE usuario_id=$1 AND anio=$2 AND reclamado=false RETURNING tipo', [u0.id, anio])).rows[0];
                if (!ev) throw new ApiError(409, 'sin_evento', 'No hay un cofre de SViajito por reclamar.');
                tipo = ev.tipo;
            } else {
                tipo = tipoCofre(u0.nivel, premium).tipo;
            }
            const tiene = await tieneDe(db, u0.id);
            const premio = P.elegirPremio(tipo, premium, tiene, azar);
            if (premio) {
                await db.query('INSERT INTO coleccion (usuario_id, clave, origen) VALUES ($1,$2,$3) ON CONFLICT DO NOTHING', [u0.id, premio.clave, 'cofre']);
            }
            const xpGanada = (P.XP_COFRE[tipo] || 10) + (origen === 'sviajito' ? P.XP_SVIAJITO_EXTRA : 0);
            const monedasGanadas = P.MONEDAS_COFRE[tipo] || 5;
            const n = P.sumarXp(u0.nivel, u0.xp, xpGanada);
            const u = (await db.query(
                'UPDATE usuarios SET nivel=$1, xp=$2, monedas=monedas+$3, actualizado_en=now() WHERE id=$4 RETURNING *',
                [n.nivel, n.xp, monedasGanadas, u0.id],
            )).rows[0];
            await db.query('INSERT INTO aperturas (id, usuario_id, origen, tipo, premio, xp, monedas) VALUES ($1,$2,$3,$4,$5,$6,$7)',
                [crypto.randomUUID(), u0.id, origen, tipo, premio?.clave ?? null, xpGanada, monedasGanadas]);
            return { tipo, premio, xpGanada, monedasGanadas, subioNivel: n.subio, u, progreso: await progresoDe(db, u) };
        });
        res.json({
            tipoCofre: out.tipo,
            premio: out.premio,
            xpGanada: out.xpGanada,
            monedasGanadas: out.monedasGanadas,
            subioNivel: out.subioNivel,
            usuario: publico(out.u),
            progreso: out.progreso,
        });
    }));

    // Tienda: el servidor cobra y entrega (precio y plan salen del catálogo, no de la app).
    app.post('/tienda/comprar', auth, asyncH(async (req, res) => {
        const id = req.body?.articulo;
        const a = typeof id === 'string' && Object.hasOwn(ARTICULOS, id) ? ARTICULOS[id] : null;
        if (!a) throw new ApiError(404, 'no_encontrado', 'Ese artículo no existe');
        if (a.soloPlus && !premiumDe(req.usuario)) throw new ApiError(403, 'requiere_premium', 'Este artículo es para miembros Plus');
        const out = await tx(async (db) => {
            const saldo = (await db.query('SELECT monedas FROM usuarios WHERE id=$1', [req.usuario.id])).rows[0].monedas;
            if (saldo < a.precio) throw new ApiError(402, 'monedas_insuficientes', `Te faltan ${a.precio - saldo} monedas`);
            const nuevo = await db.query('INSERT INTO coleccion (usuario_id, clave, origen) VALUES ($1,$2,$3) ON CONFLICT DO NOTHING', [req.usuario.id, `articulo:${id}`, 'compra']);
            if (!nuevo.rowCount) throw new ApiError(409, 'ya_lo_tienes', 'Ya tienes este artículo');
            for (const k of a.claves) {
                await db.query('INSERT INTO coleccion (usuario_id, clave, origen) VALUES ($1,$2,$3) ON CONFLICT DO NOTHING', [req.usuario.id, k, 'compra']);
            }
            const r = await db.query('UPDATE usuarios SET monedas=monedas-$1::int, actualizado_en=now() WHERE id=$2 AND monedas>=$1::int RETURNING *', [a.precio, req.usuario.id]);
            if (!r.rows[0]) throw new ApiError(402, 'monedas_insuficientes', 'No te alcanzan las monedas'); // carrera: la transacción se revierte
            return { u: r.rows[0], progreso: await progresoDe(db, r.rows[0]) };
        });
        res.json({ usuario: publico(out.u), progreso: out.progreso });
    }));

    // Intercambio de coleccionables (arte = fondos, stickers). Das uno y recibes otro.
    app.post('/coleccion/intercambiar', auth, asyncH(async (req, res) => {
        const { mia, suya } = req.body || {};
        const a = ITEMS.get(mia);
        const b = ITEMS.get(suya);
        if (!a || !b || a.inicial || b.inicial || a.categoria !== b.categoria || !['fondo', 'sticker'].includes(a.categoria) || mia === suya) {
            throw new ApiError(422, 'validacion', 'Ese intercambio no es válido');
        }
        if (b.soloPlus && !premiumDe(req.usuario)) throw new ApiError(403, 'requiere_premium', 'Ese coleccionable es para miembros Plus');
        const out = await tx(async (db) => {
            const tiene = await tieneDe(db, req.usuario.id);
            if (!tiene.has(mia)) throw new ApiError(403, 'bloqueado', 'No tienes lo que quieres ofrecer');
            if (tiene.has(suya)) throw new ApiError(409, 'ya_lo_tienes', 'Ya tienes ese coleccionable');
            await db.query('DELETE FROM coleccion WHERE usuario_id=$1 AND clave=$2', [req.usuario.id, mia]);
            await db.query('INSERT INTO coleccion (usuario_id, clave, origen) VALUES ($1,$2,$3)', [req.usuario.id, suya, 'intercambio']);
            let u = req.usuario;
            if (mia === `fondo:${u.fondo_sel}`) {
                u = (await db.query("UPDATE usuarios SET fondo_sel='predeterminado' WHERE id=$1 RETURNING *", [u.id])).rows[0];
            }
            return { u, progreso: await progresoDe(db, u) };
        });
        res.json({ usuario: publico(out.u), progreso: out.progreso });
    }));

    // Ejemplo de ruta que ya queda protegida por plan (se usará para cofres especiales, etc.)
    app.get('/premium/ping', auth, soloPremium, (_q, res) => res.json({ ok: true }));

    // SOLO DESARROLLO: cambiar plan/nivel para probar cofres. No existe en producción.
    if (dev) {
        app.post('/dev/monedas', auth, asyncH(async (req, res) => {
            const n = Number.isInteger(req.body?.cantidad) ? Math.max(0, Math.min(10000, req.body.cantidad)) : 100;
            const u = (await pool.query('UPDATE usuarios SET monedas=monedas+$1 WHERE id=$2 RETURNING *', [n, req.usuario.id])).rows[0];
            res.json({ usuario: publico(u), progreso: await progresoDe(pool, u) });
        }));
        app.post('/dev/plan', auth, asyncH(async (req, res) => {
            const plan = req.body?.plan === 'premium' ? 'premium' : 'registrado';
            const nivel = Number.isInteger(req.body?.nivel) ? Math.max(0, Math.min(200, req.body.nivel)) : req.usuario.nivel;
            const xp = Number.isInteger(req.body?.xp) ? Math.max(0, req.body.xp) : req.usuario.xp;
            const u = (await pool.query('UPDATE usuarios SET plan=$1, nivel=$2, xp=$3 WHERE id=$4 RETURNING *', [plan, nivel, xp, req.usuario.id])).rows[0];
            res.json({ usuario: publico(u) });
        }));
    }

    app.use((_q, _r, next) => next(new ApiError(404, 'no_encontrado', 'Ruta no encontrada')));
    // eslint-disable-next-line no-unused-vars
    app.use((err, _q, res, _n) => {
        if (err instanceof ApiError) {
            return res.status(err.status).json({ error: { code: err.code, message: err.message, campos: err.campos } });
        }
        if (err.type === 'entity.parse.failed') {
            return res.status(400).json({ error: { code: 'json_invalido', message: 'Solicitud inválida' } });
        }
        console.error(err);
        res.status(500).json({ error: { code: 'error_interno', message: 'Algo salió mal. Intenta de nuevo.' } });
    });
    return app;
}

module.exports = { createApp, ApiError };