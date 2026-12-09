import 'dart:async';

import 'package:flutter/material.dart';

import '../../tema/app_theme.dart';
import '../../tema/estado.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/toast.dart';
import '../../servicios/sesion.dart';
import '../tienda/tienda.dart' show mostrarPlus, esPlus;

// ============================================================================
//  PROTOTIPO · Ideas de la pantalla principal
//   · SViajito (chatbot guía)                  · Evento anual de SViajito (24 h)
//   · Misión del avatar                        · Descuentos de locales afiliados
//   · Intercambio de coleccionables (pasivo)
//  Todo es de ejemplo (sin backend, GPS ni notificaciones reales).
// ============================================================================

/// Fin del evento de SViajito: 24 h desde que se abre la app (de prueba).
final DateTime _finEvento = DateTime.now().add(
  const Duration(hours: 23, minutes: 59, seconds: 59),
);

// ------------------------------------------------------------ hoja genérica
void _hoja(
  BuildContext context,
  Widget Function(BuildContext) builder, {
  double alto = 0.72,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final pad = MediaQuery.of(ctx).padding;
      final teclado = MediaQuery.of(ctx).viewInsets.bottom;
      return Container(
        height: MediaQuery.of(ctx).size.height * alto + teclado,
        padding: EdgeInsets.fromLTRB(18, 10, 18, pad.bottom + 14 + teclado),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(child: builder(ctx)),
          ],
        ),
      );
    },
  );
}

void _aviso(BuildContext context, String t) =>
    Toast.mostrar(context, t, tipo: TipoToast.exito);

// =========================================================== botones rápidos
/// Columna de botones redondos sobre el mapa (lado derecho).
class BotonesRapidosHome extends StatelessWidget {
  const BotonesRapidosHome({super.key, this.onUbicacion});

  /// Si se da, agrega el botón "mi ubicación" (centra el mapa en ti).
  final VoidCallback? onUbicacion;

  Widget _b(
    BuildContext c,
    IconData i,
    String tip,
    VoidCallback onTap, {
    bool destacado = false,
  }) {
    return Tooltip(
      message: tip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: destacado ? C.blue : Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(i, size: 22, color: destacado ? Colors.white : C.dark),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _b(context, Icons.smart_toy_rounded, 'SViajito', () {
        if (Sesion.requiereCuenta(context, 'hablar con SViajito')) {
          mostrarSViajito(context);
        }
      }, destacado: true),
      _b(context, Icons.flag_rounded, 'Misión de tu avatar', () {
        if (Sesion.requiereCuenta(context, 'tener la misión de tu avatar')) {
          mostrarMisionAvatar(context);
        }
      }),
      _b(context, Icons.local_activity_rounded, 'Descuentos', () {
        if (Sesion.requiereCuenta(context, 'ganar descuentos')) {
          mostrarDescuentos(context);
        }
      }),
      _b(context, Icons.swap_horiz_rounded, 'Intercambio', () {
        if (Sesion.requiereCuenta(context, 'intercambiar coleccionables')) {
          mostrarIntercambio(context);
        }
      }),
      if (onUbicacion != null)
        _b(context, Icons.my_location_rounded, 'Mi ubicación', onUbicacion!),
    ],
  );
}

// ======================================================== evento de SViajito
/// Píldora con cuenta regresiva: "SViajito llegó a El Salvador".
class EventoSViajitoPill extends StatefulWidget {
  const EventoSViajitoPill({super.key, this.onAceptar});

  /// Se llama cuando la persona acepta el reto (el mapa arma la ruta).
  final VoidCallback? onAceptar;
  @override
  State<EventoSViajitoPill> createState() => _EventoSViajitoPillState();
}

class _EventoSViajitoPillState extends State<EventoSViajitoPill> {
  late final Timer _t;
  Duration _resta = _finEvento.difference(DateTime.now());

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _resta = _finEvento.difference(DateTime.now()));
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  String get _texto {
    final r = _resta.isNegative ? Duration.zero : _resta;
    String d(int n) => n.toString().padLeft(2, '0');
    return '${d(r.inHours)}:${d(r.inMinutes % 60)}:${d(r.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () {
      if (Sesion.requiereCuenta(context, 'acompañar a SViajito')) {
        mostrarEventoSViajito(context, onAceptar: widget.onAceptar);
      }
    },
    child: Container(
      height: 36,
      padding: const EdgeInsets.only(left: 6, right: 14),
      decoration: BoxDecoration(
        color: C.dark,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: C.lime.withValues(alpha: 0.6), blurRadius: 14),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              color: C.lime,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.smart_toy_rounded, size: 16, color: C.dark),
          ),
          const SizedBox(width: 8),
          Text('SViajito llegó · ', style: body(13, Colors.white)),
          Text(_texto, style: body(13, C.lime)),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right, size: 18, color: Colors.white),
        ],
      ),
    ),
  );
}

