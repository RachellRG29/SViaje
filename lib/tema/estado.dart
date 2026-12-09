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
/// Por ahora vive en memoria; cuando haya backend se guardará en la cuenta.
final ValueNotifier<AvatarInfo> avatarSel = ValueNotifier<AvatarInfo>(
  kAvatares.last,
);

// ------------------------------------------------------------- coleccionables
//
// Marcos, fondos y stickers se DESBLOQUEAN de dos formas:
//   1. Ganándolos: al abrir cofres y completar retos (ver [ganarColeccionable]).
//   2. Comprándolos en la tienda para tenerlos al instante.
// Al empezar solo están libres los 2 marcos básicos y el fondo predeterminado;
// todos los stickers empiezan bloqueados.
// Hoy el estado vive en memoria; cuando haya backend vendrá de la cuenta.

/// Ids de los coleccionables que el usuario ya tiene.
final ValueNotifier<Set<String>> desbloqueados = ValueNotifier<Set<String>>({
  'azul',
  'azul-punteado',
  'predeterminado',
});

bool tieneColeccionable(String id) => desbloqueados.value.contains(id);

void desbloquear(Iterable<String> ids) {
  desbloqueados.value = {...desbloqueados.value, ...ids};
}

/// Marco del avatar. Los dos primeros son los predeterminados de la app y se
/// dibujan con código ([color]); los demás son imágenes en assets/images/marcos/.
class MarcoInfo {
  final String id;
  final String nombre;
  final String? archivo; // relativo a assets/images/
  final Color? color; // solo para los marcos dibujados
  final bool punteado;
  const MarcoInfo(
    this.id,
    this.nombre, {
    this.archivo,
    this.color,
    this.punteado = false,
  });

  bool get desbloqueado => tieneColeccionable(id);
}

/// Orden = el de "Mis marcos" en el perfil (cambia el orden aquí si quieres).
const kMarcos = <MarcoInfo>[
  MarcoInfo('azul', 'Marco azul', color: Color(0xFF1E56CD)),
  MarcoInfo(
    'azul-punteado',
    'Marco punteado',
    color: Color(0xFF1E56CD),
    punteado: true,
  ),
  MarcoInfo(
    'videojuego',
    'Marco Videojuego',
    archivo: 'marcos/m-videojuego.png',
  ),
  MarcoInfo(
    'explorador',
    'Marco Explorador',
    archivo: 'marcos/m-explorador.png',
  ),
  MarcoInfo(
    'hortensias',
    'Marco Hortensias',
    archivo: 'marcos/m-hortensias.png',
  ),
  MarcoInfo('pupusas', 'Marco Pupusas', archivo: 'marcos/m-pupusas.png'),
  MarcoInfo('futbol', 'Marco Fútbol', archivo: 'marcos/m-futbol.png'),
];

/// Fondo de la cabecera del perfil. El primero es el predeterminado.
class FondoInfo {
  final String id;
  final String nombre;
  final String archivo; // relativo a assets/images/
  const FondoInfo(this.id, this.nombre, this.archivo);

  bool get desbloqueado => tieneColeccionable(id);
}

const kFondos = <FondoInfo>[
  FondoInfo(
    'predeterminado',
    'Fondo predeterminado',
    'fondosPerfil/bg-predeterminados.png',
  ),
  FondoInfo('botanica', 'Fondo Botánico', 'fondosPerfil/bg-botanica.png'),
  FondoInfo(
    'creador-c',
    'Fondo Creador de contenido',
    'fondosPerfil/bg-creador-c.png',
  ),
  FondoInfo('playa', 'Fondo Playa', 'fondosPerfil/bg-playa.png'),
];

// ------------------------------------------------------------------ stickers
class StickerInfo {
  final String id;
  final String nombre;
  final String archivo; // relativo a assets/images/
  const StickerInfo(this.id, this.nombre, this.archivo);

  bool get desbloqueado => tieneColeccionable(id);
}

/// Paquete de stickers. Cada uno vive en assets/images/stickers/<carpeta>/.
class PaqueteStickers {
  final String id;
  final String nombre;
  final bool premium; // solo sale en cofres premium o con Plus
  final List<StickerInfo> stickers;
  const PaqueteStickers(
    this.id,
    this.nombre,
    this.stickers, {
    this.premium = false,
  });

  int get conseguidos => stickers.where((s) => s.desbloqueado).length;
  bool get completo => conseguidos == stickers.length;
}

