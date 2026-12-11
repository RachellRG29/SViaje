import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/logo_sviaje.dart';

/// ---- Ajustes rápidos ----
/// Radio de las esquinas de la tarjeta (Figma: 40).
const double kRadioTarjeta = 40;

/// Cuánto asoma (en px) cada tarjeta que está detrás de la de enfrente.
const double kAsomaTarjeta = 16;

/// Cuánto se encoge cada tarjeta de atrás (0.055 = 5.5 % por nivel).
const double kEncogeTarjeta = 0.055;

/// Cuánto se rotan las tarjetas de atrás, en radianes por nivel (0.04 ≈ 2.3°).
const double kRotaTarjeta = 0.04;

/// Resorte del movimiento: más rigidez = más rápido; más amortiguación = menos rebote.
const SpringDescription kResorte = SpringDescription(
  mass: 1,
  stiffness: 220,
  damping: 27,
);

const int _total = 3;

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  /// Posición "fraccionaria" de la baraja: 0 = primera tarjeta, 2 = última.
  late final AnimationController _c = AnimationController(
    vsync: this,
    lowerBound: 0,
    upperBound: _total - 1.0,
    value: 0,
  );

  ImageProvider? _bgImage;
  List<ImageProvider> _cardImgs = const [];
  double _deckW = 360;
  bool _started = false;

  static const _textos = [
    'Explora El Salvador como una aventura: gana puntos, sube de nivel y descubre lugares inexplorados.',
    'SViaje convierte cada visita en progreso, rutas para llegar, comunidad que suma para turistas locales y extranjeros.',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final mq = MediaQuery.of(context);
    final dpr = mq.devicePixelRatio;

    // Mismo ResizeImage que el splash: reutiliza la imagen ya decodificada.
    _bgImage = ResizeImage(
      AssetImage('assets/images/${A.splash}'),
      width: (mq.size.width * dpr).round().clamp(1, 20000),
    );

    // Imágenes de las tarjetas: se decodifican al tamaño real y se precargan
    // para que el primer deslizamiento no se trabe.
    final cw = ((mq.size.width - 72) * dpr).round().clamp(1, 20000);
    _cardImgs = [A.onb1, A.onb2, A.onb3]
        .map<ImageProvider>(
          (n) => ResizeImage(AssetImage('assets/images/$n'), width: cw),
        )
        .toList();
    for (final p in _cardImgs) {
      precacheImage(p, context, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Mueve la baraja a la tarjeta [p] con un resorte (se siente natural).
  void _animarA(int p, [double velocidad = 0]) {
    final t = p.clamp(0, _total - 1).toDouble();
    _c.animateWith(SpringSimulation(kResorte, _c.value, t, velocidad));
  }

  void _go(int p) => _animarA(p);

  void _onDrag(DragUpdateDetails d) {
    _c.stop();
    _c.value = (_c.value - d.delta.dx / (_deckW * 0.8)).clamp(
      0.0,
      _total - 1.0,
    );
  }

  void _onDragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0; // px/s
    final base = _c.value;
    var t = base.round();
    if (v < -600) t = base.floor() + 1; // fling a la izquierda: siguiente
    if (v > 600) t = base.ceil() - 1; // fling a la derecha: anterior
    _animarA(t, -v / (_deckW * 0.8)); // la inercia del dedo sigue en el resorte
  }

  @override
  Widget build(BuildContext context) {
    // Las tarjetas se construyen una vez; solo se transforman al arrastrar.
    final cards = <Widget>[
      _TarjetaCuerpo(
        indice: 0,
        imagen: _cardImgs[0],
        flexImagen: 6,
        flexContenido: 2,
        contenido: _texto(_textos[0]),
        onAtras: null,
        onSiguiente: () => _go(1),
      ),
      _TarjetaCuerpo(
        indice: 1,
        imagen: _cardImgs[1],
        flexImagen: 6,
        flexContenido: 2,
        contenido: _texto(_textos[1]),
        onAtras: () => _go(0),
        onSiguiente: () => _go(2),
      ),
      _TarjetaCuerpo(
        indice: 2,
        imagen: _cardImgs[2],
        flexImagen: 3,
        flexContenido: 4,
        contenido: _ultimoContenido(),
        onAtras: null,
        onSiguiente: null,
      ),
    ];
    const decor = RepaintBoundary(child: _Detalles());

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_bgImage != null)
            Image(image: _bgImage!, fit: BoxFit.cover, gaplessPlayback: true),
          ColoredBox(color: Colors.black.withValues(alpha: 0.18)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 44, 24, 18),
              child: LayoutBuilder(
                builder: (context, box) {
                  _deckW = box.maxWidth;
                  return GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragUpdate: _onDrag,
                    onHorizontalDragEnd: _onDragEnd,
                    child: Stack(
                      fit: StackFit.expand,
                      clipBehavior: Clip.none,
                      // La primera tarjeta se pinta al final: queda al frente.
                      children: [
                        for (var i = _total - 1; i >= 0; i--)
                          _capa(i, box, cards[i], decor),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Coloca cada tarjeta según su distancia a la posición actual.
  /// d < 0  -> ya pasó: sale volando a la izquierda (queda encima)
  /// d = 0  -> la tarjeta de enfrente
  /// d > 0  -> detrás: más pequeña, rotada y asomando por arriba
  Widget _capa(int i, BoxConstraints box, Widget card, Widget decor) {
    return AnimatedBuilder(
      animation: _c,
      child: card,
      builder: (context, child) {
        final d = i - _c.value;
        if (d <= -1) return const SizedBox.shrink();

        double x = 0, y = 0, rot = 0, s = 1;
        var pivote = Alignment.bottomCenter;
        if (d < 0) {
          x = d * box.maxWidth * 1.15;
          rot = d * 0.12;
        } else {
          s = 1 - kEncogeTarjeta * d;
          y = -(kEncogeTarjeta * box.maxHeight + kAsomaTarjeta) * d;
          rot = (i.isOdd ? -1 : 1) * kRotaTarjeta * d;
          pivote = Alignment.center;
        }
        // Los detalles de Figma solo se ven en la tarjeta de enfrente.
        final decorAlpha = d <= 0 ? 1.0 : (1 - d * 1.6).clamp(0.0, 1.0);

        return Transform.translate(
          offset: Offset(x, y),
          child: Transform.rotate(
            angle: rot,
            alignment: pivote,
            child: Transform.scale(
              scale: s,
              alignment: Alignment.bottomCenter,
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  child!,
                  if (decorAlpha >= 0.99)
                    decor
                  else if (decorAlpha > 0.01)
                    Opacity(opacity: decorAlpha, child: decor),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _texto(String t) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Text(t, textAlign: TextAlign.center, style: body(17)),
    ),
  );

  Widget _ultimoContenido() => LayoutBuilder(
    builder: (context, c) => Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: c.maxWidth,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _bullet(
                  'Suma Experiencia, insignias y títulos por cada lugar que visitas',
                ),
                const SizedBox(height: 10),
                _bullet(
                  'Descubre y aporta sitios locales o visitados por la comunidad',
                ),
                const SizedBox(height: 18),
                pillButton(
                  'Registrarme',
                  () => Navigator.pushNamed(context, '/register'),
                ),
                const SizedBox(height: 14),
                pillButton(
                  'Entrar como invitado',
                  () => Navigator.pushReplacementNamed(context, '/home'),
                  filled: false,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _bullet(String t) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      border: Border.all(color: Colors.black38),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Text(t, textAlign: TextAlign.center, style: body(13)),
  );
}

/// Cuerpo de una tarjeta: fondo blanco con esquinas de 40, imagen con esquinas
/// redondeadas, logo oficial (azul + contorno blanco) a la izquierda entre la
/// imagen y el texto, y pie con puntos y botones.
class _TarjetaCuerpo extends StatelessWidget {
  const _TarjetaCuerpo({
    required this.indice,
    required this.imagen,
    required this.flexImagen,
    required this.flexContenido,
    required this.contenido,
    required this.onAtras,
    required this.onSiguiente,
  });

  final int indice;
  final ImageProvider imagen;
  final int flexImagen;
  final int flexContenido;
  final Widget contenido;
  final VoidCallback? onAtras;
  final VoidCallback? onSiguiente;

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary: la tarjeta se dibuja una vez y luego solo se mueve.
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(kRadioTarjeta),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              flex: flexImagen,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(kRadioTarjeta - 12),
                      child: Image(
                        image: imagen,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => Container(
                          color: C.lime,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.image_outlined,
                            color: C.dark,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Logo a la izquierda, a caballo entre la imagen y el texto
                  const Positioned(
                    left: 4,
                    bottom: -34,
                    child: LogoSviaje(height: 58, outlineWidth: 7),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            Expanded(flex: flexContenido, child: contenido),
            _pie(),
          ],
        ),
      ),
    );
  }

  Widget _pie() => SizedBox(
    height: 56,
    child: Row(
      children: [
        SizedBox(
          width: 110,
          child: onAtras == null
              ? null
              : Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: onAtras,
                    child: Text('Atrás', style: body(15)),
                  ),
                ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var k = 0; k < _total; k++)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: k == indice ? 22 : 12,
                  height: 6,
                  decoration: BoxDecoration(
                    color: k == indice ? C.blue : Colors.transparent,
                    border: Border.all(color: C.blue),
                    borderRadius: BorderRadius.circular(6),
                    // Brillo azul bajo el punto activo (como en Figma)
                    boxShadow: k == indice
                        ? [
                            BoxShadow(
                              color: C.blue.withValues(alpha: 0.55),
                              blurRadius: 12,
                              spreadRadius: 1,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          width: 110,
          child: onSiguiente == null
              ? null
              : pillButton('Siguiente', onSiguiente!, w: 110),
        ),
      ],
    ),
  );
}

/// Detalles de Figma por delante de la tarjeta: círculos con el pin arriba a la
/// izquierda, rayas y una "x" sobre el borde izquierdo, y rayas en el derecho.
/// Las posiciones son proporciones de la altura de la tarjeta.
class _Detalles extends StatelessWidget {
  const _Detalles();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final h = c.maxHeight;
        final w = c.maxWidth;

        Widget barra(double x, double y0, double y1) => Positioned(
          left: x - 2.5,
          top: h * y0,
          width: 5,
          height: h * (y1 - y0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: C.dark,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        );

        Widget raya(double ang) => Transform.rotate(
          angle: ang,
          child: Container(
            width: 28,
            height: 4,
            decoration: BoxDecoration(
              color: C.dark,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );

        return IgnorePointer(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Círculo de abajo: relleno lima, trazo negro y brillo verde
              Positioned(
                left: 4,
                top: -14,
                width: 66,
                height: 66,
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
              // Icono de mapa en el centro del círculo lima
              const Positioned(
                left: 4,
                top: -14,
                width: 66,
                height: 66,
                child: Center(child: _PinIcono()),
              ),
              // Círculo de arriba: solo trazo negro, más grande y descentrado
              Positioned(
                left: -14,
                top: -28,
                width: 80,
                height: 80,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: C.dark, width: 1.5),
                  ),
                ),
              ),
              // Borde izquierdo: dos rayas y una "x"
              barra(0, 0.127, 0.283),
              barra(0, 0.306, 0.341),
              Positioned(
                left: -14,
                top: h * 0.405 - 14,
                width: 28,
                height: 28,
                child: Stack(
                  alignment: Alignment.center,
                  children: [raya(0.785), raya(-0.785)],
                ),
              ),
              // Borde derecho: dos rayas
              barra(w, 0.70, 0.78),
              barra(w, 0.81, 0.94),
            ],
          ),
        );
      },
    );
  }
}

/// Pin de mapa de Figma: gota con trazo oscuro, relleno verde apagado y aro central.
class _PinIcono extends StatelessWidget {
  const _PinIcono();
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 22,
    height: 28,
    child: CustomPaint(painter: _PinPainter()),
  );
}

class _PinPainter extends CustomPainter {
  const _PinPainter();
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final r = w / 2;
    final path = Path()
      ..moveTo(w / 2, h)
      ..cubicTo(w * 0.1, h * 0.7, 0, h * 0.55, 0, r)
      ..arcToPoint(Offset(w, r), radius: Radius.circular(r))
      ..cubicTo(w, h * 0.55, w * 0.9, h * 0.7, w / 2, h)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFAAB985));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round
        ..color = C.dark,
    );
    canvas.drawCircle(
      Offset(w / 2, r),
      w * 0.17,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(w / 2, r),
      w * 0.17,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = C.dark,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
