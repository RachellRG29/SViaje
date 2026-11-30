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

/// Logo de texto de respaldo (el oficial es LogoSviaje, en SVG).
Widget logo(double size, [Color c = C.dark]) =>
    Text('SViaje', style: title(size, c));

enum GlowVariant { azul, menta }

/// Botón de SViaje: relleno azul (o menta), anillo oliva oscuro y brillo lima
/// difuminado alrededor (sombra lima, blur 20). Al presionar se hunde un poco.
class GlowButton extends StatefulWidget {
  const GlowButton({
    super.key,
    required this.text,
    required this.onTap,
    this.width = 220,
    this.height = 46,
    this.variant = GlowVariant.azul,
  });

  final String text;
  final VoidCallback onTap;
  final double width;
  final double height;
  final GlowVariant variant;

  @override
  State<GlowButton> createState() => _GlowButtonState();
}

class _GlowButtonState extends State<GlowButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final azul = widget.variant == GlowVariant.azul;
    return Semantics(
      button: true,
      label: widget.text,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.95 : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: Container(
            width: widget.width,
            height: widget.height,
            // Placa de atrás: semicuadro oscuro (negro -> oliva) + brillo lima
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.height),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF3F3E32), Color(0xFF8C9068)],
              ),
              boxShadow: [
                BoxShadow(
                  color: C.lime.withValues(alpha: _down ? 0.75 : 0.55),
                  blurRadius: 20,
                  spreadRadius: 1,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            // Cara de adelante, un poco más corta abajo/arriba que a los lados
            padding: const EdgeInsets.fromLTRB(5, 2.5, 5, 3),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: azul ? C.blue : C.mint,
                borderRadius: BorderRadius.circular(widget.height),
              ),
              child: Text(
                widget.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: body(16, azul ? Colors.white : C.dark),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Atajo usado en toda la app. filled = true -> azul; false -> menta.
Widget pillButton(
  String text,
  VoidCallback onTap, {
  bool filled = true,
  double w = 220,
  double h = 46,
}) => GlowButton(
  text: text,
  onTap: onTap,
  width: w,
  height: h,
  variant: filled ? GlowVariant.azul : GlowVariant.menta,
);
