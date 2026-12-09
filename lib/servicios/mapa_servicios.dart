import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart' show IconData, Icons;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' show LatLng, Distance, LengthUnit;

// ============================================================================
//  Búsqueda de lugares (Nominatim / OpenStreetMap) y rutas paso a paso
//  (routing.openstreetmap.de). Son servicios públicos y gratuitos pensados
//  para pruebas y poco tráfico. Para producción conviene un proveedor propio
//  o de pago (Mapbox, Google, OpenRouteService...): solo hay que cambiar las
//  dos funciones `buscar` y `calcular` de este archivo.
// ============================================================================

const _distancia = Distance();

double metrosEntre(LatLng a, LatLng b) => _distancia.as(LengthUnit.Meter, a, b);

String formatoDistancia(double m) {
  if (m < 1000) return '${m.round()} m';
  return '${(m / 1000).toStringAsFixed(m < 10000 ? 1 : 0)} km';
}

String formatoDuracion(double segundos) {
  final min = (segundos / 60).round();
  if (min < 1) return '1 min';
  if (min < 60) return '$min min';
  final h = min ~/ 60, r = min % 60;
  return r == 0 ? '$h h' : '$h h $r min';
}

// ------------------------------------------------------------------- Lugar
class Lugar {
  Lugar({
    required this.id,
    required this.nombre,
    required this.direccion,
    required this.tipo,
    required this.icono,
    required this.punto,
    this.ciudad,
    this.horario,
    this.telefono,
    this.web,
  });

  final String id, nombre, direccion, tipo;
  final IconData icono;
  final LatLng punto;
  final String? ciudad, horario, telefono, web;

  factory Lugar.fromNominatim(Map<String, dynamic> j) {
    final a = (j['address'] as Map?)?.cast<String, dynamic>() ?? {};
    final ex = (j['extratags'] as Map?)?.cast<String, dynamic>() ?? {};
    final display = (j['display_name'] ?? '') as String;

    var nombre = (j['name'] as String?) ?? '';
    if (nombre.isEmpty) nombre = display.split(',').first.trim();

    String? s(Object? v) => (v is String && v.isNotEmpty) ? v : null;
    final ciudad =
        s(a['city']) ??
        s(a['town']) ??
        s(a['village']) ??
        s(a['municipality']) ??
        s(a['county']) ??
        s(a['state']);
    final calle = [
      s(a['road']),
      s(a['suburb']) ?? s(a['neighbourhood']),
    ].whereType<String>().join(', ');
    final direccion = calle.isNotEmpty
        ? [calle, ciudad].whereType<String>().join(', ')
        : display;

    final type = (j['type'] ?? '') as String;
    final cat = (j['category'] ?? j['class'] ?? '') as String;
    final cocina = s(ex['cuisine'])?.split(';').first;

    return Lugar(
      id: '${j['place_id']}',
      nombre: nombre,
      direccion: direccion,
      ciudad: ciudad,
      tipo: _tipoLegible(type, cocina),
      icono: _icono(type, cat),
      punto: LatLng(double.parse('${j['lat']}'), double.parse('${j['lon']}')),
      horario: s(ex['opening_hours']),
      telefono: s(ex['phone']) ?? s(ex['contact:phone']),
      web: s(ex['website']) ?? s(ex['contact:website']),
    );
  }
}

/// Lugar a partir de un resultado de Photon (GeoJSON).
Lugar lugarDePhoton(Map<String, dynamic> f) {
  final p = (f['properties'] as Map).cast<String, dynamic>();
  final c = ((f['geometry'] as Map)['coordinates'] as List);
  String? s(Object? v) =>
      (v is String && v.trim().isNotEmpty) ? v.trim() : null;

  final calle = s(p['street']);
  final numero = s(p['housenumber']);
  final ciudad =
      s(p['city']) ?? s(p['town']) ?? s(p['county']) ?? s(p['state']);
  var nombre = s(p['name']) ?? calle ?? ciudad ?? 'Lugar';
  final partes = <String>[
    if (calle != null && calle != nombre)
      numero == null ? calle : '$calle $numero',
    if (s(p['district']) != null) s(p['district'])!,
    if (ciudad != null && ciudad != nombre) ciudad,
  ];
  final value = (p['osm_value'] ?? '') as String;
  final key = (p['osm_key'] ?? '') as String;
  return Lugar(
    id: '${p['osm_type'] ?? ''}${p['osm_id'] ?? nombre}',
    nombre: nombre,
    direccion: partes.isEmpty
        ? (s(p['state']) ?? 'El Salvador')
        : partes.join(', '),
    ciudad: ciudad,
    tipo: _tipoLegible(value, null),
    icono: _icono(value, key),
    punto: LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
  );
}

