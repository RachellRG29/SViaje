/// Validaciones del lado de la app (las mismas reglas que el servidor, que es
/// quien tiene la última palabra). Devuelven el mensaje de error o null si OK.
const kSexos = ['Femenino', 'Masculino', 'No definido'];
const kDepartamentos = [
  'San Salvador',
  'Santa Ana',
  'La Libertad',
  'Sonsonate',
  'Ahuachapán',
  'La Paz',
  'San Miguel',
  'Usulután',
  'Cuscatlán',
  'Chalatenango',
  'Cabañas',
  'San Vicente',
  'La Unión',
  'Morazán',
];

const _comunes = {
  '12345678',
  '123456789',
  '1234567890',
  'password',
  'password1',
  'contraseña',
  'contrasena1',
  'qwerty123',
  'abcd1234',
  'sviaje123',
  'elsalvador',
  '11111111',
  'iloveyou1',
};

/// Nombre y apellido: 2 a 4 palabras, solo letras.
String? validarNombre(String? valor) {
  final n = (valor ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  if (n.isEmpty) return 'Escribe tu nombre y apellido';
  if (n.length > 60) return 'El nombre es demasiado largo';
  if (!RegExp(
    r"^\p{L}[\p{L}'’-]*( \p{L}[\p{L}'’-]*)*$",
    unicode: true,
  ).hasMatch(n)) {
    return 'El nombre solo puede tener letras';
  }
  final p = n.split(' ');
  if (p.length < 2) return 'Escribe tu nombre y apellido';
  if (p.length > 4) return 'Escribe solo tu nombre y apellido';
  if (p.any((x) => x.length < 2))
    return 'Cada nombre debe tener al menos 2 letras';
  return null;
}

String? validarEmail(String? valor) {
  final e = (valor ?? '').trim().toLowerCase();
  if (e.isEmpty) return 'Escribe tu correo electrónico';
  if (e.length > 120 || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(e)) {
    return 'El correo no es válido';
  }
  return null;
}

String? validarPassword(
  String? valor, {
  String email = '',
  String nombre = '',
}) {
  final p = valor ?? '';
  if (p.isEmpty) return 'Escribe una contraseña';
  if (p.length < 8) return 'La contraseña debe tener al menos 8 caracteres';
  if (p.length > 64) return 'La contraseña es demasiado larga (máx. 64)';
  if (RegExp(r'\s').hasMatch(p)) return 'La contraseña no puede tener espacios';
  if (!RegExp(r'[a-z]').hasMatch(p))
    return 'Agrega al menos una letra minúscula';
  if (!RegExp(r'[A-Z]').hasMatch(p))
    return 'Agrega al menos una letra mayúscula';
  if (!RegExp(r'\d').hasMatch(p)) return 'Agrega al menos un número';
  if (_comunes.contains(p.toLowerCase())) {
    return 'Esa contraseña es muy común, elige otra';
  }
  final low = p.toLowerCase();
  final local = email.split('@').first.toLowerCase();
  if (local.length >= 4 && low.contains(local)) {
    return 'La contraseña no debe contener tu correo';
  }
  final primero = nombre.trim().split(' ').first.toLowerCase();
  if (primero.length >= 4 && low.contains(primero)) {
    return 'La contraseña no debe contener tu nombre';
  }
  return null;
}

String? validarFecha(DateTime? d) {
  if (d == null) return 'Elige tu fecha de nacimiento';
  final hoy = DateTime.now();
  var edad = hoy.year - d.year;
  if (hoy.month < d.month || (hoy.month == d.month && hoy.day < d.day)) edad--;
  if (edad < 13) return 'Debes tener al menos 13 años para registrarte';
  if (edad > 110) return 'La fecha no es válida';
  return null;
}

String fechaIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
