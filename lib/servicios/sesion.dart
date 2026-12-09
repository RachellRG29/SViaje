import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../pantallas/tienda/tienda.dart' show esPlus;
import '../tema/estado.dart';
import '../widgets/toast.dart';
import 'api.dart';

/// Client ID de tipo "Web" de Google Cloud (el mismo que usa el servidor).
///   flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com
const String kGoogleWebClientId = String.fromEnvironment(
  'GOOGLE_WEB_CLIENT_ID',
);

class Usuario {
  Usuario({
    required this.id,
    required this.nombre,
    required this.nombreCorto,
    required this.email,
    required this.plan,
    required this.nivel,
    required this.xp,
    required this.xpSiguiente,
    required this.avatar,
    required this.monedas,
    required this.tipoCofre,
    required this.cofrePremiumBloqueado,
    this.tipoCofrePremium,
  });

  final String id, nombre, nombreCorto, email, plan, tipoCofre, avatar;
  final int nivel, xp, xpSiguiente, monedas;
  final bool cofrePremiumBloqueado;
  final String? tipoCofrePremium;

  bool get premium => plan == 'premium';

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
    id: j['id'] as String,
    nombre: j['nombre'] as String,
    nombreCorto: j['nombreCorto'] as String,
    email: j['email'] as String,
    plan: j['plan'] as String,
    nivel: j['nivel'] as int,
    xp: j['xp'] as int,
    xpSiguiente: j['xpSiguiente'] as int,
    avatar: j['avatar'] as String,
    monedas: j['monedas'] as int,
    tipoCofre: j['tipoCofre'] as String,
    cofrePremiumBloqueado: j['cofrePremiumBloqueado'] as bool,
    tipoCofrePremium: j['tipoCofrePremium'] as String?,
  );
}

/// Estado de sesión de toda la app.
///   · Invitado  (usuario == null): solo mapa y búsquedas.
///   · Registrado: SViajito, compras, cofres comun / pcomun / raro.
///   · Premium (Plus): además cofres especial / legendario / ethereal.
class Sesion {
  static final ValueNotifier<Usuario?> usuario = ValueNotifier<Usuario?>(null);

  static bool get esRegistrado => usuario.value != null;
  static bool get esInvitado => usuario.value == null;
  static bool get esPremium => usuario.value?.premium ?? false;

  /// "Nombre Apellido" (o "Invitado").
  static String get nombreCorto => usuario.value?.nombreCorto ?? 'Invitado';
  static String get primerNombre => nombreCorto.split(' ').first;

  /// Tipo de cofre que le toca (el servidor lo calcula por nivel y plan).
  static String get tipoCofre => usuario.value?.tipoCofre ?? 'invitado';

  static const _almacen = FlutterSecureStorage();
  static const _kRefresh = 'sviaje_refresh';
  static bool _googleListo = false;

  // ------------------------------------------------------------- arranque
  /// Llamar una vez al abrir la app (en el splash). Nunca lanza errores.
  static Future<void> restaurar() async {
    Api.alRenovar = (a, r) => _almacen.write(key: _kRefresh, value: r);
    try {
      final rt = await _almacen.read(key: _kRefresh);
      if (rt == null) return;
      Api.refreshToken = rt;
      final j = await Api.post('/auth/refresh', {'refreshToken': rt});
      await _aplicar(j);
    } on ApiError catch (e) {
      // Sin internet: se conserva el token para el próximo intento.
      if (e.status != 0) await _limpiar();
    } catch (_) {}
  }

  // ----------------------------------------------------------- acciones
  static Future<Usuario> registrar({
    required String nombre,
    required String email,
    required String password,
    required String sexo,
    required String departamento,
    required String fechaNacimiento,
    required bool aceptaTerminos,
  }) async {
    final j = await Api.post('/auth/register', {
      'nombre': nombre,
      'email': email,
      'password': password,
      'sexo': sexo,
      'departamento': departamento,
      'fechaNacimiento': fechaNacimiento,
      'aceptaTerminos': aceptaTerminos,
    });
    await _aplicar(j);
    return usuario.value!;
  }

