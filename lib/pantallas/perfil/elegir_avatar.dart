import 'package:flutter/material.dart';

import '../../tema/app_theme.dart';
import '../../tema/estado.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/sviaje_navbar.dart';
import '../../widgets/toast.dart';
import '../../servicios/sesion.dart';

/// "Elige tu personaje": cuadrícula con todos los avatares disponibles.
class ElegirAvatarScreen extends StatefulWidget {
  const ElegirAvatarScreen({super.key});
  @override
  State<ElegirAvatarScreen> createState() => _ElegirAvatarScreenState();
}

class _ElegirAvatarScreenState extends State<ElegirAvatarScreen> {
  late AvatarInfo _sel = avatarSel.value;
  bool _guardando = false;

  /// Invitado: se cambia en memoria. Registrado: también se guarda en su cuenta.
  Future<void> _confirmar() async {
    if (_guardando) return;
    setState(() => _guardando = true);
    final ok = await Sesion.cambiarAvatar(_sel);
    if (!mounted) return;
    setState(() => _guardando = false);
    if (!ok) {
      Toast.mostrar(
        context,
        'No pudimos guardar tu avatar. Intenta de nuevo.',
        tipo: TipoToast.error,
      );
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    final ancho = MediaQuery.of(context).size.width;
    const lado = 16.0, sep = 12.0;
    final w = (ancho - lado * 2 - sep * 2) / 3;

    return Scaffold(
      backgroundColor: C.mint,
      body: Stack(
        children: [
          Column(
            children: [
              SizedBox(height: pad.top + 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: C.dark,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.chevron_left,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Elige tu personaje',
                        textAlign: TextAlign.center,
                        style: title(19),
                      ),
                    ),
                    Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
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
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Cada avatar tiene misiones y mapas propios',
                style: body(14),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: lado),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: sep,
                    runSpacing: sep,
                    children: [
                      for (final a in kAvatares)
                        _Tarjeta(
                          ancho: w,
                          info: a,
                          // Los dos predeterminados comparten nombre: se
                          // distinguen por el archivo.
                          elegido: a.archivo == _sel.archivo,
                          onTap: () => setState(() => _sel = a),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              pillButton(
                _guardando ? 'Guardando…' : 'Elegir avatar',
                _confirmar,
                w: 250,
                h: 42,
              ),
              SizedBox(height: pad.bottom + 14 + 44 + 28),
            ],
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
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.ancho,
    required this.info,
    required this.elegido,
    required this.onTap,
  });
  final double ancho;
  final AvatarInfo info;
  final bool elegido;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: ancho,
      height: 106,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: elegido ? C.blue : Colors.transparent,
          width: 2,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 54,
            height: 54,
            child: ClipOval(child: img(info.archivo)),
          ),
          const SizedBox(height: 6),
          Text(
            info.nombre,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: body(12),
          ),
        ],
      ),
    ),
  );
}
