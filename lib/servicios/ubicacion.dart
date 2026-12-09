import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' show LatLng;

/// Punto de respaldo (San Salvador) si no hay GPS o no hay permiso.
const LatLng kSanSalvador = LatLng(13.6929, -89.2182);

/// Ubicación real del teléfono (GPS).
class Ubicacion {
  /// Pide el permiso si hace falta. false = sin permiso o GPS apagado.
  static Future<bool> permiso() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }
      return p == LocationPermission.always ||
          p == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  /// Posición actual, o null si no se pudo obtener.
  static Future<LatLng?> actual() async {
    try {
      if (!await permiso()) return null;
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }

  /// Flujo de posiciones (cada ~8 m de movimiento).
  static Stream<LatLng> seguir() => Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 8,
    ),
  ).map((p) => LatLng(p.latitude, p.longitude));
}