void mostrarEventoSViajito(BuildContext context, {VoidCallback? onAceptar}) {
  _hoja(context, (ctx) {
    return ListView(
      children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: C.blue,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.smart_toy_rounded,
              size: 40,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(child: Text('¡SViajito llegó a El Salvador!', style: title(20))),
        const SizedBox(height: 6),
        Center(
          child: Text(
            'Solo está 24 horas. Si no lo acompañas, vuelve hasta el próximo año.',
            textAlign: TextAlign.center,
            style: body(14),
          ),
        ),
        const SizedBox(height: 16),
        _tarjetaInfo(
          Icons.place_rounded,
          'Reto del año',
          'Visita el Volcán de Izalco con SViajito: un lugar único y difícil de alcanzar.',
        ),
        const SizedBox(height: 10),
        Text('Recompensas', style: title(15)),
        const SizedBox(height: 8),
        _recompensa(
          Icons.verified_rounded,
          'Insignia de SViajito (primera vez)',
        ),
        _recompensa(
          Icons.inventory_2_rounded,
          'Cofre de SViajito (común, poco común o raro) con mapa secreto',
        ),
        _recompensa(Icons.bolt_rounded, 'XP extra'),
        const SizedBox(height: 18),
        Center(
          child: pillButton(
            'Acompañar a SViajito',
            () {
              Navigator.of(ctx).pop();
              if (onAceptar != null) {
                onAceptar();
              } else {
                _aviso(
                  context,
                  '¡Reto aceptado! SViajito te guiará al volcán.',
                );
              }
            },
            w: 250,
            h: 42,
          ),
        ),
      ],
    );
  });
}

Widget _tarjetaInfo(IconData i, String titulo, String texto) => Container(
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: C.mint,
    borderRadius: BorderRadius.circular(20),
  ),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(i, color: C.blue, size: 26),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: title(15)),
            const SizedBox(height: 4),
            Text(texto, style: body(14)),
          ],
        ),
      ),
    ],
  ),
);

Widget _recompensa(IconData i, String t) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 5),
  child: Row(
    children: [
      Container(
        width: 30,
        height: 30,
        decoration: const BoxDecoration(color: C.lime, shape: BoxShape.circle),
        child: Icon(i, size: 18, color: C.dark),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(t, style: body(14))),
    ],
  ),
);

// ================================================================== SViajito
void mostrarSViajito(BuildContext context) {
  _hoja(context, (_) => const _ChatSViajito(), alto: 0.8);
}

class _Msg {
  final bool mio;
  final String texto;
  const _Msg(this.mio, this.texto);
}

class _ChatSViajito extends StatefulWidget {
  const _ChatSViajito();
  @override
  State<_ChatSViajito> createState() => _ChatSViajitoState();
}

