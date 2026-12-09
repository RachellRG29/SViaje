import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:flutter_svg/flutter_svg.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../tema/estado.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/sviaje_navbar.dart';
import '../../servicios/sesion.dart';
import '../../widgets/toast.dart';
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
        const SizedBox(height: 16),
        _cuenta(),
      ],
    ),
  );

  /// Invitado: invitación a registrarse. Registrado: cerrar sesión.
  Widget _cuenta() => Sesion.esInvitado
      ? pillButton(
          'Registrarme',
          () => Navigator.of(context).pushNamed('/register'),
          w: 220,
          h: 42,
        )
      : TextButton(
          onPressed: () async {
            await Sesion.cerrarSesion();
            if (!mounted) return;
            Toast.mostrar(context, 'Sesión cerrada');
            Navigator.of(context)
                .pushNamedAndRemoveUntil('/home', (_) => false);
          },
          child: Text('Cerrar sesión', style: body(15, C.blue)),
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
  // Se redibuja cada vez que se gana o compra un coleccionable.
  Widget _pestanaColeccionables() => ValueListenableBuilder<Set<String>>(
    valueListenable: desbloqueados,
    builder: (context, _, _) => Padding(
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
                    // Siempre 8 casillas (las vacías esperan nuevos coleccionables)
                    final total = kMarcos.length < 8 ? 8 : kMarcos.length;
                    return ValueListenableBuilder<MarcoInfo>(
                      valueListenable: marcoSel,
                      builder: (_, sel, _) => Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < total; i++)
                            _Marco(
                              size: s,
                              marco: i < kMarcos.length ? kMarcos[i] : null,
                              elegido:
                                  i < kMarcos.length && kMarcos[i].id == sel.id,
                            ),
                        ],
                      ),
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
                    final total = kFondos.length < 6 ? 6 : kFondos.length;
                    return ValueListenableBuilder<FondoInfo>(
                      valueListenable: fondoSel,
                      builder: (_, sel, _) => Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < total; i++)
                            _Fondo(
                              w: w,
                              fondo: i < kFondos.length ? kFondos[i] : null,
                              elegido:
                                  i < kFondos.length && kFondos[i].id == sel.id,
                            ),
                        ],
                      ),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _tituloSeccion('Mis stickers'),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Gánalos abriendo cofres y completando retos, o consigue el paquete completo en la tienda.',
                    style: body(12),
                  ),
                ),
                for (final p in kPaquetesStickers) ...[
                  const SizedBox(height: 14),
                  _PaqueteVista(paquete: p),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Aviso al tocar un coleccionable bloqueado: cómo conseguirlo.
void _avisoBloqueado(BuildContext context, String que) {
  Toast.mostrar(
    context,
    'Gana $que en cofres y retos, o consíguelo ya en la tienda',
    accion: 'Tienda',
    onAccion: () => SviajeNavbar.irA(context, 2, 3),
  );
}

// ------------------------------------------------------------- stickers
class _PaqueteVista extends StatelessWidget {
  const _PaqueteVista({required this.paquete});
  final PaqueteStickers paquete;

  @override
  Widget build(BuildContext context) {
    final p = paquete;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Text(p.nombre, style: title(13.5)),
              if (p.premium) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: C.blue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('Premium', style: body(10.5, Colors.white)),
                ),
              ],
              const Spacer(),
              Text(
                '${p.conseguidos}/${p.stickers.length}',
                style: body(12, p.completo ? C.blue : C.dark),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: p.conseguidos / p.stickers.length,
            minHeight: 5,
            backgroundColor: C.mint,
            color: C.blue,
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (_, c) {
            final s = (c.maxWidth - 4 * 8) / 5;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final st in p.stickers) _Sticker(size: s, sticker: st),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Sticker extends StatelessWidget {
  const _Sticker({required this.size, required this.sticker});
  final double size;
  final StickerInfo sticker;

  // Matriz de escala de grises para los bloqueados.
  static const _gris = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final st = sticker;
    final bloqueado = !st.desbloqueado;
    final imagen = Image.asset(
      'assets/images/${st.archivo}',
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) =>
          const Icon(Icons.image_not_supported_outlined, color: Colors.black26),
    );
    return GestureDetector(
      onTap: () => bloqueado
          ? _avisoBloqueado(context, 'este sticker')
          : _verSticker(context, st),
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: bloqueado ? const Color(0xFFF1F1F1) : C.mint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: bloqueado
            ? Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: 0.3,
                    child: ColorFiltered(colorFilter: _gris, child: imagen),
                  ),
                  const Icon(Icons.lock_outline, size: 18, color: C.dark),
                ],
              )
            : imagen,
      ),
    );
  }
}