List<StickerInfo> _paquete(String carpeta, List<(String, String)> lista) => [
  for (final (archivo, nombre) in lista)
    StickerInfo(
      'st-$carpeta-$archivo',
      nombre,
      'stickers/$carpeta/$archivo.png',
    ),
];

/// Orden = el de "Mis stickers" en el perfil.
final kPaquetesStickers = <PaqueteStickers>[
  PaqueteStickers(
    'p-botanica',
    'Paquete Botánico',
    _paquete('p-botanica', [
      ('hibicus', 'Hibisco'),
      ('izote', 'Izote'),
      ('loto', 'Loto'),
      ('maquilishuat', 'Maquilishuat'),
      ('orquidea', 'Orquídea'),
      ('postal-izote', 'Postal Izote'),
      ('postal-planta', 'Postal Planta'),
      ('postal-tulipan', 'Postal Tulipán'),
      ('sauce-lloron', 'Sauce llorón'),
      ('tulipan-rojo', 'Tulipán rojo'),
    ]),
  ),
  PaqueteStickers(
    'p-morado-premium',
    'Paquete Morado',
    _paquete('p-morado-premium', [
      ('cartas-m', 'Cartas'),
      ('flor_1', 'Flor'),
      ('helado-m', 'Helado'),
      ('hortensias', 'Hortensias'),
      ('lentes-h', 'Lentes'),
      ('moño-m', 'Moño'),
      ('orquideas', 'Orquídeas'),
      ('postal-h', 'Postal'),
      ('tulipan-m', 'Tulipán'),
      ('vela-m', 'Vela'),
    ]),
    premium: true,
  ),
  PaqueteStickers(
    'p-playa',
    'Paquete Playa',
    _paquete('p-playa', [
      ('cartas', 'Cartas'),
      ('concha', 'Concha'),
      ('estampa', 'Estampa'),
      ('flor', 'Flor'),
      ('flotador', 'Flotador'),
      ('helado', 'Helado'),
      ('lentes', 'Lentes'),
      ('moño', 'Moño'),
      ('sol', 'Sol'),
      ('tulipan', 'Tulipán'),
      ('zandalias', 'Sandalias'),
    ]),
  ),
];

// ------------------------------------------------- premios de cofres y retos
/// Lo que se gana al abrir un cofre o completar un reto.
class PremioColeccionable {
  final String id;
  final String tipo; // marco · fondo · sticker
  final String nombre;
  final String archivo; // relativo a assets/images/ ('' si es dibujado)
  const PremioColeccionable(this.id, this.tipo, this.nombre, this.archivo);
}

/// Sortea un coleccionable que el usuario aún NO tiene y se lo da.
/// Stickers salen más seguido (70 %), luego fondos y marcos (15 % c/u).
/// El paquete premium solo entra si [premium] (cofres premium / Plus).
/// Devuelve null si ya lo tiene todo. Cuando haya backend, el servidor hará
/// el sorteo para que no se pueda hacer trampa.
PremioColeccionable? ganarColeccionable({
  bool premium = false,
  math.Random? azar,
}) {
  final r = azar ?? math.Random();
  final stickers = [
    for (final p in kPaquetesStickers)
      if (premium || !p.premium)
        for (final s in p.stickers)
          if (!s.desbloqueado)
            PremioColeccionable(s.id, 'sticker', s.nombre, s.archivo),
  ];
  final fondos = [
    for (final f in kFondos)
      if (!f.desbloqueado)
        PremioColeccionable(f.id, 'fondo', f.nombre, f.archivo),
  ];
  final marcos = [
    for (final m in kMarcos)
      if (!m.desbloqueado)
        PremioColeccionable(m.id, 'marco', m.nombre, m.archivo ?? ''),
  ];

  final grupos = [
    (stickers, 70),
    (fondos, 15),
    (marcos, 15),
  ].where((g) => g.$1.isNotEmpty).toList();
  if (grupos.isEmpty) return null;
  final total = grupos.fold<int>(0, (t, g) => t + g.$2);
  var tiro = r.nextInt(total);
  for (final (lista, peso) in grupos) {
    if (tiro < peso) {
      final premio = lista[r.nextInt(lista.length)];
      desbloquear([premio.id]);
      return premio;
    }
    tiro -= peso;
  }
  return null;
}

/// Marco y fondo elegidos (en memoria; luego se guardarán en la cuenta).
final ValueNotifier<MarcoInfo> marcoSel = ValueNotifier<MarcoInfo>(
  kMarcos.first,
);
final ValueNotifier<FondoInfo> fondoSel = ValueNotifier<FondoInfo>(
  kFondos.first,
);
