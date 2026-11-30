import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:flutter_svg/flutter_svg.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../tema/estado.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/sviaje_navbar.dart';
import 'elegir_avatar.dart';

/// Pantalla de Perfil con tres pestañas: Perfil, Insignias y Coleccionables.
class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});
  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  int _tab = 0;
  static const _tabs = ['Perfil', 'Insignias', 'Coleccionables'];

  // Datos de ejemplo (luego vendrán del backend)
  static const _visitas = [
    ('Parque nacional el Boquerón', '1.6 km - 2 horas', 'visitas/boqueron.png'),
    ('Jardín Botánico La Laguna', '5.3 km - 3.4 horas', 'visitas/jardin.png'),
    ('Parque nacional el Boquerón', '1.6 km - 2 horas', 'visitas/boqueron.png'),
    ('Jardín Botánico La Laguna', '5.3 km - 3.4 horas', 'visitas/jardin.png'),
  ];

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    return Scaffold(
      backgroundColor: C.mint,
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(bottom: pad.bottom + 100),
            child: Column(
              children: [
                _Cabecera(top: pad.top),
                const SizedBox(height: 14),
                _pestanas(),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: KeyedSubtree(key: ValueKey(_tab), child: _contenido()),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: pad.bottom + 14,
            child: const SviajeNavbar(selected: 3),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- pestañas
  Widget _pestanas() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Row(
      children: [
        for (var i = 0; i < _tabs.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == _tab ? C.blue : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _tabs[i],
                  style: body(15, i == _tab ? Colors.white : C.blue),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _contenido() {
    switch (_tab) {
      case 0:
        return _pestanaPerfil();
      case 1:
        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text('próximamente', style: title(18)),
        );
      default:
        return _pestanaColeccionables();
    }
  }

  // ------------------------------------------------------------------ Perfil
  BoxDecoration get _tarjeta => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(22),
  );

  Widget _pestanaPerfil() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: _tarjeta,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _stat(
                Icons.map_rounded,
                const Color(0xFFE5483B),
                '29',
                'Visitas',
              ),
              _stat(
                Icons.location_on_rounded,
                const Color(0xFFEF5D8A),
                '7',
                'Insignias',
              ),
              _stat(
                Icons.workspace_premium_rounded,
                const Color(0xFFF2B01E),
                '2',
                'Coleccionables',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 4),
          decoration: _tarjeta,
          child: Column(
            children: [
              _tituloSeccion('Mis visitas'),
              const SizedBox(height: 10),
              for (final v in _visitas) _visita(v.$1, v.$2, v.$3),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _stat(IconData i, Color c, String n, String t) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(i, size: 38, color: c),
      const SizedBox(height: 2),
      Text(n, style: title(16)),
      Text(t, style: body(12)),
    ],
  );

  Widget _tituloSeccion(String t) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(t, style: title(15)),
        Text('Ver todo', style: body(11)),
      ],
    ),
  );

  Widget _visita(String nombre, String detalle, String foto) => Container(
    height: 78,
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: C.dark.withValues(alpha: 0.7), width: 0.8),
    ),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.horizontal(
            left: Radius.circular(21),
            right: Radius.circular(8),
          ),
          child: SizedBox(
            width: 108,
            height: double.infinity,
            child: img(foto),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nombre,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: title(13),
              ),
              const SizedBox(height: 4),
              Text(detalle, style: body(11)),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: C.dark),
        const SizedBox(width: 8),
      ],
    ),
  );

  // ---------------------------------------------------------- Coleccionables
  Widget _pestanaColeccionables() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _tarjeta,
          child: Column(
            children: [
              _tituloSeccion('Mis marcos'),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (_, c) {
                  final s = (c.maxWidth - 3 * 8) / 4;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < _marcos.length; i++)
                        _Marco(size: s, marco: _marcos[i], elegido: i == 0),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _tarjeta,
          child: Column(
            children: [
              _tituloSeccion('Mis fondos'),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (_, c) {
                  final w = (c.maxWidth - 2 * 8) / 3;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in _fondos) _Fondo(w: w, archivo: f),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    ),
  );

  static const _marcos = <_MarcoDef>[
    _MarcoDef(C.blue),
    _MarcoDef(C.blue, dashed: true),
    _MarcoDef(Color(0xFF2BB5C4)),
    _MarcoDef(Color(0xFFD9A63A)),
    _MarcoDef(Color(0xFF7E8FE0)),
    _MarcoDef(Color(0xFFE0A774)),
    _MarcoDef(Color(0xFF4C9B52)),
    _MarcoDef(null),
  ];
  static const _fondos = [
    'fondos/volcan.png',
    'fondos/lavanda.png',
    null,
    null,
    null,
    null,
  ];
}

// -------------------------------------------------------------- cabecera
class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.top});
  final double top;

  @override
  Widget build(BuildContext context) {
    final alto = top + 285;
    return SizedBox(
      height: alto,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Fondo: volcán difuminado (si no hay imagen, degradado menta/lima)
          Positioned.fill(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(30),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFD8EFE2), Color(0xFFBFD9C4)],
                      ),
                    ),
                  ),
                  Image.asset(
                    'assets/images/bg-perfil.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                  // Lavado menta para que se lean los textos
                  ColoredBox(color: C.mint.withValues(alpha: 0.35)),
                ],
              ),
            ),
          ),
          // Volver
          Positioned(
            left: 14,
            top: top + 12,
            child: GestureDetector(
              onTap: () {
                SviajeNavbar.irA(context, 0, -1);
              },
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: C.dark,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.chevron_left, color: Colors.white),
              ),
            ),
          ),
          // Racha (llama)
          Positioned(right: 14, top: top + 14, child: const _Llama()),
          // Avatar con anillo azul y lápiz
          Positioned(
            top: top + 12,
            left: 0,
            right: 0,
            child: Center(child: _AvatarGrande()),
          ),
          // Nombre y tipo de turista
          Positioned(
            top: top + 160,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<AvatarInfo>(
              valueListenable: avatarSel,
              builder: (_, a, _) => Column(
                children: [
                  Text('Nombre Apellido', style: title(18)),
                  const SizedBox(height: 2),
                  Text(a.nombre, style: body(13)),
                ],
              ),
            ),
          ),
          // Nivel + barra de experiencia
          const Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            height: 76,
            child: _Nivel(),
          ),
        ],
      ),
    );
  }
}

