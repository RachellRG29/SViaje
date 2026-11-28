import 'package:flutter/material.dart';

import '../../tema/app_theme.dart';
import '../../tema/app_assets.dart';
import '../../widgets/app_widgets.dart';

class AvisoScreen extends StatelessWidget {
  const AvisoScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        img(A.aviso),
        Align(
          alignment: const Alignment(0, -0.6),
          child: ClipOval(
            child: SizedBox(width: 250, height: 250, child: img(A.avatar)),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(36),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                logo(34, C.blue),
                const SizedBox(height: 8),
                Text('Sé parte de SViaje', style: title(20)),
                const SizedBox(height: 12),
                Text(
                  'Regístrate para guardar tu progreso, superar retos, desbloquear insignias y subir de nivel mientras descubres los tesoros ocultos de El Salvador.',
                  textAlign: TextAlign.center,
                  style: body(17),
                ),
                const SizedBox(height: 20),
                pillButton(
                  'Registrarme',
                  () => Navigator.pushNamed(context, '/register'),
                  w: 170,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _AuthShell extends StatelessWidget {
  final String bg, heading, tagline;
  final List<Widget> children;
  final double top;
  const _AuthShell(
    this.bg,
    this.heading,
    this.tagline,
    this.children,
    this.top,
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        SizedBox(height: 360, width: double.infinity, child: img(bg)),
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  logo(60),
                  Text(tagline, textAlign: TextAlign.center, style: title(17)),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          top: top,
          child: Container(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(48)),
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(heading, style: title(22, C.blue)),
                  const SizedBox(height: 16),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _field(String hint, {Widget? suffix, bool obscure = false}) => Padding(
  padding: const EdgeInsets.only(bottom: 14),
  child: TextField(
    obscureText: obscure,
    style: body(16),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: body(16),
      suffixIcon: suffix,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: C.lime),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: C.blue),
      ),
    ),
  ),
);

Widget _dropdown(String hint, List<String> items) =>
    DropdownButtonFormField<String>(
      isExpanded: true,
      hint: Text(hint, style: body(16)),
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: C.lime),
        ),
      ),
    );

Widget _google(String text) => SizedBox(
  width: double.infinity,
  height: 46,
  child: ElevatedButton.icon(
    onPressed: () {},
    icon: const Text(
      'G',
      style: TextStyle(
        color: Colors.red,
        fontWeight: FontWeight.bold,
        fontSize: 20,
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
);

Widget _link(String q, String a, VoidCallback onTap) => Center(
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(q, style: body(15)),
      TextButton(
        onPressed: onTap,
        child: Text(a, style: body(15, C.blue)),
      ),
    ],
  ),
);

Widget _eye(bool hidden, VoidCallback onTap) => IconButton(
  icon: Icon(
    hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(color: C.lime),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _birth == null
                      ? 'Fecha de nacimiento'
                      : '${_birth!.day}/${_birth!.month}/${_birth!.year}',
                  style: body(16),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down),
            ],
          ),
        ),
      ),
      Row(
        children: [
          Checkbox(
            value: _accept,
            onChanged: (v) => setState(() => _accept = v ?? false),
          ),
          Flexible(
            child: Text(
              'Acepto los Términos y condiciones y la Política de privacidad',
              style: body(12, C.blue),
            ),
          ),
        ],
      ),
      Center(child: pillButton('Crear cuenta', _create, w: 280)),
      const SizedBox(height: 10),
      _google('Regístrate con Google'),
      _link(
        '¿Ya tienes cuenta?',
        'Inicia sesión.',
        () => Navigator.pushReplacementNamed(context, '/login'),
      ),
    ],
    290,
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
        child: Text('¿Olvidaste tu contraseña?', style: body(14, C.blue)),
      ),
      const SizedBox(height: 16),
      Center(
        child: pillButton(
          'Iniciar sesión',
          () =>
              Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false),
          w: 280,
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
    400,
  );
}
