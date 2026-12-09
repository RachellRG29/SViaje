import 'package:flutter/material.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../tema/estado.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/sviaje_navbar.dart';
import '../../servicios/sesion.dart';

/// ---- Ajustes de ejemplo (luego vendrán del backend) ----
/// Zoom del fondo de la cueva (1 = tal cual; 1.2 = 20 % más grande).
const double kZoomFondo = 1.2;

/// Puesto del usuario en el ranking (prueba 4 o 20, como en Figma).
const int kMiPuesto = 4;
const int kMisPuntos = 1120;

class _Jugador {
  final String nombre;
  final int puntos;
  final String avatar;
  const _Jugador(this.nombre, this.puntos, this.avatar);
}

const _top3 = [
  _Jugador('Jenny Flores', 1789, 'avatares/t-petfriendly.png'),
  _Jugador('Yaritza Jiménez', 1767, 'avatares/t-degustadora.png'),
  _Jugador('Nahun Martinez', 1140, 'avatares/t-deportista.png'),
];

const _otros = [
  _Jugador('Jonathan Delgado', 1100, 'avatares/t-extrema.png'),
  _Jugador('Cindy Ramirez', 1004, 'avatares/t-botanica.png'),
  _Jugador('Elizabeth Martinez', 998, 'avatares/t-bañar.png'),
  _Jugador('Gilberto Lizama', 809, 'avatares/t-explorador.png'),
  _Jugador('Carla Rivas', 760, 'avatares/t-escaladora.png'),
  _Jugador('Mateo Hernández', 702, 'avatares/t-campista.png'),
  _Jugador('Sofía Mejía', 655, 'avatares/t-creador-cont.png'),
  _Jugador('Diego Alas', 611, 'avatares/t-extranjero.png'),
  _Jugador('Lucía Portillo', 574, 'avatares/t-surfista.png'),
  _Jugador('Andrés Cruz', 530, 'avatares/t-petfriendly.png'),
  _Jugador('Valeria Rosales', 497, 'avatares/t-degustadora.png'),
  _Jugador('Kevin Ortiz', 468, 'avatares/t-deportista.png'),
  _Jugador('Daniela Pineda', 420, 'avatares/t-botanica.png'),
  _Jugador('Rodrigo Mena', 377, 'avatares/t-campista.png'),
  _Jugador('Paola Guzmán', 349, 'avatares/t-bañar.png'),
  _Jugador('Esteban Rivera', 301, 'avatares/t-extrema.png'),
  _Jugador('Mónica Cáceres', 250, 'avatares/t-escaladora.png'),
];

/// Pantalla "Mapa de la fama": podio con los 3 primeros y lista deslizable.
class RankingScreen extends StatelessWidget {
  const RankingScreen({super.key});

  static const double _inicioHoja =
      0.46; // fracción de pantalla que ocupa la lista

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final pad = mq.padding;
    final h = mq.size.height;
    final cardH = pad.top + 104;

