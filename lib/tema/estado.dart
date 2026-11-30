import 'package:flutter/foundation.dart';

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
