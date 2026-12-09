import 'dart:async';

import 'package:flutter/material.dart';

import '../tema/app_theme.dart';

enum TipoToast { exito, error, info }

/// Toast estilo Pinterest: una píldora oscura que baja desde arriba, no tapa
/// controles (ignora toques fuera de ella), muestra una barrita de tiempo y se
/// va sola. Se puede descartar deslizando hacia arriba. Solo hay uno a la vez.
///
///   Toast.mostrar(context, 'Cuenta creada', tipo: TipoToast.exito);
///   Toast.mostrar(context, 'Regístrate para comprar',
///       accion: 'Registrarme', onAccion: () => ...);
class Toast {
  static OverlayEntry? _entrada;
  static _ToastVistaState? _vista;

  static void mostrar(
    BuildContext context,
    String mensaje, {
    TipoToast tipo = TipoToast.info,
    Duration duracion = const Duration(milliseconds: 3200),
    String? accion,
    VoidCallback? onAccion,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _quitarYa();

    late final OverlayEntry entrada;
    // El widget se crea UNA vez: si se creara dentro del builder, cada
    // reconstrucción del overlay reiniciaría la animación.
    final vista = _ToastVista(
      mensaje: mensaje,
      tipo: tipo,
      duracion: duracion,
      accion: accion,
      onAccion: onAccion,
      onCerrado: () {
        if (_entrada == entrada) {
          entrada.remove();
          _entrada = null;
          _vista = null;
        }
      },
      onListo: (v) => _vista = v,
    );
    entrada = OverlayEntry(builder: (_) => vista);
    _entrada = entrada;
    overlay.insert(entrada);
  }

  /// Quita el toast actual sin animación (para reemplazarlo por uno nuevo).
  static void _quitarYa() {
    _vista?._cancelar();
    _entrada?.remove();
    _entrada = null;
    _vista = null;
  }

  static void ocultar() => _vista?._cerrar();
}

class _ToastVista extends StatefulWidget {
  const _ToastVista({
    super.key,
    required this.mensaje,
    required this.tipo,
    required this.duracion,
    required this.accion,
    required this.onAccion,
    required this.onCerrado,
    required this.onListo,
  });
  final String mensaje;
  final TipoToast tipo;
  final Duration duracion;
  final String? accion;
  final VoidCallback? onAccion;
  final VoidCallback onCerrado;
  final void Function(_ToastVistaState) onListo;

  @override
  State<_ToastVista> createState() => _ToastVistaState();
}

class _ToastVistaState extends State<_ToastVista>
    with TickerProviderStateMixin {
  late final AnimationController _entra = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 220),
  );
  late final AnimationController _tiempo = AnimationController(
    vsync: this,
    duration: widget.duracion,
  );
  late final CurvedAnimation curva = CurvedAnimation(
    parent: _entra,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeIn,
  );
  bool _cerrando = false;
  double _arrastre = 0;

  @override
  void initState() {
    super.initState();
    widget.onListo(this);
    _entra.forward();
    _tiempo.forward().whenComplete(_cerrar);
  }

  void _cancelar() {
    _cerrando = true;
    _entra.stop();
    _tiempo.stop();
  }

  Future<void> _cerrar() async {
    if (_cerrando || !mounted) return;
    _cerrando = true;
    _tiempo.stop();
    await _entra.reverse();
    widget.onCerrado();
  }

  @override
  void dispose() {
    curva.dispose();
    _entra.dispose();
    _tiempo.dispose();
    super.dispose();
  }

  (IconData, Color) get _icono => switch (widget.tipo) {
    TipoToast.exito => (Icons.check_rounded, const Color(0xFF2FB36B)),
    TipoToast.error => (Icons.close_rounded, const Color(0xFFE5483B)),
    TipoToast.info => (Icons.info_outline_rounded, C.blue),
  };

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top + 10;
    final (icono, color) = _icono;
    return Positioned(
      top: top,
      left: 16,
      right: 16,
      child: IgnorePointer(
        ignoring: _cerrando,
        child: AnimatedBuilder(
          animation: _entra,
          builder: (_, child) => Opacity(
            opacity: _entra.value.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, (1 - curva.value) * -70 + _arrastre),
              child: child,
            ),
          ),
          child: Center(
            child: GestureDetector(
              onVerticalDragUpdate: (d) => setState(
                () => _arrastre = (_arrastre + d.delta.dy).clamp(-90.0, 0.0),
              ),
              onVerticalDragEnd: (d) {
                if (_arrastre < -24 || (d.primaryVelocity ?? 0) < -300) {
                  _cerrar();
                } else {
                  setState(() => _arrastre = 0);
                }
              },
              child: Material(
                type: MaterialType.transparency,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    decoration: BoxDecoration(
                      color: C.dark,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 9, 16, 9),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  icono,
                                  size: 18,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  widget.mensaje,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: body(14.5, Colors.white),
                                ),
                              ),
                              if (widget.accion != null) ...[
                                const SizedBox(width: 14),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    _cerrar();
                                    widget.onAccion?.call();
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      widget.accion!,
                                      style: body(
                                        14.5,
                                        C.lime,
                                      ).copyWith(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        // Barrita de tiempo restante
                        AnimatedBuilder(
                          animation: _tiempo,
                          builder: (_, _) => Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: 1 - _tiempo.value,
                              child: Container(height: 2.5, color: color),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