void _verSticker(BuildContext context, StickerInfo st) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text(st.nombre, style: title(17), textAlign: TextAlign.center),
      content: SizedBox(
        width: 180,
        height: 180,
        child: Image.asset(
          'assets/images/${st.archivo}',
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text('Cerrar', style: body(15, C.blue)),
        ),
      ],
    ),
  );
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
                  ValueListenableBuilder<FondoInfo>(
                    valueListenable: fondoSel,
                    builder: (_, f, _) => AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Image.asset(
                        'assets/images/${f.archivo}',
                        key: ValueKey(f.id),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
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
                  Text(Sesion.nombreCorto, style: title(18)),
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
  /// Cuánto sobresale un marco de imagen respecto al avatar (1.0 = igual).
  static const double kEscalaMarco = 1;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ElegirAvatarScreen())),
    child: SizedBox(
      width: 148,
      height: 148,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          ValueListenableBuilder<MarcoInfo>(
            valueListenable: marcoSel,
            builder: (_, m, _) => _avatarConMarco(m),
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

  Widget _foto(double d) => ValueListenableBuilder<AvatarInfo>(
    valueListenable: avatarSel,
    builder: (_, a, _) => SizedBox(
      width: d,
      height: d,
      child: ClipOval(child: img(a.archivo)),
    ),
  );

  Widget _avatarConMarco(MarcoInfo m) {
    // Marco de imagen (coleccionable): avatar un poco más chico + marco encima
    if (m.archivo != null) {
      return Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          _foto(136),
          IgnorePointer(
            child: Image.asset(
              'assets/images/${m.archivo}',
              width: 170 * kEscalaMarco,
              height: 170 * kEscalaMarco,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ],
      );
    }
    // Marco predeterminado punteado
    if (m.punteado) {
      return Stack(
        alignment: Alignment.center,
        children: [
          _foto(140),
          CustomPaint(
            size: const Size(148, 148),
            painter: _Aro(m.color ?? C.blue, true),
          ),
        ],
      );
    }
    // Marco predeterminado: aro azul liso
    return Container(
      width: 148,
      height: 148,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: m.color ?? C.blue,
        shape: BoxShape.circle,
      ),
      child: _foto(142),
    );
  }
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
class _Marco extends StatelessWidget {
  const _Marco({
    required this.size,
    required this.marco,
    required this.elegido,
  });
  final double size;
  final MarcoInfo? marco; // null = casilla vacía
  final bool elegido;

  @override
  Widget build(BuildContext context) {
    final m = marco;
    Widget? dentro;
    if (m != null) {
      dentro = m.archivo != null
          ? Image.asset(
              'assets/images/${m.archivo}',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            )
          : CustomPaint(painter: _Aro(m.color ?? C.blue, m.punteado));
    }
    final bloqueado = m != null && !m.desbloqueado;
    return GestureDetector(
      // Solo se pueden elegir los desbloqueados; los demás dicen cómo ganarlos.
      onTap: m == null
          ? null
          : bloqueado
          ? () => _avisoBloqueado(context, 'este marco')
          : () => marcoSel.value = m,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: size,
        height: size,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: elegido ? C.blue : Colors.black38,
            width: elegido ? 1.6 : 1,
          ),
        ),
        child: bloqueado
            ? Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(opacity: 0.35, child: dentro),
                  const Icon(Icons.lock_outline, size: 20, color: C.dark),
                ],
              )
            : dentro,
      ),
    );
  }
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
  const _Fondo({required this.w, required this.fondo, required this.elegido});
  final double w;
  final FondoInfo? fondo; // null = casilla vacía
  final bool elegido;

  @override
  Widget build(BuildContext context) {
    final f = fondo;
    final bloqueado = f != null && !f.desbloqueado;
    return GestureDetector(
      onTap: f == null
          ? null
          : bloqueado
          ? () => _avisoBloqueado(context, 'este fondo')
          : () => fondoSel.value = f,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: w,
        height: w * 0.62,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: elegido ? C.blue : Colors.transparent,
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: f == null
              ? const ColoredBox(color: Color(0xFFD9D9D9))
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/images/${f.archivo}',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: Color(0xFFD9D9D9)),
                    ),
                    if (bloqueado)
                      const ColoredBox(
                        color: Color(0x88FFFFFF),
                        child: Icon(Icons.lock_outline, color: C.dark),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
