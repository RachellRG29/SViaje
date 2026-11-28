import 'package:flutter/material.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../widgets/app_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _i = 0;

  static const _texts = [
    'Explora El Salvador como una aventura: gana puntos, sube de nivel y descubre lugares inexplorados.',
    'SViaje convierte cada visita en progreso, rutas para llegar, comunidad que suma para turistas locales y extranjeros.',
  ];

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _go(int p) => _pc.animateToPage(
    p,
    duration: const Duration(milliseconds: 350),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          img(A.splash),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(36),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: PageView(
                        controller: _pc,
                        onPageChanged: (v) => setState(() => _i = v),
                        children: [
                          _page(A.onb1, _texts[0]),
                          _page(A.onb2, _texts[1]),
                          _lastPage(),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 70,
                            child: _i > 0
                                ? TextButton(
                                    onPressed: () => _go(_i - 1),
                                    child: Text('Atrás', style: body(14)),
                                  )
                                : null,
                          ),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                3,
                                (k) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  width: k == _i ? 22 : 12,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: k == _i
                                        ? C.blue
                                        : Colors.transparent,
                                    border: Border.all(color: C.blue),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 100,
                            child: _i < 2
                                ? pillButton(
                                    'Siguiente',
                                    () => _go(_i + 1),
                                    w: 100,
                                  )
                                : null,
                          ),
                        ],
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

  Widget _page(String image, String text) => Column(
    children: [
      Expanded(
        flex: 6,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: img(image),
          ),
        ),
      ),
      logo(34, C.blue),
      Expanded(
        flex: 3,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(text, textAlign: TextAlign.center, style: body(18)),
        ),
      ),
    ],
  );

  Widget _lastPage() => Column(
    children: [
      Expanded(
        flex: 4,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: img(A.onb3),
          ),
        ),
      ),
      logo(34, C.blue),
      Expanded(
        flex: 6,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _bullet(
                  'Suma XP, insignias y títulos por cada lugar que visitas',
                ),
                const SizedBox(height: 10),
                _bullet(
                  'Descubre y aporta sitios locales o visitados por la comunidad',
                ),
                const SizedBox(height: 16),
                pillButton(
                  'Registrarme',
                  () => Navigator.pushNamed(context, '/register'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () =>
                      Navigator.pushReplacementNamed(context, '/home'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: C.mint,
                    fixedSize: const Size(220, 44),
                    side: const BorderSide(color: C.lime, width: 2),
                    shape: const StadiumBorder(),
                  ),
                  child: Text('Entrar como invitado', style: body(15)),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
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
