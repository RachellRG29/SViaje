// Catálogo de coleccionables y tienda. Fuente de verdad: el servidor.
// Debe coincidir con lib/tema/estado.dart y lib/pantallas/tienda/tienda.dart.
const MARCOS = [
    { id: 'azul', nombre: 'Marco azul', inicial: true },
    { id: 'azul-punteado', nombre: 'Marco azul punteado', inicial: true },
    { id: 'videojuego', nombre: 'Marco Videojuego' },
    { id: 'explorador', nombre: 'Marco Explorador', soloPlus: true },
    { id: 'hortensias', nombre: 'Marco Hortensias' },
    { id: 'pupusas', nombre: 'Marco Pupusas' },
    { id: 'futbol', nombre: 'Marco Fútbol' },
];

const FONDOS = [
    { id: 'predeterminado', nombre: 'Fondo predeterminado', inicial: true },
    { id: 'botanica', nombre: 'Fondo Botánico' },
    { id: 'playa', nombre: 'Fondo Playa' },
    { id: 'creador', nombre: 'Fondo Creador de contenido' },
];

const PAQUETES = [
    { id: 'p-botanica', nombre: 'Botánica', stickers: ['hibiscus', 'izote', 'loto', 'maquilishuat', 'orquidea', 'postal-izote', 'postal-planta', 'postal-tulipan', 'sauce-lloron', 'tulipan-rojo'] },
    { id: 'p-morado-premium', nombre: 'Morado Premium', premium: true, stickers: ['cartas-m', 'flor_1', 'helado-m', 'hortensias', 'lentes-h', 'moño-m', 'orquideas', 'postal-h', 'tulipan-m', 'vela-m'] },
    { id: 'p-playa', nombre: 'Playa', stickers: ['cartas', 'concha', 'estampa', 'flor', 'flotador', 'helado', 'lentes', 'moño', 'sol', 'tulipan', 'zandalias'] },
];

const nombreSticker = (b) => {
    if (b === 'sauce-lloron') return 'Sauce llorón';
    const t = b.replace(/[-_]/g, ' ').replace(/ [mh]$/, '');
    return t[0].toUpperCase() + t.slice(1);
};

/** clave -> { nombre, categoria, soloPlus, inicial } */
const ITEMS = new Map();
for (const m of MARCOS) ITEMS.set(`marco:${m.id}`, { nombre: m.nombre, categoria: 'marco', soloPlus: !!m.soloPlus, inicial: !!m.inicial });
for (const f of FONDOS) ITEMS.set(`fondo:${f.id}`, { nombre: f.nombre, categoria: 'fondo', soloPlus: false, inicial: !!f.inicial });
for (const p of PAQUETES) {
    for (const s of p.stickers) {
        ITEMS.set(`sticker:${p.id}/${s}`, { nombre: `${nombreSticker(s)} (${p.nombre})`, categoria: 'sticker', soloPlus: !!p.premium, inicial: false });
    }
}
const INICIALES = [...ITEMS].filter(([, v]) => v.inicial).map(([k]) => k);

const claves = (p) => p.stickers.map((s) => `sticker:${p.id}/${s}`);
const paquete = (id) => claves(PAQUETES.find((p) => p.id === id));

/** Tienda: id -> { precio, soloPlus, claves }. 'articulo:<id>' se guarda siempre. */
const ARTICULOS = {
    'av-navidad': { precio: 350, claves: [] },
    'av-campero': { precio: 420, claves: [] },
    'av-suchitoto': { precio: 380, claves: [] },
    'av-sviajito': { precio: 0, soloPlus: true, claves: [] },
    'm-pupusas': { precio: 120, claves: ['marco:pupusas'] },
    'm-futbol': { precio: 150, claves: ['marco:futbol'] },
    'm-hortensias': { precio: 180, claves: ['marco:hortensias'] },
    'm-videojuego': { precio: 200, claves: ['marco:videojuego'] },
    'm-explorador': { precio: 0, soloPlus: true, claves: ['marco:explorador'] },
    'f-botanica': { precio: 250, claves: ['fondo:botanica'] },
    'f-playa': { precio: 300, claves: ['fondo:playa'] },
    'f-creador': { precio: 300, claves: ['fondo:creador'] },
    'pk-botanica': { precio: 200, claves: paquete('p-botanica') },
    'pk-playa': { precio: 300, claves: paquete('p-playa') },
    'pk-morado': { precio: 0, soloPlus: true, claves: paquete('p-morado-premium') },
};

module.exports = { MARCOS, FONDOS, PAQUETES, ITEMS, INICIALES, ARTICULOS };