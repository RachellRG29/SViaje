import 'package:flutter/material.dart';

import '../tema/app_theme.dart';

/// Imágenes y animación de SViajito (el torogoz aventurero).
const String kSViajitoCuerpo = 'assets/images/sviajito/sviajito.png';
const String kSViajitoCabeza = 'assets/images/sviajito/sviajito-cabeza.png';
const String kSViajitoAnimacion =
    'assets/images/sviajito/sviajito-volando.webp';

/// SViajito completo y animado (WebP animado, fondo transparente, en bucle).
/// Si el archivo no está, muestra la imagen estática.
class SViajitoAnimado extends StatelessWidget {
  const SViajitoAnimado({super.key, this.alto = 150});
  final double alto;
  @override
  Widget build(BuildContext context) => Image.asset(
    kSViajitoAnimacion,
    height: alto,
    fit: BoxFit.contain,
    gaplessPlayback: true,
    errorBuilder: (_, _, _) => Image.asset(
      kSViajitoCuerpo,
      height: alto,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => SizedBox(height: alto),
    ),
  );
}

/// Cabeza de SViajito como icono redondo.
class CaraSViajito extends StatelessWidget {
  const CaraSViajito({super.key, this.size = 40, this.borde = true});
  final double size;
  final bool borde;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.06),
    decoration: BoxDecoration(
      color: C.mint,
      shape: BoxShape.circle,
      border: borde ? Border.all(color: C.blue, width: 2) : null,
    ),
    child: ClipOval(
      child: Image.asset(
        kSViajitoCabeza,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            Icon(Icons.flutter_dash, size: size * 0.6, color: C.blue),
      ),
    ),
  );
}
