const { z } = require('zod');

const SEXOS = ['Femenino', 'Masculino', 'No definido'];

// Avatares permitidos (archivos de assets/images/avatares/).
const AVATAR_INVITADO = 'avatares/t-invitado.png';
const AVATARES = new Set([
    'avatares/t-pred-h.png', 'avatares/t-pred-m.png', 'avatares/t-botanica.png',
    'avatares/t-degustadora.png', 'avatares/t-escaladora.png', 'avatares/t-bañar.png',
    'avatares/t-extrema.png', 'avatares/t-petfriendly.png', 'avatares/t-campista.png',
    'avatares/t-surfista.png', 'avatares/t-deportista.png', 'avatares/t-explorador.png',
    'avatares/t-creador-cont.png', 'avatares/t-extranjero.png', AVATAR_INVITADO,
]);
/** Avatar inicial según el sexo elegido al registrarse. */
function avatarPorSexo(sexo) {
    if (sexo === 'Femenino') return 'avatares/t-pred-m.png';
    if (sexo === 'Masculino') return 'avatares/t-pred-h.png';
    return AVATAR_INVITADO;
}
const DEPARTAMENTOS = [
    'San Salvador', 'Santa Ana', 'La Libertad', 'Sonsonate', 'Ahuachapán', 'La Paz', 'San Miguel',
    'Usulután', 'Cuscatlán', 'Chalatenango', 'Cabañas', 'San Vicente', 'La Unión', 'Morazán',
];
const COMUNES = new Set([
    '12345678', '123456789', '1234567890', 'password', 'password1', 'contraseña', 'contrasena1',
    'qwerty123', 'abcd1234', 'sviaje123', 'elsalvador', '11111111', 'iloveyou1',
]);

/** Nombre completo: 2 a 4 palabras, solo letras (con tildes/ñ), guiones o apóstrofes. */
function validarNombre(valor) {
    const n = String(valor ?? '').trim().replace(/\s+/g, ' ');
    if (!n) return 'Escribe tu nombre y apellido';
    if (n.length > 60) return 'El nombre es demasiado largo';
    if (!/^[\p{L}][\p{L}'’-]*(?: [\p{L}][\p{L}'’-]*)*$/u.test(n)) return 'El nombre solo puede tener letras';
    const palabras = n.split(' ');
    if (palabras.length < 2) return 'Escribe tu nombre y apellido';
    if (palabras.length > 4) return 'Escribe solo tu nombre y apellido';
    if (palabras.some((p) => p.length < 2)) return 'Cada nombre debe tener al menos 2 letras';
    return null;
}

/** "Nombre Apellido": 2 palabras = tal cual; 3 = primera + última; 4 = primera + tercera. */
function nombreCorto(nombre) {
    const p = nombre.trim().replace(/\s+/g, ' ').split(' ');
    const cap = (s) => s.charAt(0).toLocaleUpperCase('es') + s.slice(1).toLocaleLowerCase('es');
    const apellido = p.length === 4 ? p[2] : p[p.length - 1];
    return `${cap(p[0])} ${cap(apellido)}`;
}

function validarEmail(valor) {
    const e = String(valor ?? '').trim().toLowerCase();
    if (!e) return 'Escribe tu correo electrónico';
    if (e.length > 120 || !/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(e)) return 'El correo no es válido';
    return null;
}

/** Mínimo 8, máximo 64, mayúscula, minúscula, número, sin espacios y no común. */
function validarPassword(valor, { email = '', nombre = '' } = {}) {
    const p = String(valor ?? '');
    if (!p) return 'Escribe una contraseña';
    if (p.length < 8) return 'La contraseña debe tener al menos 8 caracteres';
    if (p.length > 64) return 'La contraseña es demasiado larga (máx. 64)';
    if (/\s/.test(p)) return 'La contraseña no puede tener espacios';
    if (!/[a-z]/.test(p)) return 'Agrega al menos una letra minúscula';
    if (!/[A-Z]/.test(p)) return 'Agrega al menos una letra mayúscula';
    if (!/\d/.test(p)) return 'Agrega al menos un número';
    if (COMUNES.has(p.toLowerCase())) return 'Esa contraseña es muy común, elige otra';
    const local = String(email).split('@')[0].toLowerCase();
    if (local.length >= 4 && p.toLowerCase().includes(local)) return 'La contraseña no debe contener tu correo';
    const primero = String(nombre).trim().split(' ')[0].toLowerCase();
    if (primero.length >= 4 && p.toLowerCase().includes(primero)) return 'La contraseña no debe contener tu nombre';
    return null;
}

function validarFecha(valor) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(String(valor ?? ''))) return 'Elige tu fecha de nacimiento';
    const d = new Date(`${valor}T00:00:00Z`);
    if (Number.isNaN(d.getTime()) || d.toISOString().slice(0, 10) !== valor) return 'La fecha no es válida';
    const hoy = new Date();
    let edad = hoy.getUTCFullYear() - d.getUTCFullYear();
    const m = hoy.getUTCMonth() - d.getUTCMonth();
    if (m < 0 || (m === 0 && hoy.getUTCDate() < d.getUTCDate())) edad--;
    if (edad < 0 || edad > 110) return 'La fecha no es válida';
    if (edad < 13) return 'Debes tener al menos 13 años para registrarte';
    return null;
}

/** Aplica validadores y devuelve { campo: mensaje } (vacío si todo bien). */
function errores(body) {
    const e = {};
    const set = (k, m) => { if (m) e[k] = m; };
    set('nombre', validarNombre(body.nombre));
    set('email', validarEmail(body.email));
    set('password', validarPassword(body.password, { email: body.email, nombre: body.nombre }));
    if (!SEXOS.includes(body.sexo)) e.sexo = 'Elige una opción';
    if (!DEPARTAMENTOS.includes(body.departamento)) e.departamento = 'Elige tu departamento';
    set('fechaNacimiento', validarFecha(body.fechaNacimiento));
    if (body.aceptaTerminos !== true) e.aceptaTerminos = 'Acepta los términos para continuar';
    return e;
}

const loginSchema = z.object({ email: z.string().max(120), password: z.string().max(200) });
const tokenSchema = z.object({ idToken: z.string().min(20).max(4000) });
const refreshSchema = z.object({ refreshToken: z.string().min(20).max(200) });

module.exports = {
    SEXOS, AVATARES, AVATAR_INVITADO, avatarPorSexo, DEPARTAMENTOS, validarNombre, nombreCorto, validarEmail, validarPassword, validarFecha,
    errores, loginSchema, tokenSchema, refreshSchema,
};