class _ChatSViajitoState extends State<_ChatSViajito> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _msgs = [
    const _Msg(
      false,
      '¡Hola! Soy SViajito, tu amigo guía por El Salvador. ¿Quieres que te lleve por una ruta poco conocida o por una imprescindible? También puedes decirme a dónde quieres ir.',
    ),
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _enviar(String t) {
    final texto = t.trim();
    if (texto.isEmpty) return;
    setState(() {
      _msgs.add(_Msg(true, texto));
      _msgs.add(_Msg(false, _responder(texto.toLowerCase(), texto)));
    });
    _ctrl.clear();
    Future.delayed(const Duration(milliseconds: 80), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _responder(String minus, String original) {
    if (minus.contains('poco')) {
      return 'Te recomiendo la Ruta de los Pueblos Escondidos: Concepción de Ataco, Apaneca y una cascada que casi nadie conoce. ¿Te la trazo en el mapa?';
    }
    if (minus.contains('imprescindible') || minus.contains('importante')) {
      return 'Lo imprescindible: Joya de Cerén, el Lago de Coatepeque y el Boquerón. Te voy indicando cada giro. ¿Empezamos?';
    }
    return '¡Vamos a "$original"! Yo te voy diciendo por dónde ir desde tu ubicación y te aviso cuando estés cerca.';
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: C.blue,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.smart_toy_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SViajito', style: title(18)),
              Text('Tu guía por El Salvador', style: body(13)),
            ],
          ),
        ],
      ),
      const SizedBox(height: 12),
      Expanded(
        child: ListView.builder(
          controller: _scroll,
          itemCount: _msgs.length,
          itemBuilder: (_, i) {
            final m = _msgs[i];
            return Align(
              alignment: m.mio ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.74,
                ),
                decoration: BoxDecoration(
                  color: m.mio ? C.blue : C.mint,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  m.texto,
                  style: body(14, m.mio ? Colors.white : C.dark),
                ),
              ),
            );
          },
        ),
      ),
      SizedBox(
        height: 34,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final s in const [
              'Ruta poco conocida',
              'Ruta imprescindible',
              'Quiero ir a un lugar',
            ])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => s == 'Quiero ir a un lugar'
                      ? setState(
                          () => _msgs.add(
                            const _Msg(
                              false,
                              '¡Dime tu destino y te acompaño!',
                            ),
                          ),
                        )
                      : _enviar(s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: C.mint,
                      border: Border.all(color: C.blue),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(s, style: body(13, C.blue)),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 42,
              child: TextField(
                controller: _ctrl,
                onSubmitted: _enviar,
                style: body(15),
                decoration: InputDecoration(
                  hintText: 'Escribe tu destino...',
                  hintStyle: body(15),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: C.lime, width: 1.4),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: C.blue, width: 1.6),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _enviar(_ctrl.text),
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: C.blue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

// ========================================================= misión del avatar
void mostrarMisionAvatar(BuildContext context) {
  _hoja(context, (ctx) {
    return ValueListenableBuilder<AvatarInfo>(
      valueListenable: avatarSel,
      builder: (_, a, _) {
        final m = _misionDe(a);
        return ListView(
          children: [
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: C.blue, width: 3),
                ),
                child: ClipOval(child: img(a.archivo)),
              ),
            ),
            const SizedBox(height: 10),
            Center(child: Text(m.$1, style: title(19))),
            const SizedBox(height: 4),
            Center(
              child: Text('Cada avatar abre lugares nuevos', style: body(13)),
            ),
            const SizedBox(height: 16),
            _tarjetaInfo(Icons.flag_rounded, 'Tu misión', m.$2),
            const SizedBox(height: 12),
            Text('Progreso: 1 de 3 lugares', style: body(14)),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: const LinearProgressIndicator(
                value: 1 / 3,
                minHeight: 10,
                backgroundColor: C.mint,
                color: C.blue,
              ),
            ),
            const SizedBox(height: 12),
            _tarjetaInfo(Icons.map_rounded, 'Recompensa', m.$3),
            const SizedBox(height: 18),
            Center(
              child: pillButton(
                'Ver ruta en el mapa',
                () {
                  Navigator.of(ctx).pop();
                  _aviso(context, 'Ruta de la misión marcada en el mapa.');
                },
                w: 250,
                h: 42,
              ),
            ),
          ],
        );
      },
    );
  });
}

/// (título, misión, recompensa) según el avatar elegido.
(String, String, String) _misionDe(AvatarInfo a) {
  final n = a.archivo;
  if (n.contains('botanica')) {
    return (
      'Misión de la Turista botánica',
      'Visita 3 jardines o reservas naturales del país.',
      'Mapa de la Ruta de las Flores.',
    );
  }
  if (n.contains('degustadora')) {
    return (
      'Misión de la Turista degustadora',
      'Prueba 3 platillos típicos en sitios afiliados.',
      'Mapa secreto de los mejores comedores.',
    );
  }
  if (n.contains('surfista') || n.contains('bañar')) {
    return (
      'Misión del Turista de playa',
      'Visita 3 playas distintas de la costa.',
      'Mapa de playas poco conocidas.',
    );
  }
  if (n.contains('escaladora') || n.contains('extrema')) {
    return (
      'Misión del Turista aventurero',
      'Conquista 3 volcanes o miradores.',
      'Mapa de rutas de senderismo difíciles.',
    );
  }
  return (
    'Misión de tu avatar',
    'Visita 3 lugares importantes de El Salvador.',
    'Mapa guiado de un sitio imprescindible.',
  );
}

