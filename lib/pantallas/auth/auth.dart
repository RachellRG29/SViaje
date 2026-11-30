import 'package:flutter/material.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/logo_sviaje.dart';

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
    final teclado = MediaQuery.of(context).viewInsets.bottom;
    return Scaffold(
      backgroundColor: Colors.white,
      // El teclado no mueve el fondo; solo se da espacio extra al scroll.
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          final cardTop = h * top;
          return Stack(
            children: [
              // Foto de fondo (detrás de las esquinas redondeadas de la tarjeta)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: cardTop + (fotoExtra < 48 ? 48 : fotoExtra),
                child: img(bg),
              ),
              // Logo oficial (oscuro) + lema
              Positioned(
                left: 0,
                right: 0,
                top: h * logoTop,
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
              // Tarjeta blanca
              Positioned(
                left: 0,
                right: 0,
                top: cardTop,
                bottom: 0,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(48),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      30,
                      26,
                      30,
                      16 + teclado + MediaQuery.of(context).padding.bottom,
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
      ),
    );
  }
}

OutlineInputBorder _contorno([Color c = _borde, double w = 1.2]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: w),
    );

Widget _field(String hint, {Widget? suffix, bool obscure = false}) => Padding(
  padding: const EdgeInsets.only(bottom: 14),
  child: SizedBox(
    height: 42,
    child: TextField(
      obscureText: obscure,
      style: body(17),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: body(17, C.dark),
        suffixIcon: suffix,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        enabledBorder: _contorno(),
        focusedBorder: _contorno(C.blue, 1.5),
      ),
    ),
  ),
);

Widget _dropdown(String hint, List<String> items) => SizedBox(
  height: 42,
  child: DropdownButtonFormField<String>(
    isExpanded: true,
    icon: const Icon(Icons.keyboard_arrow_down, color: C.dark),
    hint: Text(hint, style: body(17, C.dark)),
    items: [
      for (final i in items)
        DropdownMenuItem(
          value: i,
          child: Text(i, style: body(15)),
        ),
    ],
    onChanged: (_) {},
    decoration: InputDecoration(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      enabledBorder: _contorno(),
      focusedBorder: _contorno(C.blue, 1.5),
    ),
  ),
);

Widget _google(String text) => Center(
  child: SizedBox(
    width: 270,
    height: 42,
    child: ElevatedButton.icon(
      onPressed: () {},
      icon: const Text(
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

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  bool _hide = true, _accept = false;
  DateTime? _birth;

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _birth = d);
  }

  void _create() {
    if (!_accept) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Acepta los términos para continuar',
            style: body(14, Colors.white),
          ),
        ),
      );
      return;
    }
    Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
  }

  @override
  Widget build(BuildContext context) => _AuthShell(
    A.register,
    'Crea tu cuenta',
    'Construye tu mapa del país',
    [
      _field('Nombre'),
      _field('Correo electrónico'),
      _field(
        'Contraseña',
        obscure: _hide,
        suffix: _eye(_hide, () => setState(() => _hide = !_hide)),
      ),
      Row(
        children: [
          Expanded(child: _dropdown('Sexo', ['Femenino', 'Masculino', 'Otro'])),
          const SizedBox(width: 10),
          Expanded(
            child: _dropdown('Departamento', [
              'San Salvador',
              'Santa Ana',
              'La Libertad',
              'Sonsonate',
              'Ahuachapán',
              'La Paz',
              'San Miguel',
              'Usulután',
              'Cuscatlán',
              'Chalatenango',
              'Cabañas',
              'San Vicente',
              'La Unión',
              'Morazán',
            ]),
          ),
        ],
      ),
      const SizedBox(height: 14),
      InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _pickDate,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: _borde, width: 1.2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _birth == null
                      ? 'Fecha de nacimiento'
                      : '${_birth!.day}/${_birth!.month}/${_birth!.year}',
                  style: body(17),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down, color: C.dark),
            ],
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
                onChanged: (v) => setState(() => _accept = v ?? false),
                activeColor: C.blue,
                side: const BorderSide(color: C.blue, width: 1.6),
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
      Center(child: pillButton('Crear cuenta', _create, w: 270, h: 42)),
      const SizedBox(height: 10),
      _google('Regístrate con Google'),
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

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _hide = true;
  @override
  Widget build(BuildContext context) => _AuthShell(
    A.login,
    'Bienvenido, explorador',
    'Explora El Salvador, descubre su alma, construye su mapa.',
    [
      _field('Correo electrónico'),
      _field(
        'Contraseña',
        obscure: _hide,
        suffix: _eye(_hide, () => setState(() => _hide = !_hide)),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: Text('¿Olvidaste tu contraseña?', style: body(13, C.blue)),
      ),
      const SizedBox(height: 14),
      Center(
        child: pillButton(
          'Iniciar sesión',
          () =>
              Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false),
          w: 270,
          h: 42,
        ),
      ),
      const SizedBox(height: 10),
      _google('Inicia con Google'),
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