    return Scaffold(
      backgroundColor: const Color(0xFF1A2A44),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fondo de la cueva (si no existe, degradado azul)
          ClipRect(
            child: Transform.scale(
              scale: kZoomFondo,
              child: Image.asset(
                'assets/images/${A.rankingBg}',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF2B4C7E), Color(0xFF15223A)],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Podio (entre la tarjeta blanca y la lista)
          Positioned(
            left: 0,
            right: 0,
            top: cardH + 6,
            bottom: h * _inicioHoja + 34,
            child: const _Podio(),
          ),
          // Tarjeta blanca de título
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Container(
              height: cardH,
              padding: EdgeInsets.fromLTRB(22, pad.top + 14, 22, 0),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(40),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rankings', style: title(28, C.blue)),
                  const SizedBox(height: 2),
                  Text('Mapa de la fama', style: body(15)),
                ],
              ),
            ),
          ),
          // Lista deslizable
          DraggableScrollableSheet(
            initialChildSize: _inicioHoja,
            minChildSize: _inicioHoja,
            // Al subir, la lista se detiene justo debajo de la tarjeta blanca.
            maxChildSize: ((h - cardH - 4) / h).clamp(_inicioHoja, 0.95),
            snap: true,
            snapAnimationDuration: const Duration(milliseconds: 220),
            builder: (context, controller) => _Hoja(controller: controller),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: pad.bottom + 14,
            child: const SviajeNavbar(selected: 1),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------- podio
class _Podio extends StatelessWidget {
  const _Podio();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        Widget col(int i, double cx, double ancho, double top) {
          return Positioned(
            left: w * cx - ancho / 2,
            top: top,
            // Los pilares siguen hacia abajo, por detrás de la lista: sin corte.
            bottom: -120,
            width: ancho,
            child: _Pilar(puesto: i + 1, jugador: _top3[i], ancho: ancho),
          );
        }

        // Podio de tamaño fijo (con espacio arriba para la aureola del 1.º) que
        // se encoge si la pantalla es baja: nunca queda tapado por la tarjeta
        // blanca ni por la lista, y siempre está centrado.
        const altoPodio = 300.0;
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: w,
            height: altoPodio,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                col(1, 0.245, 80, 118), // 2.º lugar
                col(2, 0.755, 80, 152), // 3.er lugar
                col(0, 0.5, 96, 48), // 1.er lugar (al frente y más alto)
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Pilar extends StatelessWidget {
  const _Pilar({
    required this.puesto,
    required this.jugador,
    required this.ancho,
  });
  final int puesto;
  final _Jugador jugador;
  final double ancho;

  @override
  Widget build(BuildContext context) {
    final primero = puesto == 1;
    final av = primero ? 78.0 : 64.0;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        // Pilar en forma de arco, lima translúcido
        Positioned.fill(
          top: av / 2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(ancho / 2),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  C.lime.withValues(alpha: 0.85),
                  C.lime.withValues(alpha: 0.12),
                ],
              ),
              border: Border.all(color: C.lime.withValues(alpha: 0.5)),
            ),
          ),
        ),
        // Avatar + medalla con el número
        Positioned(
          top: 0,
          child: SizedBox(
            width: av + 6,
            height: av + 6,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: av,
                  height: av,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: C.lime, width: 2.5),
                  ),
                  child: ClipOval(child: img(jugador.avatar)),
                ),
              ],
            ),
          ),
        ),
        // Aureola con corona del primer lugar (nivel-ranking.png), sobre el avatar
        if (primero)
          Positioned(
            top: -av * 0.47,
            width: av * 1.75,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/${A.nivelRanking}',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        // Medalla con el número (por encima de la aureola)
        Positioned(
          top: av - 18,
          left: (ancho + av) / 2 - 24,
          child: Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: C.dark,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFF2B01E), width: 2),
            ),
            child: Text('$puesto', style: body(13, Colors.white)),
          ),
        ),
        // Nombre y puntos
        Positioned(
          top: av + 12,
          left: 2,
          right: 2,
          child: Column(
            children: [
              Text(
                jugador.nombre,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: body(12.5).copyWith(height: 1.15),
              ),
              const SizedBox(height: 12),
              Text('${jugador.puntos} puntos', style: body(11.5)),
            ],
          ),
        ),
      ],
    );
  }
}

// -------------------------------------------------------------------- lista
class _Hoja extends StatelessWidget {
  const _Hoja({required this.controller});
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;

    // Mezcla al usuario en su puesto (4 en adelante)
    final yo = _Jugador(
      Sesion.nombreCorto,
      kMisPuntos,
      avatarSel.value.archivo,
    );
    final filas = <(int, _Jugador, bool)>[];
    final lista = [..._otros];
    final idx = (kMiPuesto - 4).clamp(0, lista.length);
    lista.insert(idx, yo);
    for (var i = 0; i < lista.length; i++) {
      filas.add((i + 4, lista[i], i == idx));
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: C.dark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
      ),
      child: Stack(
        children: [
          ListView.builder(
            // Sin rebote: la hoja y la lista se mueven como una sola cosa.
            physics: const ClampingScrollPhysics(),
            controller: controller,
            padding: EdgeInsets.only(bottom: pad.bottom + 100),
            itemCount: filas.length + 1,
            itemBuilder: (_, k) {
              if (k == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(0, 10, 0, 14),
                  child: Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white70,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                );
              }
              final f = filas[k - 1];
              return _Fila(puesto: f.$1, jugador: f.$2, yo: f.$3);
            },
          ),
          // Desvanecido abajo: las filas se pierden suave detrás de la barra.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: pad.bottom + 120,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00211D1E), C.dark],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.puesto, required this.jugador, required this.yo});
  final int puesto;
  final _Jugador jugador;
  final bool yo;

  @override
  Widget build(BuildContext context) {
    final c = yo ? Colors.white : C.dark;
    return Container(
      height: 56,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: yo ? C.blue : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          SizedBox(width: 30, child: Text('$puesto', style: body(16, c))),
          const SizedBox(width: 6),
          SizedBox(
            width: 38,
            height: 38,
            child: ClipOval(child: img(jugador.avatar)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  jugador.nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: title(15, c),
                ),
                Text('${jugador.puntos} puntos', style: body(11, c)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