class _Llama extends StatelessWidget {
  const _Llama();
  @override
  Widget build(BuildContext context) => Container(
    height: 28,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.local_fire_department_outlined,
          size: 18,
          color: C.dark,
        ),
        const SizedBox(width: 4),
        Text('0', style: body(15)),
      ],
    ),
  );
}

class _AvatarGrande extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ElegirAvatarScreen())),
    child: SizedBox(
      width: 148,
      height: 148,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ValueListenableBuilder<AvatarInfo>(
            valueListenable: avatarSel,
            builder: (_, a, _) => Container(
              width: 148,
              height: 148,
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: C.blue,
                shape: BoxShape.circle,
              ),
              child: ClipOval(child: img(a.archivo)),
            ),
          ),
          Positioned(
            right: 6,
            bottom: 8,
            child: Container(
              width: 26,
              height: 26,
              decoration: const BoxDecoration(
                color: C.blue,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(5),
              child: SvgPicture.asset(
                A.iconLapiz,
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Nivel extends StatelessWidget {
  const _Nivel();
  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      // Barra de experiencia (queda detrás del círculo de nivel)
      Positioned(
        left: 45,
        right: 0,
        top: 20,
        height: 40,
        child: Container(
          padding: const EdgeInsets.fromLTRB(52, 0, 14, 0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                C.lime.withValues(alpha: 0.9),
                C.lime.withValues(alpha: 0.35),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: 0.06,
                    child: Container(
                      decoration: BoxDecoration(
                        color: C.blue,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text('1/20', style: body(13)),
            ],
          ),
        ),
      ),
      // Círculo de nivel exportado de Figma (assets/images/nivel-perfil.png)
      Positioned(
        left: -15,
        top: -15,
        width: 110,
        height: 110,
        child: Stack(
          alignment: const Alignment(0, 0.18),
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/${A.nivelPerfil}',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const _NivelRespaldo(),
              ),
            ),
            Text('Nivel 1', style: body(14)),
          ],
        ),
      ),
    ],
  );
}

/// Dibujo de respaldo si todavía no existe nivel-perfil.png.
class _NivelRespaldo extends StatelessWidget {
  const _NivelRespaldo();
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _AroNivel(),
    child: Center(
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: C.lime.withValues(alpha: 0.7), blurRadius: 10),
          ],
        ),
      ),
    ),
  );
}

/// Aro blanco abierto alrededor del nivel (solo en el respaldo).
class _AroNivel extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = Colors.white;
    final r = Rect.fromLTWH(1.5, 1.5, s.width - 3, s.height - 3);
    canvas.drawArc(r, math.pi * 0.62, math.pi * 1.76, false, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ------------------------------------------------------ marcos y fondos
class _MarcoDef {
  final Color? color;
  final bool dashed;
  const _MarcoDef(this.color, {this.dashed = false});
}

class _Marco extends StatelessWidget {
  const _Marco({
    required this.size,
    required this.marco,
    required this.elegido,
  });
  final double size;
  final _MarcoDef marco;
  final bool elegido;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: elegido ? C.blue : Colors.black38,
        width: elegido ? 1.4 : 1,
      ),
    ),
    child: marco.color == null
        ? null
        : CustomPaint(painter: _Aro(marco.color!, marco.dashed)),
  );
}

class _Aro extends CustomPainter {
  _Aro(this.color, this.dashed);
  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..color = color;
    final r = Rect.fromLTWH(1.6, 1.6, s.width - 3.2, s.height - 3.2);
    if (!dashed) {
      canvas.drawOval(r, p);
      return;
    }
    const n = 14;
    for (var i = 0; i < n; i++) {
      canvas.drawArc(r, i * 2 * math.pi / n, math.pi / n * 1.4, false, p);
    }
  }

  @override
  bool shouldRepaint(covariant _Aro old) =>
      old.color != color || old.dashed != dashed;
}

class _Fondo extends StatelessWidget {
  const _Fondo({required this.w, required this.archivo});
  final double w;
  final String? archivo;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      width: w,
      height: w * 0.62,
      child: archivo == null
          ? const ColoredBox(color: Color(0xFFD9D9D9))
          : Image.asset(
              'assets/images/$archivo',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: Color(0xFFD9D9D9)),
            ),
    ),
  );
}
