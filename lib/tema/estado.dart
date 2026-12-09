import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Un avatar elegible. [archivo] es relativo a assets/images/.
class AvatarInfo {
  final String archivo;
  final String nombre;
  const AvatarInfo(this.archivo, this.nombre);
}

/// Todos los avatares (el orden es el de la pantalla "Elige tu personaje").
const kAvatares = <AvatarInfo>[
  AvatarInfo('avatares/t-pred-h.png', 'Turista predeterminado'),
  AvatarInfo('avatares/t-pred-m.png', 'Turista predeterminada'),
  AvatarInfo('avatares/t-botanica.png', 'Turista botánica'),
  AvatarInfo('avatares/t-degustadora.png', 'Turista degustadora'),
  AvatarInfo('avatares/t-escaladora.png', 'Turista escaladora'),
  AvatarInfo('avatares/t-bañar.png', 'Turista bañar'),
  AvatarInfo('avatares/t-extrema.png', 'Turista extrema'),
  AvatarInfo('avatares/t-petfriendly.png', 'Turista petfriendly'),
  AvatarInfo('avatares/t-campista.png', 'Turista campista'),
  AvatarInfo('avatares/t-surfista.png', 'Turista surfista'),
  AvatarInfo('avatares/t-deportista.png', 'Turista deportista'),
  AvatarInfo('avatares/t-explorador.png', 'Turista explorador'),
  AvatarInfo('avatares/t-creador-cont.png', 'Turista creador de contenido'),
  AvatarInfo('avatares/t-extranjero.png', 'Turista extranjero'),
  AvatarInfo('avatares/t-invitado.png', 'Turista invitado'),
];

/// Avatar elegido, compartido por toda la app (home, navbar y perfil).
final ValueNotifier<AvatarInfo> avatarSel = ValueNotifier<AvatarInfo>(
  kAvatares.last,
);

// ------------------------------------------------------------- coleccionables
//
// Marcos, fondos y stickers se consiguen de dos formas:
//   · jugando: cofres y retos (Coleccion.premiar)
//   · al instante: comprándolos en la tienda (Coleccion.desbloquear...)
// [desbloqueado] = viene desbloqueado desde el inicio. Todo lo demás se abre
// con [desbloqueados] (en memoria; luego vendrá de la cuenta en el servidor).

/// Claves desbloqueadas: 'marco:<id>', 'fondo:<id>', 'sticker:<id>'.
final ValueNotifier<Set<String>> desbloqueados = ValueNotifier<Set<String>>(
  <String>{},
);

/// Marco del avatar. Los dos primeros son los predeterminados de la app y se
/// dibujan con código ([color]); los demás son imágenes en assets/images/marcos/.
class MarcoInfo {
  final String id;
  final String nombre;
  final String? archivo; // relativo a assets/images/
  final Color? color; // solo para los marcos dibujados
  final bool punteado;
  final bool desbloqueado; // viene desbloqueado desde el inicio
  final bool soloPlus; // exclusivo de miembros Plus
  const MarcoInfo(
    this.id, {
    this.nombre = '',
    this.archivo,
    this.color,
    this.punteado = false,
    this.desbloqueado = false,
    this.soloPlus = false,
  });
}

/// Orden = el de "Mis marcos" en el perfil. Solo los 2 primeros vienen abiertos.
const kMarcos = <MarcoInfo>[
  MarcoInfo(
    'azul',
    nombre: 'Marco azul',
    color: Color(0xFF1E56CD),
    desbloqueado: true,
  ),
  MarcoInfo(
    'azul-punteado',
    nombre: 'Marco azul punteado',
    color: Color(0xFF1E56CD),
    punteado: true,
    desbloqueado: true,
  ),
  MarcoInfo(
    'videojuego',
    nombre: 'Marco Videojuego',
    archivo: 'marcos/m-videojuego.png',
  ),
  MarcoInfo(
    'explorador',
    nombre: 'Marco Explorador',
    archivo: 'marcos/m-explorador.png',
    soloPlus: true,
  ),
  MarcoInfo(
    'hortensias',
    nombre: 'Marco Hortensias',
    archivo: 'marcos/m-hortensias.png',
  ),
  MarcoInfo(
    'pupusas',
    nombre: 'Marco Pupusas',
    archivo: 'marcos/m-pupusas.png',
  ),
  MarcoInfo('futbol', nombre: 'Marco Fútbol', archivo: 'marcos/m-futbol.png'),
];

/// Fondo de la cabecera del perfil. El primero es el predeterminado.
class FondoInfo {
  final String id;
  final String nombre;
  final String archivo; // relativo a assets/images/
  final bool desbloqueado; // viene desbloqueado desde el inicio
  const FondoInfo(
    this.id,
    this.archivo, {
    this.nombre = '',
    this.desbloqueado = false,
  });
}

const kFondos = <FondoInfo>[
  FondoInfo(
    'predeterminado',
    'fondosPerfil/bg-predeterminados.png',
    nombre: 'Fondo predeterminado',
    desbloqueado: true,
  ),
  FondoInfo(
    'botanica',
    'fondosPerfil/bg-botanica.png',
    nombre: 'Fondo Botánico',
  ),
  FondoInfo('playa', 'fondosPerfil/bg-playa.png', nombre: 'Fondo Playa'),
  FondoInfo(
    'creador',
    'fondosPerfil/bg-creador-c.png',
    nombre: 'Fondo Creador de contenido',
  ),
];

