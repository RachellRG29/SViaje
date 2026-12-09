// Reglas de progreso: XP, monedas y premios de cofre.
const { ITEMS } = require('./catalogo');
const { RANGOS } = require('./cofres');

/** XP necesaria para subir del nivel n al siguiente (nivel 20 -> 500). */
const xpSiguiente = (n) => 100 + n * 20;
const NIVEL_MAX = 200;

const XP_COFRE = { comun: 20, pcomun: 35, raro: 60, especial: 90, legendario: 130, ethereal: 200 };
const MONEDAS_COFRE = { comun: 10, pcomun: 20, raro: 40, especial: 70, legendario: 110, ethereal: 160 };
const XP_SVIAJITO_EXTRA = 100;
/** Probabilidad (0-1) de que un cofre traiga un coleccionable. */
const CHANCE = { comun: 0.25, pcomun: 0.4, raro: 0.7, especial: 1, legendario: 1, ethereal: 1 };
/** Cofre que regala SViajito (%), algo mejor que uno normal; el común sigue saliendo. */
const PESOS_SVIAJITO = { comun: 40, pcomun: 38, raro: 22 };
const PESO_PREMIUM_SVIAJITO = 12;
const TIPOS_PREMIUM = new Set(RANGOS.filter((r) => r.premium).map((r) => r.tipo));

/** Suma XP y sube de nivel las veces que haga falta. */
function sumarXp(nivel, xp, ganado) {
    let n = nivel;
    let x = xp + ganado;
    while (n < NIVEL_MAX && x >= xpSiguiente(n)) {
        x -= xpSiguiente(n);
        n += 1;
    }
    if (n >= NIVEL_MAX) x = Math.min(x, xpSiguiente(NIVEL_MAX) - 1);
    return { nivel: n, xp: x, subio: n - nivel };
}

/** Sortea el tipo de cofre de SViajito. [tipoPremium]: tipo premium que le toca a un Plus. */
function cofreSViajito(tipoPremium, azar = Math.random) {
    const pesos = { ...PESOS_SVIAJITO };
    if (tipoPremium && TIPOS_PREMIUM.has(tipoPremium)) pesos[tipoPremium] = PESO_PREMIUM_SVIAJITO;
    const total = Object.values(pesos).reduce((a, b) => a + b, 0);
    let n = Math.floor(azar() * total);
    for (const [tipo, p] of Object.entries(pesos)) {
        if (n < p) return tipo;
        n -= p;
    }
    return 'comun';
}

/** Elige un coleccionable que aún no tenga (o null si no toca / ya lo tiene todo). */
function elegirPremio(tipo, premium, tiene, azar = Math.random) {
    if (azar() >= (CHANCE[tipo] ?? 0)) return null;
    const pool = [];
    for (const [clave, it] of ITEMS) {
        if (it.inicial || tiene.has(clave)) continue;
        if (it.soloPlus && !premium) continue;
        pool.push({ clave, nombre: it.nombre });
    }
    if (!pool.length) return null;
    return pool[Math.floor(azar() * pool.length)];
}

module.exports = { xpSiguiente, sumarXp, cofreSViajito, elegirPremio, XP_COFRE, MONEDAS_COFRE, XP_SVIAJITO_EXTRA, NIVEL_MAX };