const _tipos = {
  'restaurant': 'Restaurante',
  'cafe': 'Cafetería',
  'fast_food': 'Comida rápida',
  'bar': 'Bar',
  'pub': 'Bar',
  'park': 'Parque',
  'garden': 'Jardín',
  'beach': 'Playa',
  'museum': 'Museo',
  'viewpoint': 'Mirador',
  'hotel': 'Hotel',
  'hostel': 'Hostal',
  'guest_house': 'Casa de huéspedes',
  'attraction': 'Atracción turística',
  'peak': 'Cerro',
  'volcano': 'Volcán',
  'nature_reserve': 'Reserva natural',
  'national_park': 'Parque nacional',
  'protected_area': 'Área protegida',
  'church': 'Iglesia',
  'place_of_worship': 'Lugar de culto',
  'supermarket': 'Supermercado',
  'pharmacy': 'Farmacia',
  'hospital': 'Hospital',
  'bank': 'Banco',
  'fuel': 'Gasolinera',
  'theatre': 'Teatro',
  'zoo': 'Zoológico',
  'waterfall': 'Cascada',
  'lake': 'Lago',
  'ruins': 'Ruinas',
  'archaeological_site': 'Sitio arqueológico',
  'city': 'Ciudad',
  'town': 'Pueblo',
  'village': 'Poblado',
  'suburb': 'Colonia',
  'administrative': 'Zona',
  'house': 'Dirección',
  'residential': 'Calle',
};

const _cocinas = {
  'chinese': 'chino',
  'pizza': 'de pizzas',
  'mexican': 'mexicano',
  'italian': 'italiano',
  'american': 'americano',
  'burger': 'de hamburguesas',
  'seafood': 'de mariscos',
  'regional': 'típico',
  'salvadoran': 'salvadoreño',
  'pupusa': 'de pupusas',
  'chicken': 'de pollo',
  'japanese': 'japonés',
  'sushi': 'de sushi',
  'coffee_shop': 'de café',
};

String _tipoLegible(String type, String? cocina) {
  final base = _tipos[type];
  if (base == null) {
    if (type.isEmpty) return 'Lugar';
    final t = type.replaceAll('_', ' ');
    return t[0].toUpperCase() + t.substring(1);
  }
  if (type == 'restaurant' && cocina != null && _cocinas[cocina] != null) {
    return '$base ${_cocinas[cocina]}';
  }
  return base;
}

IconData _icono(String type, String cat) {
  switch (type) {
    case 'restaurant':
    case 'fast_food':
      return Icons.restaurant_rounded;
    case 'cafe':
      return Icons.local_cafe_rounded;
    case 'bar':
    case 'pub':
      return Icons.local_bar_rounded;
    case 'park':
    case 'garden':
    case 'nature_reserve':
    case 'national_park':
    case 'protected_area':
      return Icons.park_rounded;
    case 'beach':
      return Icons.beach_access_rounded;
    case 'museum':
    case 'archaeological_site':
    case 'ruins':
      return Icons.museum_rounded;
    case 'viewpoint':
    case 'peak':
    case 'volcano':
      return Icons.terrain_rounded;
    case 'hotel':
    case 'hostel':
    case 'guest_house':
      return Icons.hotel_rounded;
    case 'waterfall':
    case 'lake':
      return Icons.water_rounded;
  }
  if (cat == 'tourism') return Icons.attractions_rounded;
  return Icons.place_rounded;
}

/// "Abierto" / "Cerrado" si el horario es simple (24/7 o un solo intervalo
/// HH:MM-HH:MM). Devuelve null si no se puede interpretar con certeza.
({bool abierto, String texto})? estadoHorario(String? h, [DateTime? ahora]) {
  if (h == null) return null;
  final t = h.trim();
  if (t == '24/7') return (abierto: true, texto: 'Abierto las 24 horas');
  final m = RegExp(
    r'^(?:[A-Za-z, -]+ )?(\d{1,2}):(\d{2})\s*-\s*(\d{1,2}):(\d{2})$',
  ).firstMatch(t);
  if (m == null) return null;
  final n = ahora ?? DateTime.now();
  final ini = int.parse(m[1]!) * 60 + int.parse(m[2]!);
  final fin = int.parse(m[3]!) * 60 + int.parse(m[4]!);
  final cur = n.hour * 60 + n.minute;
  final abierto = fin > ini
      ? (cur >= ini && cur < fin)
      : (cur >= ini || cur < fin);
  String hora(int min) {
    final hh = (min ~/ 60) % 24, mm = min % 60;
    final h12 = hh % 12 == 0 ? 12 : hh % 12;
    final suf = hh < 12 ? 'a. m.' : 'p. m.';
    return mm == 0 ? '$h12 $suf' : '$h12:${mm.toString().padLeft(2, '0')} $suf';
  }

  return (
    abierto: abierto,
    texto: abierto ? 'Cierra a las ${hora(fin)}' : 'Abre a las ${hora(ini)}',
  );
}

