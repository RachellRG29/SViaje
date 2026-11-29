import 'dart:ui' as ui show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../tema/app_theme.dart';
import '../tema/app_assets.dart';

/// Qué tan "duro" es el borde del contorno (más alto = más nítido).
const double _k = 40;

/// Umbral de alfa donde empieza el contorno (0.08 = contorno generoso).
const double _umbralAlfa = 0.08;

/// Logo oficial de SViaje (SVG) teñido de un solo color.
///
/// Si [outlineWidth] > 0 le pone un contorno exterior blanco (como el logo
/// duplicado de Figma). El contorno se hace desenfocando la silueta y luego
/// endureciendo el borde: sale redondeado, uniforme y nítido, y es mucho más
/// liviano que dibujar el logo muchas veces.
class LogoSviaje extends StatelessWidget {
  const LogoSviaje({
    super.key,
    this.height = 60,
    this.color = C.blue,
    this.outlineColor = Colors.white,
    this.outlineWidth = 0,
    this.asset,
  });

  final double height;

  /// Grosor aproximado del contorno en px.
  final double outlineWidth;
  final Color color;
  final Color outlineColor;

  /// Por defecto el logo oficial. Pasa A.logoMinimalista para el simple.
  final String? asset;

  Widget _svg(Color c) => SvgPicture.asset(
    asset ?? A.logoOficial,
    height: height,
    fit: BoxFit.contain,
    colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
  );

  /// Pone el color [c] y endurece el alfa: alfa' = _k * (alfa - umbral).
  ColorFilter _endurecer(Color c) => ColorFilter.matrix(<double>[
    0, 0, 0, 0, c.r * 255, //
    0, 0, 0, 0, c.g * 255,
    0, 0, 0, 0, c.b * 255,
    0, 0, 0, _k, -_k * _umbralAlfa * 255,
  ]);

  @override
  Widget build(BuildContext context) {
    final r = outlineWidth;
    final sigma = r / 1.4;
    return RepaintBoundary(
      child: Padding(
        padding: EdgeInsets.all(r),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (r > 0)
              ColorFiltered(
                colorFilter: _endurecer(outlineColor),
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(
                    sigmaX: sigma,
                    sigmaY: sigma,
                    tileMode: TileMode.decal,
                  ),
                  child: _svg(Colors.white),
                ),
              ),
            _svg(color),
          ],
        ),
      ),
    );
  }
}
