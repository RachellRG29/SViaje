import 'package:flutter/material.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../widgets/app_widgets.dart';

/// Fondo sobreexpuesto (blanco) que tras 1 s recupera su color.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      _c.forward();
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _expanded = true);
      });
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          img(A.splash),
          AnimatedBuilder(
            animation: _c,
            builder: (_, _) => Container(
              color: Colors.white.withValues(alpha: 0.85 * (1 - _c.value)),
            ),
          ),
          Align(
            alignment: const Alignment(0, -0.5),
            child: FadeTransition(opacity: _c, child: logo(64)),
          ),
          Align(
            alignment: const Alignment(0, 0.9),
            child: GestureDetector(
              onTap: () =>
                  Navigator.pushReplacementNamed(context, '/onboarding'),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                width: _expanded ? 270 : 64,
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: _expanded ? C.dark : C.mint,
                  borderRadius: BorderRadius.circular(40),
                  boxShadow: [
                    BoxShadow(
                      color: C.lime.withValues(alpha: .7),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: C.mint,
                      child: Icon(Icons.location_on_outlined, color: C.dark),
                    ),
                    if (_expanded)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Text(
                            'Iniciemos nuestro viaje',
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            style: body(15, Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
