import 'package:flutter/material.dart';

import '../tema/app_theme.dart';

/// Carga una imagen de assets/images/<name>. Si no existe, muestra un relleno.
Widget img(String name, {BoxFit fit = BoxFit.cover}) => Image.asset(
  'assets/images/$name',
  fit: fit,
  width: double.infinity,
  height: double.infinity,
  errorBuilder: (_, _, _) => Container(
    color: C.lime,
    alignment: Alignment.center,
    child: const Icon(Icons.image_outlined, color: C.dark),
  ),
);

/// Logo de texto. Reemplázalo por el video/SVG cuando lo tengas.
Widget logo(double size, [Color c = C.dark]) =>
    Text('SViaje', style: title(size, c));

Widget pillButton(
  String text,
  VoidCallback onTap, {
  bool filled = true,
  double w = 220,
}) => SizedBox(
  width: w,
  height: 46,
  child: ElevatedButton(
    onPressed: onTap,
    style: ElevatedButton.styleFrom(
      backgroundColor: filled ? C.blue : const Color(0xFFEFEFEF),
      foregroundColor: filled ? Colors.white : C.dark,
      elevation: 0,
      shape: const StadiumBorder(),
    ),
    child: Text(text, style: body(16, filled ? Colors.white : C.dark)),
  ),
);
