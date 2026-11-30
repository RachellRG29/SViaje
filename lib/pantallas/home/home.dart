import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../tema/estado.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/sviaje_navbar.dart';

/// Pasos del reto del cofre. Para el invitado:
/// chest -> cofre 0 (cerrado), reward -> cofre 3 (abierto con monedas y mapa).
enum Stage { chest, challenge, arrived, reward }

/// Tipo de cofre según el usuario (por ahora solo invitado; luego dependerá del nivel:
/// comun 1-30, pcomun 31-60, raro 61-90, especial 91-120, legendario 121-160, ethereal 161-200).
const String kTipoCofre = 'invitado';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  Stage _stage = Stage.chest;
  int _chip = 0;

  late final AnimationController _compass = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat(reverse: true);

  static const _me = LatLng(13.6929, -89.2182);
  static const _route = [
    LatLng(13.6929, -89.2182),
    LatLng(13.6950, -89.2182),
    LatLng(13.6950, -89.2150),
    LatLng(13.6985, -89.2150),
  ];
  static const _chips = [
    'Naturaleza',
    'Playa',
    'Gastronomía',
    'Explorar',
    'Cultura',
  ];

  @override
  void dispose() {
    _compass.dispose();
    super.dispose();
  }

  Marker _pin(LatLng p, IconData i, Color bg, Color fg, {Color? glow}) =>
      Marker(
        point: p,
        width: 46,
        height: 46,
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: glow ?? Colors.black26,
                blurRadius: glow == null ? 6 : 14,
              ),
            ],
          ),
          child: Icon(i, color: fg),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    return Scaffold(
      // El teclado no debe empujar/aplastar el mapa ni los paneles
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          FlutterMap(
            options: const MapOptions(initialCenter: _me, initialZoom: 15.5),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.sviaje.app',
              ),
              PolylineLayer(
                polylines: [
                  Polyline(points: _route, color: C.blue, strokeWidth: 5),
                ],
              ),
              MarkerLayer(
                markers: [
                  _pin(
                    _me,
                    Icons.location_on,
                    Colors.redAccent,
                    Colors.white,
                    glow: Colors.redAccent.withValues(alpha: 0.5),
                  ),
                  _pin(_route[1], Icons.beach_access, C.blue, Colors.white),
                  _pin(_route[2], Icons.flight, C.dark, Colors.white),
                  _pin(_route[3], Icons.ramen_dining, Colors.white, C.dark),
                  _pin(
                    const LatLng(13.6915, -89.2128),
                    Icons.account_balance,
                    C.lime,
                    C.dark,
                  ),
                  if (_stage != Stage.chest)
                    _pin(
                      const LatLng(13.6905, -89.2135),
                      Icons.card_giftcard,
                      Colors.purple.shade200,
                      Colors.white,
                      glow: Colors.purple.withValues(alpha: 0.35),
                    ),
                ],
              ),
            ],
          ),
          // Cabecera blanca + chips sobre el mapa
          Positioned(left: 0, right: 0, top: 0, child: _header(pad.top)),
          // Panel del reto (con animación suave al cambiar de paso)
          Positioned(
            left: 14,
            right: 14,
            bottom: pad.bottom + 84,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (w, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.08),
                    end: Offset.zero,
                  ).animate(a),
                  child: w,
                ),
              ),
              child: KeyedSubtree(key: ValueKey(_stage), child: _panel()),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: pad.bottom + 14,
            child: const SviajeNavbar(selected: 0),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- cabecera
  Widget _header(double top) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        padding: EdgeInsets.fromLTRB(20, top + 14, 20, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(30),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('¿A dónde vamos,\nInvitado?', style: title(20)),
                ),
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(shape: BoxShape.circle),
                  child: ValueListenableBuilder<AvatarInfo>(
                    valueListenable: avatarSel,
                    builder: (_, a, _) => ClipOval(child: img(a.archivo)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 38,
              child: TextField(
                style: body(14),
                decoration: InputDecoration(
                  hintText: '¿Qué lugar quieres descubrir?',
                  hintStyle: body(14),
                  isDense: true,
                  suffixIcon: const Icon(Icons.search, color: C.dark, size: 20),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: const BorderSide(color: C.dark),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: const BorderSide(color: C.blue, width: 1.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 26,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          scrollDirection: Axis.horizontal,
          itemCount: _chips.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, k) => GestureDetector(
            onTap: () => setState(() => _chip = k),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: C.mint,
                border: k == _chip
                    ? Border.all(color: C.blue, width: 1.2)
                    : null,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(_chips[k], style: body(12)),
            ),
          ),
        ),
      ),
    ],
  );

  // ------------------------------------------------------------------ panel
  Widget _panel() {
    switch (_stage) {
      case Stage.chest:
        return _card(
          estado: 0,
          tag: 'Cofre sorpresa',
          badge: 'a 450 m',
          text: 'Completa el reto y recibe tu mapa secreto de un sitio que pocos locales conocen.',
          button: 'Aceptar reto',
          onTap: () => setState(() => _stage = Stage.challenge),
        );
      case Stage.challenge:
        return _challenge(
          '450 m',
          () => setState(() => _stage = Stage.arrived),
        );
      case Stage.arrived:
        return _challenge(
          'Recoger mapa',
          () => setState(() => _stage = Stage.reward),
          arrived: true,
        );
      case Stage.reward:
        return _card(
          estado: 3,
          tag: 'Tu primer mapa',
          text: 'Enhorabuena has conseguido tu primer mapa, ahora revísalo y descubre más sitios turísticos de nuestro hermoso país.',
          footer: 'Nos vemos pronto!',
          button: 'Exploremos',
          // Invitado: para guardar el mapa debe registrarse
          onTap: () => Navigator.pushNamed(context, '/aviso'),
        );
    }
  }

  BoxDecoration get _panelDeco => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(28),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.14),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ],
  );

  Widget _card({
    required int estado,
    required String tag,
    String? badge,
    required String text,
    String? footer,
    required String button,
    required VoidCallback onTap,
  }) {
    final abierto = estado == 3;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _panelDeco,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: abierto ? 140 : 125,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Fondo de pasto
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: img(A.pastoInvitado),
                  ),
                ),
                // Cofre (cerrado o abierto con mapa); el abierto sobresale un poco
                Positioned(
                  left: 0,
                  right: 0,
                  top: abierto ? -22 : 0,
                  bottom: 0,
                  child: img(A.cofre(kTipoCofre, estado), fit: BoxFit.contain),
                ),
                Positioned(left: 0, bottom: 0, child: _etiqueta(tag)),
                if (badge != null)
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: C.lime,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(badge, style: body(13, C.blue)),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
            child: Text(text, style: body(13)),
          ),
          if (footer == null)
            pillButton(button, onTap, w: 200, h: 34)
          else
            Row(
              children: [
                Expanded(child: Text(footer, style: body(12))),
                pillButton(button, onTap, w: 150, h: 34),
              ],
            ),
        ],
      ),
    );
  }

  /// Pestaña blanca pegada abajo a la izquierda de la imagen.
  Widget _etiqueta(String t) => Container(
    padding: const EdgeInsets.fromLTRB(4, 6, 14, 2),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.only(topRight: Radius.circular(18)),
    ),
    child: Text(t, style: title(17)),
  );

  Widget _challenge(String btn, VoidCallback onTap, {bool arrived = false}) =>
      Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 28),
            padding: const EdgeInsets.fromLTRB(16, 34, 16, 14),
            decoration: _panelDeco,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Tu primer reto', style: title(17)),
                const SizedBox(height: 8),
                Text(
                  'Dirígete hacia la ruta que te indica en el mapa que se encuentra cerca de ti y al estar cerca aparecerá tu primer mapa secreto',
                  textAlign: TextAlign.center,
                  style: body(12.5),
                ),
                const SizedBox(height: 12),
                pillButton(btn, onTap, w: 200, h: 34),
              ],
            ),
          ),
          // Brújula en un círculo blanco que sobresale por arriba
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.redAccent.withValues(alpha: 0.35),
                  blurRadius: 14,
                ),
              ],
            ),
            // Brújula simulada: sustituir por flutter_compass + geolocator
            child: AnimatedBuilder(
              animation: _compass,
              builder: (_, _) => Transform.rotate(
                angle: arrived ? 0 : math.sin(_compass.value * math.pi) * .8,
                child: const Icon(
                  Icons.explore_outlined,
                  size: 34,
                  color: Colors.redAccent,
                ),
              ),
            ),
          ),
        ],
      );
}
