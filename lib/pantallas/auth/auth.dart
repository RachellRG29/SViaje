import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/logo_sviaje.dart';
import '../../widgets/toast.dart';
import '../../servicios/api.dart';
import '../../servicios/sesion.dart';
import '../../utils/validadores.dart';

/// "Sé parte de SViaje": aviso para que el invitado se registre.
class AvisoScreen extends StatelessWidget {
  const AvisoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          final avatar = w * 0.61;
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              img(A.aviso),

              // Avatar grande arriba
              Positioned(
                top: h * 0.145,
                left: (w - avatar) / 2,
                width: avatar,
                height: avatar,
                child: ClipOval(child: img(A.avatar)),
              ),

              // Círculos con el pin (arriba a la izquierda)
              Positioned(
                left: w * 0.1,
                top: h * 0.125,
                child: const _PinCirculos(),
              ),

              // Rayas oscuras en el borde derecho (detalle de Figma)
              Positioned(
                right: 0,
                top: h * 0.665,
                width: 5,
                height: h * 0.055,
                child: const _Raya(),
              ),
              Positioned(
                right: 0,
                top: h * 0.74,
                width: 5,
                height: h * 0.125,
                child: const _Raya(),
              ),

              // Tarjeta blanca
              Positioned(
                left: 16,
                right: 16,
                bottom: h * 0.11,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(22, 56, 22, 26),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Sé parte de SViaje', style: title(19)),
                          const SizedBox(height: 14),
                          Text(
                            'Regístrate para guardar tu progreso, superar retos, desbloquear insignias y subir de nivel mientras descubres los tesoros ocultos de El Salvador.',
                            textAlign: TextAlign.center,
                            style: body(16),
                          ),
                          const SizedBox(height: 26),
                          pillButton(
                            'Registrarme',
                            () => Navigator.pushNamed(context, '/register'),
                            w: 150,
                            h: 34,
                          ),
                        ],
                      ),
                    ),
                    // Logo oficial a caballo sobre el borde superior izquierdo
                    const Positioned(
                      left: 6,
                      top: -40,
                      child: LogoSviaje(height: 52, outlineWidth: 7),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Raya extends StatelessWidget {
  const _Raya();
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: C.dark,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}

/// Dos círculos con trazo negro (uno relleno lima con brillo) y el pin de mapa.
class _PinCirculos extends StatelessWidget {
  const _PinCirculos();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 84,
    height: 84,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 16,
          top: 14,
          width: 62,
          height: 62,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: C.lime,
              shape: BoxShape.circle,
              border: Border.all(color: C.dark, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: C.lime.withValues(alpha: 0.7),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
        ),
        const Positioned(
          left: 16,
          top: 14,
          width: 62,
          height: 62,
          child: Center(
            child: Icon(Icons.location_on_outlined, size: 28, color: C.dark),
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          width: 76,
          height: 76,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: C.dark, width: 1.5),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Color del borde de los campos (verde muy suave de Figma).
const Color _borde = Color(0xFFE3EBB5);

/// Estructura común de Registro y Login: foto arriba con el logo oficial y el
/// lema, y una tarjeta blanca con esquinas superiores redondeadas abajo.
/// [top] es la fracción de la pantalla donde empieza la tarjeta.
class _AuthShell extends StatelessWidget {
  final String bg, heading, tagline;
  final List<Widget> children;
  final double top;

  /// Cuántos px extra baja la foto por debajo del inicio de la tarjeta.
  /// Mínimo efectivo 48 (el radio de las esquinas): así detrás de las esquinas
  /// redondeadas siempre hay foto y no se ve un hueco blanco.
  final double fotoExtra;

  /// Altura del logo como fracción de la pantalla (0.11 = 11 %).
  final double logoTop;
  const _AuthShell(
    this.bg,
    this.heading,
    this.tagline,
    this.children,
    this.top, {
    this.fotoExtra = 60,
    this.logoTop = 0.11,
  });

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final teclado = mq.viewInsets.bottom;
    final abierto = teclado > 0;
    return Scaffold(
      backgroundColor: Colors.white,
      // El teclado no mueve el fondo: la tarjeta se acorta y sube sola.
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          // Con teclado la tarjeta sube casi hasta arriba para que los campos
          // se vean; sin teclado vuelve a su lugar de Figma.
          return TweenAnimationBuilder<double>(
            tween: Tween(end: abierto ? 1.0 : 0.0),
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOut,
            builder: (context, v, _) {
              var cardTop = h * top + ((mq.padding.top + 18) - h * top) * v;
              // Nunca deja menos de 60 px de tarjeta sobre el teclado.
              final maxTop = h - teclado - 60;
              if (cardTop > maxTop) cardTop = maxTop < 0 ? 0 : maxTop;
              return Stack(
                children: [
                  // Foto de fondo (detrás de las esquinas redondeadas)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: cardTop + (fotoExtra < 48 ? 48 : fotoExtra),
                    child: img(bg),
                  ),
                  // Logo oficial (oscuro) + lema: se desvanece al escribir
                  Positioned(
                    left: 0,
                    right: 0,
                    top: h * logoTop,
                    child: Opacity(
                      opacity: 1 - v,
                      child: Column(
                        children: [
                          LogoSviaje(height: w * 0.22, color: C.dark),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Text(
                              tagline,
                              textAlign: TextAlign.center,
                              style: title(16, C.dark),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Tarjeta blanca: termina justo encima del teclado, así el
                  // campo enfocado siempre queda visible (el scroll lo sigue).
                  Positioned(
                    left: 0,
                    right: 0,
                    top: cardTop,
                    bottom: teclado,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(48),
                        ),
                      ),
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          30,
                          26,
                          30,
                          16 + (abierto ? 12 : mq.padding.bottom),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(heading, style: title(22, C.blue)),
                            const SizedBox(height: 18),
                            ...children,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

OutlineInputBorder _contorno([Color c = _borde, double w = 1.2]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: w),
    );

const Color _rojo = Color(0xFFE5483B);

/// Estilos de la etiqueta flotante: empieza dentro del campo y, al escribir o
/// elegir, sube al borde y se hace más pequeña (así siempre se sabe qué campo
/// se está llenando).
TextStyle _estiloEtiqueta() => body(17, C.dark);
TextStyle _estiloEtiquetaArriba(bool error) => body(15, error ? _rojo : C.blue);

Widget _field(
  String hint, {
  required TextEditingController c,
  Widget? suffix,
  bool obscure = false,
  bool error = false,
  TextInputType? tipo,
  List<String>? autofill,
  TextInputAction accion = TextInputAction.next,
  ValueChanged<String>? onChanged,
  ValueChanged<String>? onSubmit,
  int? max,
  List<TextInputFormatter>? formatos,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 14),
  child: SizedBox(
    height: 42,
    child: TextField(
      controller: c,
      obscureText: obscure,
      keyboardType: tipo,
      textInputAction: accion,
      autofillHints: autofill,
      autocorrect: false,
      enableSuggestions: !obscure,
      maxLength: max,
      inputFormatters: formatos,
      onChanged: onChanged,
      onSubmitted: onSubmit,
      style: body(17),
      decoration: InputDecoration(
        counterText: '',
        labelText: hint,
        labelStyle: _estiloEtiqueta(),
        floatingLabelStyle: _estiloEtiquetaArriba(error),
        suffixIcon: suffix,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        enabledBorder: _contorno(error ? _rojo : _borde, error ? 1.6 : 1.2),
        focusedBorder: _contorno(error ? _rojo : C.blue, 1.5),
      ),
    ),
  ),
);

Widget _dropdown(
  String hint,
  List<String> items, {
  required String? value,
  required ValueChanged<String?> onChanged,
  bool error = false,
}) => SizedBox(
  height: 42,
  child: DropdownButtonFormField<String>(
    // ignore: deprecated_member_use
    value: value,
    isExpanded: true,
    icon: const Icon(Icons.keyboard_arrow_down, color: C.dark),
    items: [
      for (final i in items)
        DropdownMenuItem(
          value: i,
          child: Text(i, style: body(15)),
        ),
    ],
    onChanged: onChanged,
    decoration: InputDecoration(
      labelText: hint,
      labelStyle: _estiloEtiqueta(),
      floatingLabelStyle: _estiloEtiquetaArriba(error),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      enabledBorder: _contorno(error ? _rojo : _borde, error ? 1.6 : 1.2),
      focusedBorder: _contorno(error ? _rojo : C.blue, 1.5),
    ),
  ),
);

Widget _google(String text, VoidCallback onTap, {bool cargando = false}) =>
    Center(
      child: SizedBox(
        width: 270,
        height: 42,
        child: ElevatedButton.icon(
          onPressed: cargando ? null : onTap,
          icon: cargando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: C.blue,
                  ),
                )
              : const Text(
                  'G',
                  style: TextStyle(
                    color: Color(0xFF4285F4),
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
          label: Text(text, style: body(16)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFEFEFEF),
            disabledBackgroundColor: const Color(0xFFEFEFEF),
            foregroundColor: C.dark,
            elevation: 0,
            shape: const StadiumBorder(),
          ),
        ),
      ),
    );

Widget _link(String q, String a, VoidCallback onTap) => Center(
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(q, style: body(14)),
      TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          minimumSize: const Size(0, 36),
        ),
        child: Text(a, style: body(14, C.blue)),
      ),
    ],
  ),
);

Widget _eye(bool hidden, VoidCallback onTap) => IconButton(
  icon: Icon(
    hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
    color: C.dark,
    size: 22,
  ),
  onPressed: onTap,
);

/// Entra a la app como usuario ya identificado y avisa con un toast.
void _entrar(BuildContext context, String mensaje) {
  Toast.mostrar(context, mensaje, tipo: TipoToast.exito);
  Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
}

/// Muestra el error de la API: toast + campos marcados en rojo.
void _errorApi(BuildContext context, ApiError e) {
  Toast.mostrar(
    context,
    e.mensaje,
    tipo: e.status == 0 ? TipoToast.info : TipoToast.error,
  );
}

// =============================================================== REGISTRO
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nombre = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true,
      _accept = false,
      _cargando = false,
      _cargandoGoogle = false;
  DateTime? _birth;
  String? _sexo, _depto;
  final Set<String> _err = {};

  @override
  void dispose() {
    _nombre.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _quitar(String campo) {
    if (_err.contains(campo)) setState(() => _err.remove(campo));
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final hoy = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(hoy.year - 20),
      firstDate: DateTime(1920),
      lastDate: hoy,
    );
    if (d != null) {
      setState(() {
        _birth = d;
        _err.remove('fechaNacimiento');
      });
    }
  }

  /// Valida todo en la app antes de molestar al servidor. Marca los campos
  /// con error y muestra el primer mensaje en un toast.
  bool _validar() {
    final msgs = <String, String>{};
    void v(String campo, String? m) {
      if (m != null) msgs[campo] = m;
    }

    v('nombre', validarNombre(_nombre.text));
    v('email', validarEmail(_email.text));
    v(
      'password',
      validarPassword(_pass.text, email: _email.text, nombre: _nombre.text),
    );
    if (_sexo == null) msgs['sexo'] = 'Elige tu sexo';
    if (_depto == null) msgs['departamento'] = 'Elige tu departamento';
    v('fechaNacimiento', validarFecha(_birth));
    if (!_accept) msgs['aceptaTerminos'] = 'Acepta los términos para continuar';

    setState(() {
      _err
        ..clear()
        ..addAll(msgs.keys);
    });
    if (msgs.isNotEmpty) {
      Toast.mostrar(context, msgs.values.first, tipo: TipoToast.error);
      return false;
    }
    return true;
  }

  Future<void> _crear() async {
    if (_cargando) return;
    FocusScope.of(context).unfocus();
    if (!_validar()) return;
    setState(() => _cargando = true);
    try {
      final u = await Sesion.registrar(
        nombre: _nombre.text.trim().replaceAll(RegExp(r'\s+'), ' '),
        email: _email.text.trim().toLowerCase(),
        password: _pass.text,
        sexo: _sexo!,
        departamento: _depto!,
        fechaNacimiento: fechaIso(_birth!),
        aceptaTerminos: _accept,
      );
      if (!mounted) return;
      _entrar(context, '¡Bienvenido, ${u.nombreCorto}!');
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _err
          ..clear()
          ..addAll(e.campos.keys);
      });
      _errorApi(context, e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _conGoogle() async {
    if (_cargandoGoogle) return;
    setState(() => _cargandoGoogle = true);
    try {
      final u = await Sesion.google();
      if (!mounted || u == null) return;
      _entrar(context, '¡Bienvenido, ${u.nombreCorto}!');
    } on ApiError catch (e) {
      if (mounted) _errorApi(context, e);
    } finally {
      if (mounted) setState(() => _cargandoGoogle = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthShell(
    A.register,
    'Crea tu cuenta',
    'Construye tu mapa del país',
    [
      _field(
        'Nombre y apellido',
        c: _nombre,
        error: _err.contains('nombre'),
        tipo: TextInputType.name,
        autofill: const [AutofillHints.name],
        max: 60,
        onChanged: (_) => _quitar('nombre'),
      ),
      _field(
        'Correo electrónico',
        c: _email,
        error: _err.contains('email'),
        tipo: TextInputType.emailAddress,
        autofill: const [AutofillHints.email],
        max: 120,
        formatos: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
        onChanged: (_) => _quitar('email'),
      ),
      _field(
        'Contraseña',
        c: _pass,
        obscure: _hide,
        error: _err.contains('password'),
        autofill: const [AutofillHints.newPassword],
        max: 64,
        accion: TextInputAction.done,
        onChanged: (_) => _quitar('password'),
        suffix: _eye(_hide, () => setState(() => _hide = !_hide)),
      ),
      Row(
        children: [
          Expanded(
            child: _dropdown(
              'Sexo',
              kSexos,
              value: _sexo,
              error: _err.contains('sexo'),
              onChanged: (v) => setState(() {
                _sexo = v;
                _err.remove('sexo');
              }),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _dropdown(
              'Departamento',
              kDepartamentos,
              value: _depto,
              error: _err.contains('departamento'),
              onChanged: (v) => setState(() {
                _depto = v;
                _err.remove('departamento');
              }),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _pickDate,
        child: InputDecorator(
          isEmpty: _birth == null,
          decoration: InputDecoration(
            labelText: 'Fecha de nacimiento',
            labelStyle: _estiloEtiqueta(),
            floatingLabelStyle: _estiloEtiquetaArriba(
              _err.contains('fechaNacimiento'),
            ),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            suffixIcon: const Icon(Icons.keyboard_arrow_down, color: C.dark),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 40,
              minHeight: 24,
            ),
            enabledBorder: _contorno(
              _err.contains('fechaNacimiento') ? _rojo : _borde,
              _err.contains('fechaNacimiento') ? 1.6 : 1.2,
            ),
            border: _contorno(),
          ),
          child: Text(
            _birth == null
                ? ''
                : '${_birth!.day}/${_birth!.month}/${_birth!.year}',
            style: body(17),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: Checkbox(
                value: _accept,
                onChanged: (v) => setState(() {
                  _accept = v ?? false;
                  _err.remove('aceptaTerminos');
                }),
                activeColor: C.blue,
                side: BorderSide(
                  color: _err.contains('aceptaTerminos') ? _rojo : C.blue,
                  width: 1.6,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text.rich(
                TextSpan(
                  style: body(11),
                  children: [
                    const TextSpan(text: 'Acepto los '),
                    TextSpan(
                      text: 'Términos y condiciones',
                      style: body(11, C.blue),
                    ),
                    const TextSpan(text: ' y la '),
                    TextSpan(
                      text: 'Política de privacidad',
                      style: body(11, C.blue),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      Center(
        child: pillButton(
          _cargando ? 'Creando cuenta…' : 'Crear cuenta',
          _crear,
          w: 270,
          h: 42,
        ),
      ),
      const SizedBox(height: 10),
      _google('Regístrate con Google', _conGoogle, cargando: _cargandoGoogle),
      _link(
        '¿Ya tienes cuenta?',
        'Inicia sesión.',
        () => Navigator.pushReplacementNamed(context, '/login'),
      ),
    ],
    0.33, // dónde empieza la tarjeta en Registro (fracción de la pantalla)
    fotoExtra: 380, // cuánto baja la foto en Registro
    logoTop: 0.11, // altura del logo en Registro
  );
}

// ================================================================== LOGIN
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true, _cargando = false, _cargandoGoogle = false;
  final Set<String> _err = {};

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _entrarCuenta() async {
    if (_cargando) return;
    FocusScope.of(context).unfocus();
    final eEmail = validarEmail(_email.text);
    final ePass = _pass.text.isEmpty ? 'Escribe tu contraseña' : null;
    setState(() {
      _err
        ..clear()
        ..addAll([if (eEmail != null) 'email', if (ePass != null) 'password']);
    });
    if (eEmail != null || ePass != null) {
      Toast.mostrar(context, (eEmail ?? ePass)!, tipo: TipoToast.error);
      return;
    }
    setState(() => _cargando = true);
    try {
      final u = await Sesion.login(
        _email.text.trim().toLowerCase(),
        _pass.text,
      );
      if (!mounted) return;
      _entrar(context, '¡Qué bueno verte, ${u.nombreCorto}!');
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'credenciales') {
        setState(() => _err.addAll(['email', 'password']));
      }
      _errorApi(context, e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _conGoogle() async {
    if (_cargandoGoogle) return;
    setState(() => _cargandoGoogle = true);
    try {
      final u = await Sesion.google();
      if (!mounted || u == null) return;
      _entrar(context, '¡Qué bueno verte, ${u.nombreCorto}!');
    } on ApiError catch (e) {
      if (mounted) _errorApi(context, e);
    } finally {
      if (mounted) setState(() => _cargandoGoogle = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthShell(
    A.login,
    'Bienvenido, explorador',
    'Explora El Salvador, descubre su alma, construye su mapa.',
    [
      _field(
        'Correo electrónico',
        c: _email,
        error: _err.contains('email'),
        tipo: TextInputType.emailAddress,
        autofill: const [AutofillHints.email],
        max: 120,
        formatos: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
        onChanged: (_) {
          if (_err.isNotEmpty) setState(_err.clear);
        },
      ),
      _field(
        'Contraseña',
        c: _pass,
        obscure: _hide,
        error: _err.contains('password'),
        autofill: const [AutofillHints.password],
        max: 64,
        accion: TextInputAction.done,
        onSubmit: (_) => _entrarCuenta(),
        onChanged: (_) {
          if (_err.isNotEmpty) setState(_err.clear);
        },
        suffix: _eye(_hide, () => setState(() => _hide = !_hide)),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: GestureDetector(
          onTap: () => Toast.mostrar(
            context,
            'La recuperación de contraseña llegará pronto',
          ),
          child: Text('¿Olvidaste tu contraseña?', style: body(13, C.blue)),
        ),
      ),
      const SizedBox(height: 14),
      Center(
        child: pillButton(
          _cargando ? 'Entrando…' : 'Iniciar sesión',
          _entrarCuenta,
          w: 270,
          h: 42,
        ),
      ),
      const SizedBox(height: 10),
      _google('Inicia con Google', _conGoogle, cargando: _cargandoGoogle),
      _link(
        '¿No tienes cuenta?',
        'Regístrate',
        () => Navigator.pushReplacementNamed(context, '/register'),
      ),
    ],
    0.55, // dónde empieza la tarjeta en Login
    fotoExtra: 0, // cuánto baja la foto en Login
    logoTop: 0.11, // altura del logo en Login
  );
}