// ============================================================== descuentos
class _Descuento {
  final String local;
  final String oferta;
  final String ganado;
  final IconData icono;
  const _Descuento(this.local, this.oferta, this.ganado, this.icono);
}

const _descuentos = [
  _Descuento(
    'Pupusería La Esquina',
    '15 % en tu cuenta',
    'Por visitar Joya de Cerén',
    Icons.restaurant_rounded,
  ),
  _Descuento(
    'Hostal Los Volcanes',
    '2×1 en tu primera noche',
    'Por abrir tu primer cofre',
    Icons.hotel_rounded,
  ),
  _Descuento(
    'Café del Mirador',
    'Bebida gratis',
    'Por llegar al nivel 5',
    Icons.local_cafe_rounded,
  ),
];

void mostrarDescuentos(BuildContext context) {
  _hoja(context, (ctx) {
    return ListView(
      children: [
        Text('Tus descuentos', style: title(20)),
        const SizedBox(height: 4),
        Text(
          'Los dan los locales afiliados a SViaje cuando ganas recompensas.',
          style: body(13),
        ),
        const SizedBox(height: 14),
        for (final d in _descuentos)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: C.mint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: C.lime,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(d.icono, color: C.dark),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.local, style: title(14)),
                      Text(d.oferta, style: body(14, C.blue)),
                      Text(d.ganado, style: body(12)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _canjear(ctx, d),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: C.blue,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text('Canjear', style: body(13, Colors.white)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  });
}

void _canjear(BuildContext context, _Descuento d) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text(d.local, style: title(17), textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.qr_code_2_rounded, size: 150, color: C.dark),
          const SizedBox(height: 6),
          Text(d.oferta, style: body(15, C.blue)),
          const SizedBox(height: 6),
          Text(
            'Muestra este código en el local afiliado.',
            textAlign: TextAlign.center,
            style: body(13),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text('Cerrar', style: body(15, C.blue)),
        ),
      ],
    ),
  );
}

// ============================================================ intercambio
void mostrarIntercambio(BuildContext context) {
  _hoja(context, (ctx) {
    return ListView(
      children: [
        Text('Intercambio de coleccionables', style: title(19)),
        const SizedBox(height: 4),
        Text(
          'Cuando coincides con otro turista cerca de ti, pueden intercambiar un coleccionable único de su avatar.',
          style: body(13),
        ),
        const SizedBox(height: 14),
        Text('Cerca de ti ahora', style: title(15)),
        const SizedBox(height: 8),
        _cerca(
          ctx,
          'Cindy · Turista botánica',
          'avatares/t-botanica.png',
          'Tiene: Dibujo “Orquídea”',
        ),
        _cerca(
          ctx,
          'Gil · Turista surfista',
          'avatares/t-surfista.png',
          'Tiene: Sticker “Ola de El Zonte”',
        ),
        const SizedBox(height: 14),
        Text('Tus coleccionables únicos', style: title(15)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final c in const [
              (Icons.brush_rounded, 'Arte'),
              (Icons.emoji_emotions_rounded, 'Sticker'),
              (Icons.draw_rounded, 'Dibujo'),
            ])
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: C.mint,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      Icon(c.$1, size: 30, color: C.blue),
                      const SizedBox(height: 4),
                      Text(c.$2, style: body(13)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Al empezar recibes algunos coleccionables; intercámbialos para completar tu colección.',
          style: body(12),
        ),
      ],
    );
  }, alto: 0.74);
}

Widget _cerca(BuildContext ctx, String nombre, String avatar, String tiene) =>
    Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: C.mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          SizedBox(width: 46, height: 46, child: ClipOval(child: img(avatar))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre, style: title(13)),
                Text(tiene, style: body(12)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.of(ctx).pop();
              _aviso(ctx, 'Propuesta de intercambio enviada.');
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: C.blue,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text('Intercambiar', style: body(12.5, Colors.white)),
            ),
          ),
        ],
      ),
    );

// Reexporta para que home.dart pueda abrir Plus si lo necesita.
void abrirPlus(BuildContext context) => mostrarPlus(context);
bool get usuarioEsPlus => esPlus.value;
