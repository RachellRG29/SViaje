import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../servicios/sesion.dart';
import '../home/home.dart';
import '../onboarding/onboarding_screen.dart';

/// ---- Ajustes rápidos ----
const Duration kDuracionBoton = Duration(milliseconds: 650);
const Curve kCurvaBoton =
    Curves.easeInOut; // Figma: aceleración y desaceleración suave

/// Tiempo que el fondo se queda "lavado" antes de recuperar su color.
const Duration kEsperaFondo = Duration(seconds: 1);

/// Qué tan blanco empieza el fondo (0 = color normal, 1 = todo blanco).
const double kLavadoInicial = 0.78;

/// Ancho del logo respecto al ancho de la pantalla.
const double kAnchoLogo = 0.92;

/// Cuadros por segundo con que se dibuja el logo. 30 = liviano para
/// teléfonos modestos; sube a 60 si quieres máxima suavidad.
const double kFpsLogo = 30;

double _l(double a, double b, double t) => a + (b - a) * t;

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Fondo: lavado -> color original
  late final AnimationController _bg = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  // Logo (Lottie): se reproduce una sola vez
  late final AnimationController _logoC = AnimationController(vsync: this);
  // Botón: oscuro -> menta
  late final AnimationController _btn = AnimationController(
    vsync: this,
    duration: kDuracionBoton,
  );
  // Brillo suave mientras el botón espera
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  LottieComposition? _comp;
  ImageProvider? _bgImage;
  bool _started = false;
  bool _ready = false;
  bool _showButton = false, _pressed = false, _down = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;

    // Decodifica el fondo al tamaño real de la pantalla (ahorra RAM).
    // En el primer arranque el tamaño puede llegar en 0: se espera a que sea
    // válido (esto causaba el error y el fondo faltante la primera vez).
    final mq = MediaQuery.of(context);
    final px = (mq.size.width * mq.devicePixelRatio).round();
    if (px <= 0) return;
    _started = true;
    _bgImage = ResizeImage(AssetImage('assets/images/${A.splash}'), width: px);
    _preload();
  }

  /// Carga TODO antes de mostrar algo: así la pantalla pasa de blanco
  /// directo al fondo lavado, sin parpadeos ni texto provisional.
  Future<void> _preload() async {
    LottieComposition? comp;
    try {
      comp = await AssetLottie(A.splashLottie).load();
    } catch (_) {}
    if (!mounted) return;
    try {
      await precacheImage(_bgImage!, context);
    } catch (_) {}
    if (!mounted) return;
    // Recupera la sesión guardada (si hay internet); nunca tarda más de 4 s.
    await Sesion.restaurar().timeout(
      const Duration(seconds: 4),
      onTimeout: () {},
    );
    if (!mounted) return;

    if (comp != null) _logoC.duration = comp.duration;
    setState(() {
      _comp = comp;
      _ready = true;
    });
    _logoC.forward();

    await Future.delayed(kEsperaFondo);
    if (!mounted) return;
    _bg.forward(); // recupera el color original
    setState(() => _showButton = true);
  }

  @override
  void dispose() {
    _bg.dispose();
    _logoC.dispose();
    _btn.dispose();
    _glow.dispose();
    super.dispose();
  }

  Future<void> _onTap() async {
    if (_pressed) return;
    setState(() {
      _pressed = true;
      _down = false;
    });
    _glow.stop();
    await _btn.forward();
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) =>
            Sesion.esRegistrado ? const HomeScreen() : const OnboardingScreen(),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  // ---------- Botón ----------
  Widget _button() {
    return AnimatedSlide(
      offset: _showButton ? Offset.zero : const Offset(0, 0.5),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: _showButton ? 1 : 0,
        duration: const Duration(milliseconds: 700),
        child: IgnorePointer(
          ignoring: !_showButton,
          child: GestureDetector(
            onTapDown: (_) => setState(() => _down = !_pressed),
            onTapCancel: () => setState(() => _down = false),
            onTap: _onTap,
            child: AnimatedScale(
              scale: _down ? 0.96 : 1,
              duration: const Duration(milliseconds: 120),
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_btn, _glow]),
                  builder: (_, _) => _buttonFrame(_btn.value),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buttonFrame(double v) {
    final t = kCurvaBoton.transform(v);
    final fade = 1 - const Interval(0, 0.4, curve: Curves.easeOut).transform(v);
    final pinPop =
        1 + 0.16 * math.sin(math.pi * const Interval(0.5, 1).transform(v));
    final breathe = Curves.easeInOut.transform(_glow.value) * (1 - t);

    // Estado 0: 236x58 · Estado 1 (Figma): 206x55 con interior 195x47
    final w = _l(236, 206, t);
    final h = _l(58, 55, t);
    final padH = _l(6, 5.5, t);
    final padV = _l(6, 4, t);
    final innerH = h - padV * 2;
    final innerW = _l(innerH, w - padH * 2, t);

    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: C.dark,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: C.mint, width: _l(1.6, 1.4, t)),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: padH + innerH + 12 - 16 * (1 - fade),
            right: 10,
            top: 0,
            bottom: 0,
            child: Opacity(
              opacity: fade,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Iniciemos nuestro viaje',
                  maxLines: 2,
                  style: title(14, C.mint).copyWith(height: 1.25),
                ),
              ),
            ),
          ),
          Positioned(
            left: padH,
            top: padV,
            child: Container(
              width: innerW,
              height: innerH,
              decoration: BoxDecoration(
                color: C.mint,
                borderRadius: BorderRadius.circular(40),
                boxShadow: [
                  BoxShadow(
                    color: C.lime.withValues(
                      alpha: _l(0.35 + 0.25 * breathe, 0.8, t),
                    ),
                    blurRadius: _l(12 + 5 * breathe, 18, t),
                    spreadRadius: _l(0, 2, t),
                    offset: Offset(0, _l(0, 4, t)),
                  ),
                ],
              ),
              child: Center(
                child: Transform.scale(
                  scale: pinPop,
                  child: const CustomPaint(
                    size: Size(15, 20),
                    painter: _PinPainter(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Mientras carga: blanco liso (igual al inicio del fondo lavado,
    // así no se nota el cambio).
    if (!_ready) return const Scaffold(backgroundColor: Colors.white);

    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: _bgImage!,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const ColoredBox(color: C.mint),
          ),
          // Velo blanco que se desvanece: barato y fluido (sin filtros pesados)
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _bg,
              builder: (_, _) {
                final t = Curves.easeInOut.transform(_bg.value);
                return ColoredBox(
                  color: Colors.white.withValues(
                    alpha: kLavadoInicial * (1 - t),
                  ),
                );
              },
            ),
          ),
          Align(
            alignment: const Alignment(0, -0.70),
            child: RepaintBoundary(
              child: _comp == null
                  ? const SizedBox.shrink()
                  : Lottie(
                      composition: _comp,
                      controller: _logoC,
                      width: w * kAnchoLogo,
                      fit: BoxFit.contain,
                      frameRate: FrameRate(kFpsLogo),
                    ),
            ),
          ),
          Align(alignment: const Alignment(0, 0.88), child: _button()),
        ],
      ),
    );
  }
}

/// Pin del diseño: relleno gris, trazo oscuro y centro menta.
class _PinPainter extends CustomPainter {
  const _PinPainter();
  @override
  void paint(Canvas canvas, Size size) {
    const sw = 1.8;
    final cx = size.width / 2;
    final rr = size.width / 2 - sw / 2;
    final c = Offset(cx, rr + sw / 2);
    final tip = Offset(cx, size.height - sw / 2);
    final d = tip.dy - c.dy;
    final theta = math.acos(rr / d);
    final a1 = math.pi / 2 + theta;
    final p1 = c + Offset(math.cos(a1), math.sin(a1)) * rr;

    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(p1.dx, p1.dy)
      ..arcTo(
        Rect.fromCircle(center: c, radius: rr),
        a1,
        2 * math.pi - 2 * theta,
        false,
      )
      ..close();

    canvas.drawPath(path, Paint()..color = const Color(0xFFC3CAC5));
    final stroke = Paint()
      ..color = C.dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, stroke);

    final hole = rr * 0.42;
    canvas.drawCircle(c, hole, Paint()..color = C.mint);
    canvas.drawCircle(c, hole, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