// ---------------------------------------------------------------- Búsqueda
class Buscador {
  static const _cabeceras = {
    'User-Agent': 'SViaje/1.0 (app de turismo de El Salvador)',
    'Accept-Language': 'es',
  };

  /// Busca lugares en El Salvador.
  ///  · [autocompletar] = true (texto que escribe la persona): usa Photon, que
  ///    entiende palabras a medias y errores de ortografía; si falla o no da
  ///    nada, prueba con Nominatim.
  ///  · false (botones de categoría): usa Nominatim directamente.
  static Future<List<Lugar>> buscar(
    String consulta, {
    LatLng? cerca,
    int limite = 8,
    bool autocompletar = true,
  }) async {
    List<Lugar> lista = [];
    if (autocompletar) {
      try {
        lista = await _photon(consulta, cerca, limite);
      } catch (_) {}
    }
    if (lista.isEmpty) lista = await _nominatim(consulta, cerca, limite);
    if (cerca != null) {
      lista.sort(
        (a, b) =>
            metrosEntre(cerca, a.punto).compareTo(metrosEntre(cerca, b.punto)),
      );
    }
    return lista;
  }

  static Future<List<Lugar>> _photon(
    String q,
    LatLng? cerca,
    int limite,
  ) async {
    final p = <String, String>{
      'q': q,
      'limit': '${limite + 4}',
      // Caja de El Salvador: oeste, sur, este, norte
      'bbox': '-90.2,13.1,-87.6,14.5',
      if (cerca != null) 'lat': '${cerca.latitude}',
      if (cerca != null) 'lon': '${cerca.longitude}',
      if (cerca != null) 'location_bias_scale': '0.4',
    };
    final r = await http
        .get(Uri.https('photon.komoot.io', '/api/', p), headers: _cabeceras)
        .timeout(const Duration(seconds: 8));
    if (r.statusCode != 200) throw Exception('photon ${r.statusCode}');
    final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    final vistos = <String>{};
    final out = <Lugar>[];
    for (final f in (j['features'] as List? ?? [])) {
      final fm = (f as Map).cast<String, dynamic>();
      final props = (fm['properties'] as Map?)?.cast<String, dynamic>() ?? {};
      if (props['countrycode'] != null && props['countrycode'] != 'SV') {
        continue;
      }
      final l = lugarDePhoton(fm);
      if (vistos.add('${l.nombre}|${l.direccion}')) out.add(l);
      if (out.length >= limite) break;
    }
    return out;
  }

  static Future<List<Lugar>> _nominatim(
    String consulta,
    LatLng? cerca,
    int limite,
  ) async {
    final p = <String, String>{
      'q': consulta,
      'format': 'jsonv2',
      'addressdetails': '1',
      'extratags': '1',
      'limit': '$limite',
      'countrycodes': 'sv',
      'accept-language': 'es',
    };
    if (cerca != null) {
      const d = 0.35; // ~38 km a la redonda
      p['viewbox'] =
          '${cerca.longitude - d},${cerca.latitude + d},${cerca.longitude + d},${cerca.latitude - d}';
    }
    final r = await http
        .get(
          Uri.https('nominatim.openstreetmap.org', '/search', p),
          headers: _cabeceras,
        )
        .timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) throw Exception('busqueda ${r.statusCode}');
    return (jsonDecode(utf8.decode(r.bodyBytes)) as List)
        .map((e) => Lugar.fromNominatim((e as Map).cast<String, dynamic>()))
        .toList();
  }
}

// ------------------------------------------------------------------- Rutas
enum Modo { caminar, bici, auto }

extension ModoX on Modo {
  String get nombre => switch (this) {
    Modo.caminar => 'A pie',
    Modo.bici => 'Bici',
    Modo.auto => 'Auto',
  };
  IconData get icono => switch (this) {
    Modo.caminar => Icons.directions_walk_rounded,
    Modo.bici => Icons.directions_bike_rounded,
    Modo.auto => Icons.directions_car_rounded,
  };
}

