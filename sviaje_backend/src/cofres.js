// Tipo de cofre según nivel (0-200) y plan. Fuente de verdad: el servidor.
// Registrado: comun, pcomun, raro. Premium desbloquea además: especial, legendario, ethereal.
const RANGOS = [
    { tipo: 'comun', hasta: 30, premium: false },
    { tipo: 'pcomun', hasta: 60, premium: false },
    { tipo: 'raro', hasta: 90, premium: false },
    { tipo: 'especial', hasta: 120, premium: true },
    { tipo: 'legendario', hasta: 160, premium: true },
    { tipo: 'ethereal', hasta: 200, premium: true },
];

function tipoCofre(nivel, esPremium) {
    const n = Math.max(0, Math.min(200, Number(nivel) || 0));
    const r = RANGOS.find((x) => n <= x.hasta);
    if (r.premium && !esPremium) {
        return { tipo: 'raro', bloqueadoPorPlan: true, tipoPremium: r.tipo };
    }
    return { tipo: r.tipo, bloqueadoPorPlan: false, tipoPremium: null };
}

module.exports = { tipoCofre, RANGOS };