import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../servicios/mapa_servicios.dart';
import '../../servicios/sesion.dart';
import '../../tema/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/toast.dart';

/// Lugares guardados (en memoria; luego irán a la cuenta en el servidor).
final ValueNotifier<Set<String>> lugaresGuardados = ValueNotifier<Set<String>>(
  {},
);

// ============================================================================
//  FICHA DEL LUGAR · hoja deslizable. Cerrada muestra lo esencial (nombre,
//  ciudad, tipo, horario, distancia); al subirla aparece todo lo demás.
// ============================================================================
class FichaLugar extends StatelessWidget {
  const FichaLugar({
    super.key,
    required this.lugar,
    required this.distancia,
    required this.onCerrar,
    required this.onComoLlegar,
    this.secreto = false,
  });

  final Lugar lugar;
  final double? distancia; // metros desde el usuario
  final VoidCallback onCerrar;
  final VoidCallback onComoLlegar;
  final bool secreto; // viene de un mapa secreto

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // Alto visible al inicio: contenido + la zona de la navbar flotante.
    final peek = ((mq.padding.bottom + 250) / mq.size.height).clamp(0.2, 0.5);
    final est = estadoHorario(lugar.horario);

    return DraggableScrollableSheet(
      initialChildSize: peek,
      minChildSize: peek,
      maxChildSize: 0.9,
      snap: true,
      snapSizes: [peek, 0.9],
      builder: (context, ctrl) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 16,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: ListView(
          controller: ctrl,
          padding: EdgeInsets.fromLTRB(22, 10, 22, mq.padding.bottom + 110),
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (secreto)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.card_giftcard_rounded,
                      size: 16,
                      color: Color(0xFF8E5CC9),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Lugar de tu mapa secreto',
                      style: body(12, const Color(0xFF8E5CC9)),
                    ),
                  ],
                ),
              ),
            // ---------------- resumen (lo que se ve cerrada)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lugar.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: title(20),
                      ),
                      const SizedBox(height: 2),
                      if (lugar.ciudad != null)
                        Text(lugar.ciudad!, style: body(14)),
                      const SizedBox(height: 2),
                      Text(lugar.tipo, style: body(12)),
                      if (est != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              est.abierto ? 'Abierto' : 'Cerrado',
                              style: body(
                                12,
                                est.abierto ? C.blue : const Color(0xFFE5483B),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(child: Text(est.texto, style: body(12))),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: onCerrar,
                      child: const Icon(
                        Icons.close_rounded,
                        size: 22,
                        color: C.dark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (distancia != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: C.lime,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'a ${formatoDistancia(distancia!)}',
                          style: body(13, C.dark),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      lugar.rating != null
                          ? '★ ${lugar.rating!.toStringAsFixed(1)} (${lugar.resenas ?? 0})'
                          : 'Sin reseñas aún',
                      style: body(11),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            // ---------------- acciones
            Row(
              children: [
                Expanded(
                  child: Center(
                    child: pillButton(
                      'Cómo llegar',
                      onComoLlegar,
                      w: 200,
                      h: 42,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ValueListenableBuilder<Set<String>>(
                  valueListenable: lugaresGuardados,
                  builder: (_, g, _) {
                    final guardado = g.contains(lugar.id);
                    return _Accion(
                      icono: guardado
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      texto: guardado ? 'Guardado' : 'Guardar',
                      onTap: () {
                        if (!Sesion.requiereCuenta(
                          context,
                          'guardar lugares',
                        )) {
                          return;
                        }
                        lugaresGuardados.value = guardado
                            ? ({...g}..remove(lugar.id))
                            : {...g, lugar.id};
                      },
                    );
                  },
                ),
                _Accion(
                  icono: Icons.copy_rounded,
                  texto: 'Copiar dirección',
                  onTap: () async {
                    await Clipboard.setData(
                      ClipboardData(
                        text: '${lugar.nombre}, ${lugar.direccion}',
                      ),
                    );
                    if (context.mounted) {
                      Toast.mostrar(
                        context,
                        'Dirección copiada',
                        tipo: TipoToast.exito,
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 18),
            // ---------------- banner de fotos
            Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFCFE1A2), Color(0xFFE6F6EB)],
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(lugar.icono, size: 40, color: C.dark),
                  const SizedBox(height: 6),
                  Text(
                    'Las fotos de la comunidad llegarán pronto',
                    style: body(12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // ---------------- información
            _Dato(Icons.place_outlined, 'Dirección', lugar.direccion),
            if (lugar.horario != null)
              _Dato(Icons.schedule_rounded, 'Horario', lugar.horario!),
            if (lugar.telefono != null)
              _Dato(Icons.phone_outlined, 'Teléfono', lugar.telefono!),
            if (lugar.web != null)
              _Dato(Icons.language_rounded, 'Sitio web', lugar.web!),
            const SizedBox(height: 10),
            // ---------------- SViaje
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: C.mint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.bolt_rounded, color: C.blue, size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Visítalo y suma', style: title(14)),
                        const SizedBox(height: 4),
                        Text(
                          Sesion.esInvitado
                              ? 'Regístrate para que tus visitas cuenten: sumas XP, insignias y subes de nivel.'
                              : 'Al llegar sumas XP y avanzas hacia tu próxima insignia.',
                          style: body(13),
                        ),
                        if (Sesion.esInvitado) ...[
                          const SizedBox(height: 10),
                          Center(
                            child: pillButton(
                              'Registrarme',
                              () =>
                                  Navigator.of(context).pushNamed('/register'),
                              w: 170,
                              h: 36,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // ---------------- reseñas
            Text('Reseñas', style: title(15)),
            const SizedBox(height: 8),
            Text(
              'Todavía no hay reseñas de este lugar. Cuando lo visites podrás ser el primero en opinar.',
              style: body(13),
            ),
          ],
        ),
      ),
    );
  }
}

class _Accion extends StatelessWidget {
  const _Accion({
    required this.icono,
    required this.texto,
    required this.onTap,
  });
  final IconData icono;
  final String texto;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: C.mint,
            shape: BoxShape.circle,
            border: Border.all(color: C.lime),
          ),
          child: Icon(icono, color: C.blue, size: 22),
        ),
        const SizedBox(height: 4),
        Text(texto, style: body(12)),
      ],
    ),
  );
}

class _Dato extends StatelessWidget {
  const _Dato(this.icono, this.titulo, this.texto);
  final IconData icono;
  final String titulo, texto;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 22, color: C.blue),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: body(12, C.dark.withValues(alpha: 0.6))),
              Text(texto, style: body(14)),
            ],
          ),
        ),
      ],
    ),
  );
}

