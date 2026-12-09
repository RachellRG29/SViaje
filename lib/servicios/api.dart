import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Dirección del servidor.
///  · Emulador Android -> 10.0.2.2 apunta a tu PC (valor por defecto).
///  · Celular real     -> flutter run --dart-define=API_URL=http://TU_IP:3000
///  · Producción       -> https://api.tudominio.com
const String kApiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://10.0.2.2:3000',
);

class ApiError implements Exception {
  ApiError(this.status, this.code, this.mensaje, [this.campos = const {}]);
  final int status; // 0 = sin conexión
  final String code;
  final String mensaje;
  final Map<String, String> campos; // campo -> mensaje (validación)
  @override
  String toString() => 'ApiError($status, $code): $mensaje';
}

/// Cliente HTTP mínimo: JSON, token Bearer, renovación automática del token
/// de acceso (una sola vez por petición) y errores ya en español.
class Api {
  static String? accessToken;
  static String? refreshToken;

  /// Sesion lo asigna para guardar los tokens nuevos tras renovar.
  static Future<void> Function(String access, String refresh)? alRenovar;

  static const _timeout = Duration(seconds: 12);
  static Future<bool>? _renovando;

  static Future<Map<String, dynamic>> post(
    String ruta,
    Map<String, dynamic> cuerpo, {
    bool auth = false,
  }) => _enviar('POST', ruta, cuerpo, auth);

  static Future<Map<String, dynamic>> patch(
    String ruta,
    Map<String, dynamic> cuerpo,
  ) => _enviar('PATCH', ruta, cuerpo, true);

  static Future<Map<String, dynamic>> get(String ruta) =>
      _enviar('GET', ruta, null, true);

  static Future<Map<String, dynamic>> _enviar(
    String metodo,
    String ruta,
    Map<String, dynamic>? cuerpo,
    bool auth, {
    bool reintento = false,
  }) async {
    http.Response r;
    try {
      final uri = Uri.parse('$kApiUrl$ruta');
      final headers = {
        'Content-Type': 'application/json',
        if (auth && accessToken != null) 'Authorization': 'Bearer $accessToken',
      };
      r = metodo == 'GET'
          ? await http.get(uri, headers: headers).timeout(_timeout)
          : metodo == 'PATCH'
          ? await http
                .patch(uri, headers: headers, body: jsonEncode(cuerpo ?? {}))
                .timeout(_timeout)
          : await http
                .post(uri, headers: headers, body: jsonEncode(cuerpo ?? {}))
                .timeout(_timeout);
    } on TimeoutException {
      throw ApiError(
        0,
        'sin_conexion',
        'El servidor tardó demasiado. Intenta de nuevo.',
      );
    } catch (_) {
      throw ApiError(
        0,
        'sin_conexion',
        'No hay conexión con el servidor. Revisa tu internet.',
      );
    }

    Map<String, dynamic> json = {};
    try {
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      if (d is Map<String, dynamic>) json = d;
    } catch (_) {}

    if (r.statusCode >= 200 && r.statusCode < 300) return json;

    final e = json['error'] is Map ? json['error'] as Map : const {};
    final code = (e['code'] ?? 'error') as String;

    // Token de acceso vencido: renovar y repetir una vez.
    if (auth && r.statusCode == 401 && code == 'no_autorizado' && !reintento) {
      if (await _renovar()) {
        return _enviar(metodo, ruta, cuerpo, auth, reintento: true);
      }
    }
    final campos = <String, String>{};
    if (e['campos'] is Map) {
      (e['campos'] as Map).forEach((k, v) => campos['$k'] = '$v');
    }
    throw ApiError(
      r.statusCode,
      code,
      (e['message'] ?? 'Algo salió mal. Intenta de nuevo.') as String,
      campos,
    );
  }

  static Future<bool> _renovar() {
    return _renovando ??= () async {
      try {
        final rt = refreshToken;
        if (rt == null) return false;
        final j = await post('/auth/refresh', {'refreshToken': rt});
        accessToken = j['accessToken'] as String;
        refreshToken = j['refreshToken'] as String;
        await alRenovar?.call(accessToken!, refreshToken!);
        return true;
      } catch (_) {
        return false;
      } finally {
        _renovando = null;
      }
    }();
  }
}