/// Un sticker. Todos empiezan bloqueados: se ganan en cofres y retos, o se
/// compra el paquete completo en la tienda.
class StickerInfo {
  final String id;
  final String archivo; // relativo a assets/images/
  final String nombre;
  const StickerInfo(this.id, this.archivo, this.nombre);
}

/// Un paquete de stickers (la tienda los vende completos).
class PaqueteStickers {
  final String id; // = nombre de la carpeta en assets/images/stickers/
  final String nombre;
  final String portada; // relativo a assets/images/
  final bool premium; // solo para miembros Plus
  final List<StickerInfo> stickers;
  const PaqueteStickers(
    this.id,
    this.nombre,
    this.portada,
    this.stickers, {
    this.premium = false,
  });
}

/// "postal-izote" -> "Postal izote"; quita el sufijo -m / -h (variantes).
String _nombreSticker(String base) {
  const especiales = {'sauce-lloron': 'Sauce llorón'};
  if (especiales.containsKey(base)) return especiales[base]!;
  var t = base.replaceAll(RegExp(r'[-_]'), ' ');
  t = t.replaceAll(RegExp(r' [mh]$'), '');
  return t[0].toUpperCase() + t.substring(1);
}

/// [archivos] = nombres de los .png de la carpeta, sin la extensión.
PaqueteStickers _paquete(
  String id,
  String nombre,
  String portada,
  List<String> archivos, {
  bool premium = false,
}) => PaqueteStickers(id, nombre, 'stickers/$id/$portada.png', [
  for (final a in archivos)
    StickerInfo('$id/$a', 'stickers/$id/$a.png', _nombreSticker(a)),
], premium: premium);

/// Los 3 paquetes (carpetas en assets/images/stickers/).
final kPaquetes = <PaqueteStickers>[
  _paquete('p-botanica', 'Botánica', 'orquidea', [
    'hibiscus',
    'izote',
    'loto',
    'maquilishuat',
    'orquidea',
    'postal-izote',
    'postal-planta',
    'postal-tulipan',
    'sauce-lloron',
    'tulipan-rojo',
  ]),
  _paquete('p-morado-premium', 'Morado Premium', 'orquideas', [
    'cartas-m',
    'flor_1',
    'helado-m',
    'hortensias',
    'lentes-h',
    'moño-m',
    'orquideas',
    'postal-h',
    'tulipan-m',
    'vela-m',
  ], premium: true),
  _paquete('p-playa', 'Playa', 'sol', [
    'cartas',
    'concha',
    'estampa',
    'flor',
    'flotador',
    'helado',
    'lentes',
    'moño',
    'sol',
    'tulipan',
    'zandalias',
  ]),
];

/// Lógica de la colección: qué está abierto y cómo se abre.
class Coleccion {
  static bool marco(MarcoInfo m) =>
      m.desbloqueado || desbloqueados.value.contains('marco:${m.id}');
  static bool fondo(FondoInfo f) =>
      f.desbloqueado || desbloqueados.value.contains('fondo:${f.id}');
  static bool sticker(StickerInfo s) =>
      desbloqueados.value.contains('sticker:${s.id}');

  /// Cuántos stickers de [p] ya tiene.
  static int tiene(PaqueteStickers p) => p.stickers.where(sticker).length;
  static bool completo(PaqueteStickers p) => tiene(p) == p.stickers.length;

  static void desbloquear(Iterable<String> claves) {
    desbloqueados.value = {...desbloqueados.value, ...claves};
  }

  /// Compra de un paquete: abre todos sus stickers.
  static void desbloquearPaquete(String id) {
    for (final p in kPaquetes) {
      if (p.id == id) {
        desbloquear([for (final s in p.stickers) 'sticker:${s.id}']);
      }
    }
  }

  /// Intercambio: se entrega [mia] y se recibe [suya].
  static void intercambiar(String mia, String suya) {
    final s = {...desbloqueados.value}..remove(mia);
    desbloqueados.value = s..add(suya);
  }

  static void reiniciar() => desbloqueados.value = <String>{};

  /// Probabilidad (0-1) de que un cofre de este tipo traiga un coleccionable.
  static const _chance = {
    'comun': 0.25,
    'pcomun': 0.40,
    'raro': 0.70,
    'especial': 1.0,
    'legendario': 1.0,
    'ethereal': 1.0,
  };

  /// Premio de un cofre: abre al azar un marco, fondo o sticker que aún no
  /// tenga. Devuelve su nombre (o null si no tocó nada o ya lo tiene todo).
  static String? premiar(
    String tipoCofre, {
    bool premium = false,
    math.Random? azar,
  }) {
    final r = azar ?? math.Random();
    if (r.nextDouble() >= (_chance[tipoCofre] ?? 0)) return null;
    final premios = <(String, String)>[
      for (final m in kMarcos)
        if (!marco(m) && (premium || !m.soloPlus)) ('marco:${m.id}', m.nombre),
      for (final f in kFondos)
        if (!fondo(f)) ('fondo:${f.id}', f.nombre),
      for (final p in kPaquetes)
        if (premium || !p.premium)
          for (final s in p.stickers)
            if (!sticker(s)) ('sticker:${s.id}', '${s.nombre} (${p.nombre})'),
    ];
    if (premios.isEmpty) return null;
    final g = premios[r.nextInt(premios.length)];
    desbloquear([g.$1]);
    return g.$2;
  }
}

/// Marco y fondo elegidos (en memoria; luego se guardarán en la cuenta).
final ValueNotifier<MarcoInfo> marcoSel = ValueNotifier<MarcoInfo>(
  kMarcos.first,
);
final ValueNotifier<FondoInfo> fondoSel = ValueNotifier<FondoInfo>(
  kFondos.first,
);
