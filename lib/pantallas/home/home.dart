import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../widgets/app_widgets.dart';

enum Stage { chest, challenge, arrived, reward }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  Stage _stage = Stage.chest;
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

  Marker _pin(LatLng p, IconData i, Color bg, Color fg) => Marker(
    point: p,
    width: 46,
    height: 46,
    child: Container(
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
      ),
      child: Icon(i, color: fg),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                  _pin(_me, Icons.location_on, Colors.redAccent, Colors.white),
                  _pin(_route[1], Icons.beach_access, C.blue, Colors.white),
                  _pin(_route[2], Icons.flight, C.dark, Colors.white),
                  _pin(_route[3], Icons.ramen_dining, Colors.white, C.dark),
                  if (_stage != Stage.chest)
                    _pin(
                      const LatLng(13.6905, -89.2135),
                      Icons.card_giftcard,
                      Colors.purple.shade200,
                      Colors.white,
                    ),
                ],
              ),
            ],
          ),
          _header(),
          Positioned(left: 14, right: 14, bottom: 90, child: _panel()),
          Positioned(left: 0, right: 0, bottom: 18, child: _navbar()),
        ],
      ),
    );
  }

  Widget _header() => SafeArea(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('¿A dónde vamos,\nInvitado?', style: title(22)),
              ),
              ClipOval(
                child: SizedBox(width: 54, height: 54, child: img(A.avatar)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            style: body(15),
            decoration: InputDecoration(
              hintText: '¿Qué lugar quieres descubrir?',
              hintStyle: body(15),
              suffixIcon: const Icon(Icons.search, color: C.dark),
              contentPadding: const EdgeInsets.symmetric(horizontal: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: const BorderSide(color: C.dark),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 30,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (var k = 0; k < _chips.length; k++)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: C.mint,
                      border: k == 0 ? Border.all(color: C.blue) : null,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(_chips[k], style: body(13)),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _panel() {
    switch (_stage) {
      case Stage.chest:
        return _card(
          image: A.chest,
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
          image: A.chestMap,
          tag: 'Tu primer mapa',
          text: 'Enhorabuena has conseguido tu primer mapa, ahora revísalo y descubre más sitios turísticos de nuestro hermoso país.',
          button: 'Exploremos',
          // Invitado: para guardar el mapa debe registrarse
          onTap: () => Navigator.pushNamed(context, '/aviso'),
        );
    }
  }

  Widget _card({
    required String image,
    required String tag,
    String? badge,
    required String text,
    required String button,
    required VoidCallback onTap,
  }) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 130,
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: img(image),
                ),
              ),
              Positioned(left: 0, bottom: 0, child: _label(tag, title(18))),
              if (badge != null)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: _label(badge, body(14, C.blue)),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(text, style: body(14)),
        ),
        pillButton(button, onTap, w: 200),
      ],
    ),
  );

  Widget _label(String t, TextStyle s) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: C.mint,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(t, style: s),
  );

  Widget _challenge(String btn, VoidCallback onTap, {bool arrived = false}) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Brújula simulada: sustituir por flutter_compass + geolocator
            AnimatedBuilder(
              animation: _compass,
              builder: (_, _) => Transform.rotate(
                angle: arrived ? 0 : math.sin(_compass.value * math.pi) * .8,
                child: const Icon(
                  Icons.explore,
                  size: 44,
                  color: Colors.redAccent,
                ),
              ),
            ),
            Text('Tu primer reto', style: title(18)),
            const SizedBox(height: 6),
            Text(
              'Dirígete hacia la ruta que te indica en el mapa que se encuentra cerca de ti y al estar cerca aparecerá tu primer mapa secreto',
              textAlign: TextAlign.center,
              style: body(13),
            ),
            const SizedBox(height: 10),
            pillButton(btn, onTap, w: 200),
          ],
        ),
      );

  Widget _navbar() {
    Widget item(IconData i, {bool sel = false, String? label}) => Container(
      padding: EdgeInsets.symmetric(horizontal: sel ? 14 : 10, vertical: 8),
      decoration: BoxDecoration(
        color: C.lime,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(i, size: 22, color: C.dark),
          if (label != null) ...[
            const SizedBox(width: 6),
            Text(label, style: body(14)),
          ],
        ],
      ),
    );
    return Center(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: C.dark,
          borderRadius: BorderRadius.circular(34),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            item(Icons.home_outlined, sel: true, label: 'Mapa'),
            const SizedBox(width: 12),
            item(Icons.location_city),
            const SizedBox(width: 12),
            item(Icons.storefront),
            const SizedBox(width: 12),
            ClipOval(
              child: SizedBox(width: 38, height: 38, child: img(A.avatar)),
            ),
          ],
        ),
      ),
    );
  }
}