  static Future<Usuario> login(String email, String password) async {
    final j = await Api.post('/auth/login', {
      'email': email,
      'password': password,
    });
    await _aplicar(j);
    return usuario.value!;
  }

  /// Inicio/registro con Google. Devuelve null si la persona cancela.
  static Future<Usuario?> google() async {
    if (kGoogleWebClientId.isEmpty) {
      throw ApiError(
        0,
        'google_sin_configurar',
        'Google aún no está configurado en esta versión de la app.',
      );
    }
    try {
      if (!_googleListo) {
        await GoogleSignIn.instance.initialize(
          serverClientId: kGoogleWebClientId,
        );
        _googleListo = true;
      }
      final cuenta = await GoogleSignIn.instance.authenticate();
      final idToken = cuenta.authentication.idToken;
      if (idToken == null) {
        throw ApiError(
          0,
          'google_invalido',
          'No pudimos obtener tu cuenta de Google.',
        );
      }
      final j = await Api.post('/auth/google', {'idToken': idToken});
      await _aplicar(j);
      return usuario.value;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw ApiError(
        0,
        'google_error',
        'No se pudo iniciar con Google. Intenta de nuevo.',
      );
    }
  }

  static Future<void> cerrarSesion() async {
    final rt = Api.refreshToken;
    if (rt != null) {
      try {
        await Api.post('/auth/logout', {'refreshToken': rt});
      } catch (_) {}
    }
    try {
      if (_googleListo) await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _limpiar();
  }

  /// Cambia el avatar. Invitado: solo en memoria. Registrado: también en el
  /// servidor. Devuelve false si no se pudo guardar (se deja el anterior).
  static Future<bool> cambiarAvatar(AvatarInfo nuevo) async {
    final anterior = avatarSel.value;
    avatarSel.value = nuevo;
    if (esInvitado) return true;
    try {
      await Api.patch('/me/avatar', {'avatar': nuevo.archivo});
      return true;
    } catch (_) {
      avatarSel.value = anterior;
      return false;
    }
  }

  // ------------------------------------------------------------ interno
  static Future<void> _aplicar(Map<String, dynamic> j) async {
    Api.accessToken = j['accessToken'] as String;
    Api.refreshToken = j['refreshToken'] as String;
    await _almacen.write(key: _kRefresh, value: Api.refreshToken);
    final u = Usuario.fromJson(j['usuario'] as Map<String, dynamic>);
    usuario.value = u;
    esPlus.value = u.premium;
    avatarSel.value = kAvatares.firstWhere(
      (a) => a.archivo == u.avatar,
      orElse: () => kAvatares.last,
    );
  }

  static Future<void> _limpiar() async {
    Api.accessToken = null;
    Api.refreshToken = null;
    usuario.value = null;
    esPlus.value = false;
    avatarSel.value = kAvatares.last; // vuelve al avatar de invitado
    Coleccion.reiniciar(); // los coleccionables desbloqueados son de la cuenta
    try {
      await _almacen.delete(key: _kRefresh);
    } catch (_) {}
  }

  // -------------------------------------------------------- restricciones
  /// Usar antes de una función que requiere cuenta. Si es invitado muestra un
  /// toast con "Registrarme" y devuelve false.
  ///   if (!Sesion.requiereCuenta(context, 'hablar con SViajito')) return;
  static bool requiereCuenta(BuildContext context, String accion) {
    if (esRegistrado) return true;
    final nav = Navigator.of(
      context,
    ); // se toma ya: la hoja puede cerrarse luego
    Toast.mostrar(
      context,
      'Regístrate para $accion',
      accion: 'Registrarme',
      onAccion: () => nav.pushNamed('/register'),
    );
    return false;
  }

  /// Para funciones solo Plus (cofres especiales, etc.).
  static bool requierePlus(BuildContext context, String accion) {
    if (!requiereCuenta(context, accion)) return false;
    if (esPremium) return true;
    Toast.mostrar(context, 'Hazte Plus para $accion');
    return false;
  }
}