// ============================================================================
//  PANEL DE RUTA · tiempo, distancia, modo de viaje, pasos, iniciar y salir.
// ============================================================================
class PanelRuta extends StatefulWidget {
  const PanelRuta({
    super.key,
    required this.lugar,
    required this.ruta,
    required this.modo,
    required this.navegando,
    required this.calculando,
    required this.onModo,
    required this.onIniciar,
    required this.onSalir,
    this.mensajeSViajito,
    this.onSimularLlegada,
  });

  /// Si no es null, SViajito va con la persona y dice este mensaje.
  final String? mensajeSViajito;

  /// Solo en modo prueba: salta directo a la llegada.
  final VoidCallback? onSimularLlegada;

  final Lugar lugar;
  final Ruta? ruta;
  final Modo modo;
  final bool navegando, calculando;
  final ValueChanged<Modo> onModo;
  final VoidCallback onIniciar, onSalir;

  @override
  State<PanelRuta> createState() => _PanelRutaState();
}

class _PanelRutaState extends State<PanelRuta> {
  bool _pasos = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.ruta;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Hacia ${widget.lugar.nombre}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: title(15),
                ),
              ),
              GestureDetector(
                onTap: widget.onSalir,
                child: const Icon(Icons.close_rounded, color: C.dark),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (widget.mensajeSViajito != null) ...[
            _BurbujaSViajito(widget.mensajeSViajito!),
            const SizedBox(height: 10),
          ],
          if (!widget.navegando)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final m in Modo.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: GestureDetector(
                      onTap: () => widget.onModo(m),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: m == widget.modo ? C.blue : C.mint,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              m.icono,
                              size: 18,
                              color: m == widget.modo ? Colors.white : C.blue,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              m.nombre,
                              style: body(
                                13,
                                m == widget.modo ? Colors.white : C.blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          if (widget.calculando)
            const Padding(
              padding: EdgeInsets.all(10),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: C.blue,
                ),
              ),
            )
          else if (r == null)
            Text(
              'No pudimos calcular la ruta. Revisa tu internet.',
              style: body(13),
            )
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(formatoDuracion(r.segundos), style: title(22, C.blue)),
                const SizedBox(width: 10),
                Text('(${formatoDistancia(r.metros)})', style: body(15)),
              ],
            ),
            if (_pasos) ...[
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 190),
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  children: [
                    for (final p in r.pasos)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Icon(p.icono, size: 22, color: C.blue),
                            const SizedBox(width: 10),
                            Expanded(child: Text(p.texto, style: body(13))),
                            Text(formatoDistancia(p.metros), style: body(12)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            if (!widget.navegando)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => setState(() => _pasos = !_pasos),
                    child: Text(
                      _pasos ? 'Ocultar pasos' : 'Ver pasos',
                      style: body(14, C.blue),
                    ),
                  ),
                  pillButton('Iniciar', widget.onIniciar, w: 150, h: 40),
                ],
              )
            else
              Center(
                child: pillButton(
                  'Terminar ruta',
                  widget.onSalir,
                  w: 200,
                  h: 40,
                  filled: false,
                ),
              ),
            if (widget.onSimularLlegada != null)
              TextButton(
                onPressed: widget.onSimularLlegada,
                child: Text(
                  'Simular llegada (modo prueba)',
                  style: body(13, C.blue),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Globo de SViajito: su carita y lo que dice.
class _BurbujaSViajito extends StatelessWidget {
  const _BurbujaSViajito(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: C.mint,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: C.lime),
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(
            color: C.blue,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.smart_toy_rounded,
            size: 20,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(texto, style: body(13))),
      ],
    ),
  );
}

// ============================================================================
//  BANNER DE INDICACIÓN · arriba, mientras se navega.
// ============================================================================
class BannerIndicacion extends StatelessWidget {
  const BannerIndicacion({super.key, required this.paso, required this.metros});
  final Paso paso;
  final double metros;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: C.dark,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(color: C.lime.withValues(alpha: 0.5), blurRadius: 14),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: C.lime,
            shape: BoxShape.circle,
          ),
          child: Icon(paso.icono, color: C.dark, size: 28),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(formatoDistancia(metros), style: title(18, C.lime)),
              Text(
                paso.texto,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: body(14, Colors.white),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