class Paso {
  Paso(this.texto, this.metros, this.punto, this.icono);
  final String texto; // "Gira a la derecha por Calle X"
  final double metros; // largo del tramo que sigue
  final LatLng punto; // dónde ocurre la maniobra
  final IconData icono;
}

class Ruta {
  Ruta(this.puntos, this.metros, this.segundos, this.pasos, this.modo);
  final List<LatLng> puntos;
  final double metros, segundos;
  final List<Paso> pasos;
  final Modo modo;
}

class Ruteador {
  static Future<Ruta> calcular(LatLng a, LatLng b, Modo modo) async {
    final perfil = switch (modo) {
      Modo.caminar => 'routed-foot',
      Modo.bici => 'routed-bike',
      Modo.auto => 'routed-car',
    };
    final url =
        'https://routing.openstreetmap.de/$perfil/route/v1/driving/'
        '${a.longitude},${a.latitude};${b.longitude},${b.latitude}'
        '?overview=full&geometries=geojson&steps=true';
    final r = await http
        .get(Uri.parse(url), headers: const {'User-Agent': 'SViaje/1.0'})
        .timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) throw Exception('ruta ${r.statusCode}');
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    final rutas = j['routes'] as List?;
    if (rutas == null || rutas.isEmpty) throw Exception('sin ruta');
    final ruta = rutas.first as Map<String, dynamic>;

    final coords = ((ruta['geometry'] as Map)['coordinates'] as List)
        .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
        .toList();
    final metros = (ruta['distance'] as num).toDouble();
    final segundos = switch (modo) {
      Modo.caminar => metros / 1.35, // ~4.9 km/h
      Modo.bici => metros / 4.2, // ~15 km/h
      Modo.auto => (ruta['duration'] as num).toDouble(),
    };

    final pasos = <Paso>[];
    for (final leg in (ruta['legs'] as List)) {
      for (final st in ((leg as Map)['steps'] as List)) {
        final m = (st['maneuver'] as Map).cast<String, dynamic>();
        final loc = m['location'] as List;
        final nombre = ((st['name'] ?? '') as String).trim();
        pasos.add(
          Paso(
            _texto(m['type'] as String, m['modifier'] as String?, nombre),
            (st['distance'] as num).toDouble(),
            LatLng((loc[1] as num).toDouble(), (loc[0] as num).toDouble()),
            _iconoPaso(m['type'] as String, m['modifier'] as String?),
          ),
        );
      }
    }
    return Ruta(coords, metros, segundos, pasos, modo);
  }

  static String _dir(String? mod) => switch (mod) {
    'left' => 'a la izquierda',
    'right' => 'a la derecha',
    'slight left' => 'ligeramente a la izquierda',
    'slight right' => 'ligeramente a la derecha',
    'sharp left' => 'cerrado a la izquierda',
    'sharp right' => 'cerrado a la derecha',
    'uturn' => 'en U',
    _ => 'recto',
  };

  static String _texto(String type, String? mod, String nombre) {
    final por = nombre.isEmpty ? '' : ' por $nombre';
    switch (type) {
      case 'depart':
        return 'Inicia tu ruta$por';
      case 'arrive':
        return 'Has llegado a tu destino';
      case 'roundabout':
      case 'rotary':
      case 'roundabout turn':
        return 'Entra a la rotonda y sigue$por';
      case 'merge':
        return 'Incorpórate$por';
      case 'fork':
        return 'Mantente ${mod != null && mod.contains('left') ? 'a la izquierda' : 'a la derecha'}$por';
      case 'new name':
      case 'continue':
        return mod == null || mod == 'straight'
            ? 'Continúa recto$por'
            : 'Continúa ${_dir(mod)}$por';
      default:
        return mod == 'straight' ? 'Sigue recto$por' : 'Gira ${_dir(mod)}$por';
    }
  }

  static IconData _iconoPaso(String type, String? mod) {
    if (type == 'arrive') return Icons.flag_rounded;
    if (type == 'roundabout' || type == 'rotary') return Icons.roundabout_left;
    return switch (mod) {
      'left' => Icons.turn_left,
      'right' => Icons.turn_right,
      'slight left' => Icons.turn_slight_left,
      'slight right' => Icons.turn_slight_right,
      'sharp left' => Icons.turn_sharp_left,
      'sharp right' => Icons.turn_sharp_right,
      'uturn' => Icons.u_turn_left,
      _ => Icons.straight,
    };
  }
}
