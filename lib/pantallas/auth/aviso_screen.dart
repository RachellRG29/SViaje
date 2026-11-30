import 'package:flutter/material.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/logo_sviaje.dart';

/// "Sé parte de SViaje": aviso para que el invitado se registre.
class AvisoScreen extends StatelessWidget {
  const AvisoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          final avatar = w * 0.61;
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              img(A.aviso),

              // Avatar grande arriba
              Positioned(
                top: h * 0.145,
                left: (w - avatar) / 2,
                width: avatar,
                height: avatar,
                child: ClipOval(child: img(A.avatar)),
              ),

              // Círculos con el pin (arriba a la izquierda)
              Positioned(
                left: w * 0.1,
                top: h * 0.125,
                child: const _PinCirculos(),
              ),

              // Rayas oscuras en el borde derecho (detalle de Figma)
              Positioned(
                right: 0,
                top: h * 0.665,
                width: 5,
                height: h * 0.055,
                child: const _Raya(),
              ),
              Positioned(
                right: 0,
                top: h * 0.74,
                width: 5,
                height: h * 0.125,
                child: const _Raya(),
              ),

              // Tarjeta blanca
              Positioned(
                left: 16,
                right: 16,
                bottom: h * 0.11,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(22, 56, 22, 26),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Sé parte de SViaje', style: title(19)),
                          const SizedBox(height: 14),
                          Text(
                            'Regístrate para guardar tu progreso, superar retos, desbloquear insignias y subir de nivel mientras descubres los tesoros ocultos de El Salvador.',
                            textAlign: TextAlign.center,
                            style: body(16),
                          ),
                          const SizedBox(height: 26),
                          pillButton(
                            'Registrarme',
                            () => Navigator.pushNamed(context, '/register'),
                            w: 150,
                            h: 34,
                          ),
                        ],
                      ),
                    ),
                    // Logo oficial a caballo sobre el borde superior izquierdo
                    const Positioned(
                      left: 6,
                      top: -40,
                      child: LogoSviaje(height: 52, outlineWidth: 7),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Raya extends StatelessWidget {
  const _Raya();
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: C.dark,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}

/// Dos círculos con trazo negro (uno relleno lima con brillo) y el pin de mapa.
class _PinCirculos extends StatelessWidget {
  const _PinCirculos();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 84,
    height: 84,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 16,
          top: 14,
          width: 62,
          height: 62,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: C.lime,
              shape: BoxShape.circle,
              border: Border.all(color: C.dark, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: C.lime.withValues(alpha: 0.7),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
        ),
        const Positioned(
          left: 16,
          top: 14,
          width: 62,
          height: 62,
          child: Center(
            child: Icon(Icons.location_on_outlined, size: 28, color: C.dark),
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          width: 76,
          height: 76,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: C.dark, width: 1.5),
            ),
          ),
        ),
      ],
    ),
  );
}
