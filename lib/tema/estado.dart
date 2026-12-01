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
// Los coleccionables (marcos y fondos) pueden estar DESBLOQUEADOS por premios
// o COMPRADOS en la tienda. Esa lógica la hará el backend: aquí solo existe la
// bandera [desbloqueado]. Hoy todos están en true; cuando haya backend, esta
// bandera vendrá de la cuenta del usuario y los bloqueados se verán con candado.

/// Marco del avatar. Los dos primeros son los predeterminados de la app y se
/// dibujan con código ([color]); los demás son imágenes en assets/images/marcos/.
class MarcoInfo {
  final String id;
  final String? archivo; // relativo a assets/images/
  final Color? color; // solo para los marcos dibujados
  final bool punteado;
  final bool desbloqueado;
  const MarcoInfo(
    this.id, {
    this.archivo,
    this.color,
    this.punteado = false,
    this.desbloqueado = true,
  });
}

/// Orden = el de "Mis marcos" en el perfil (cambia el orden aquí si quieres).
const kMarcos = <MarcoInfo>[
  MarcoInfo('azul', color: Color(0xFF1E56CD)),
  MarcoInfo('azul-punteado', color: Color(0xFF1E56CD), punteado: true),
  MarcoInfo('videojuego', archivo: 'marcos/m-videojuego.png'),
  MarcoInfo('explorador', archivo: 'marcos/m-explorador.png'),
  MarcoInfo('hortensias', archivo: 'marcos/m-hortensias.png'),
  MarcoInfo('pupusas', archivo: 'marcos/m-pupusas.png'),
  MarcoInfo('futbol', archivo: 'marcos/m-futbol.png'),
];

/// Fondo de la cabecera del perfil. El primero es el predeterminado.
class FondoInfo {
  final String id;
  final String archivo; // relativo a assets/images/
  final bool desbloqueado;
  const FondoInfo(this.id, this.archivo, {this.desbloqueado = true});
}

const kFondos = <FondoInfo>[
  FondoInfo('predeterminado', 'fondosPerfil/bg-predeterminados.png'),
  FondoInfo('botanica', 'fondosPerfil/bg-botanica.png'),
];

/// Marco y fondo elegidos (en memoria; luego se guardarán en la cuenta).
final ValueNotifier<MarcoInfo> marcoSel = ValueNotifier<MarcoInfo>(
  kMarcos.first,
);
final ValueNotifier<FondoInfo> fondoSel = ValueNotifier<FondoInfo>(
  kFondos.first,
);
