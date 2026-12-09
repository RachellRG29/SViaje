import 'package:flutter/material.dart';

import '../../tema/app_theme.dart';
import '../../widgets/toast.dart';
import '../tienda/tienda.dart' show mostrarPlus, esPlus;

// ============================================================================
//  PROTOTIPO · Hoja "Tus descuentos" (botón de descuentos del mapa)
//  Tres apartados, cada uno ligado a una fuente de ingresos de SViaje:
//   · Cupones   -> cupones con comisión: el local da el descuento y SViaje
//                  cobra una comisión por cada canje.
//   · Destinos  -> campañas de destinos: MITUR y alcaldías pagan por promover
//                  departamentos o sitios poco visitados.
//   · Reservas  -> comisión por reservas: tours, transporte, guías,
//                  traductores…
//  Usuario registrado: ve y usa los tres apartados.
//  Usuario Plus (premium): además cupones exclusivos, recompensa doble en
//  campañas y 10 % de descuento en reservas.
//  Todo es de ejemplo (sin backend ni pagos reales). Las comisiones NO se le
//  muestran al turista: las registra el backend al canjear / reservar.
// ============================================================================

// ------------------------------------------------------------------ modelos
class _Cupon {
  final String id;
  final String local;
  final String oferta;
  final String detalle; // cómo se gana o dónde está
  final String categoria; // Comida · Hospedaje · Café · Artesanías
  final IconData icono;
  final bool soloPlus;
  const _Cupon(
    this.id,
    this.local,
    this.oferta,
    this.detalle,
    this.categoria,
    this.icono, {
    this.soloPlus = false,
  });
}

class _Campana {
  final String id;
  final String destino;
  final String departamento;
  final String patrocinador; // MITUR, alcaldía…
  final String descripcion;
  final String recompensa;
  final int xp;
  final IconData icono;
  final String vigencia;
  const _Campana(
    this.id,
    this.destino,
    this.departamento,
    this.patrocinador,
    this.descripcion,
    this.recompensa,
    this.xp,
    this.icono,
    this.vigencia,
  );
}

class _Servicio {
  final String id;
  final String nombre;
  final String proveedor;
  final String tipo; // Tours · Transporte · Guías · Traductores
  final String detalle;
  final double precio; // por persona, USD
  final double estrellas;
  final IconData icono;
  const _Servicio(
    this.id,
    this.nombre,
    this.proveedor,
    this.tipo,
    this.detalle,
    this.precio,
    this.estrellas,
    this.icono,
  );
}

class _Reserva {
  final _Servicio s;
  final String fecha;
  final int personas;
  final double total;
  _Reserva(this.s, this.fecha, this.personas, this.total);
}

// --------------------------------------------------------------- catálogo
/// Cupones que el usuario ya ganó (por visitar lugares, abrir cofres…).
const _ganados = <_Cupon>[
  _Cupon(
    'g1',
    'Pupusería La Esquina',
    '15 % en tu cuenta',
    'Por visitar Joya de Cerén',
    'Comida',
    Icons.restaurant_rounded,
  ),
  _Cupon(
    'g2',
    'Hostal Los Volcanes',
    '2×1 en tu primera noche',
    'Por abrir tu primer cofre',
    'Hospedaje',
    Icons.hotel_rounded,
  ),
  _Cupon(
    'g3',
    'Café del Mirador',
    'Bebida gratis',
    'Por llegar al nivel 5',
    'Café',
    Icons.local_cafe_rounded,
  ),
];

/// Cupones de locales afiliados cerca, que se pueden guardar gratis.
const _cerca = <_Cupon>[
  _Cupon(
    'c1',
    'Comedor Doña Tere',
    '10 % en almuerzo típico',
    'A 350 m · Santa Ana centro',
    'Comida',
    Icons.soup_kitchen_rounded,
  ),
  _Cupon(
    'c2',
    'Artesanías El Tule',
    '20 % en piezas de barro',
    'A 600 m · Mercado municipal',
    'Artesanías',
    Icons.palette_rounded,
  ),
  _Cupon(
    'c3',
    'Café Las Brumas',
    'Postre gratis con tu café',
    'A 1.2 km · Ruta de las Flores',
    'Café',
    Icons.coffee_rounded,
  ),
];

/// Cupones exclusivos para usuarios Plus.
const _exclusivosPlus = <_Cupon>[
  _Cupon(
    'p1',
    'Hotel Mar de Plata',
    '30 % en fin de semana',
    'Exclusivo Plus · El Tunco',
    'Hospedaje',
    Icons.beach_access_rounded,
    soloPlus: true,
  ),
  _Cupon(
    'p2',
    'Restaurante El Jardín',
    'Menú degustación 2×1',
    'Exclusivo Plus · Suchitoto',
    'Comida',
    Icons.dinner_dining_rounded,
    soloPlus: true,
  ),
];

const _campanas = <_Campana>[
  _Campana(
    'k1',
    'Perquín y la Ruta de la Paz',
    'Morazán',
    'MITUR',
    'Recorre la historia, los bosques de pino y el Museo de la Revolución.',
    'Cofre raro + cupón de hospedaje',
    150,
    Icons.forest_rounded,
    'Hasta el 31 de enero',
  ),
  _Campana(
    'k2',
    'Laguna de Alegría',
    'Usulután',
    'Alcaldía de Alegría',
    'La “Esmeralda de América” dentro del cráter de un volcán.',
    'Insignia “Esmeralda” + 15 % en comedores',
    120,
    Icons.water_rounded,
    'Hasta el 15 de febrero',
  ),
  _Campana(
    'k3',
    'Cacaopera y su cultura lenca',
    'Morazán',
    'Alcaldía de Cacaopera',
    'Museo Winakirika, artesanía y tradición del pueblo kakawira.',
    'Coleccionable único + 20 % en artesanías',
    130,
    Icons.museum_rounded,
    'Hasta el 28 de febrero',
  ),
  _Campana(
    'k4',
    'Playas de La Unión',
    'La Unión',
    'MITUR',
    'Islas del golfo de Fonseca y playas poco visitadas del oriente.',
    'Mapa secreto de islas + cofre especial',
    180,
    Icons.sailing_rounded,
    'Hasta el 31 de marzo',
  ),
];

const _tiposServicio = ['Tours', 'Transporte', 'Guías', 'Traductores'];

const _servicios = <_Servicio>[
  _Servicio(
    's1',
    'Tour Ruta de las Flores',
    'Flores Tours SV',
    'Tours',
    'Día completo · 5 pueblos · incluye almuerzo',
    35,
    4.8,
    Icons.local_florist_rounded,
  ),
  _Servicio(
    's2',
    'Subida al volcán de Santa Ana',
    'Aventura Ilamatepec',
    'Tours',
    '4 h · nivel medio · guía certificado',
    25,
    4.9,
    Icons.terrain_rounded,
  ),
  _Servicio(
    's3',
    'Traslado aeropuerto ⇄ El Tunco',
    'Shuttle Costa',
    'Transporte',
    'Van con aire · hasta 8 personas',
    20,
    4.6,
    Icons.airport_shuttle_rounded,
  ),
  _Servicio(
    's4',
    'Shuttle San Salvador ⇄ Suchitoto',
    'Rutas Cuscatlán',
    'Transporte',
    'Salidas 7:00 y 14:00',
    12,
    4.5,
    Icons.directions_bus_rounded,
  ),
  _Servicio(
    's5',
    'Guía local en Suchitoto',
    'Carlos M. · guía certificado',
    'Guías',
    '3 h · historia, lago Suchitlán y añil',
    18,
    5.0,
    Icons.hiking_rounded,
  ),
  _Servicio(
    's6',
    'Guía en Joya de Cerén y Tazumal',
    'Ana R. · arqueóloga',
    'Guías',
    'Medio día · sitios mayas',
    22,
    4.8,
    Icons.account_balance_rounded,
  ),
  _Servicio(
    's7',
    'Traductor inglés–español',
    'Lingua SV',
    'Traductores',
    'Por hora · acompañamiento presencial',
    15,
    4.7,
    Icons.translate_rounded,
  ),
  _Servicio(
    's8',
    'Intérprete de señas (LESSA)',
    'Señas Inclusivas',
    'Traductores',
    'Por hora · tours y trámites',
    15,
    4.9,
    Icons.sign_language_rounded,
  ),
];

/// Descuento Plus en reservas.
const double _descuentoPlus = 0.10;

// ------------------------------------------------- estado (en memoria, demo)
final ValueNotifier<Set<String>> _guardados = ValueNotifier<Set<String>>({});
final ValueNotifier<Set<String>> _usados = ValueNotifier<Set<String>>({});
final ValueNotifier<Set<String>> _unidas = ValueNotifier<Set<String>>({});
final ValueNotifier<List<_Reserva>> _reservas = ValueNotifier<List<_Reserva>>(
  [],
);

// =========================================================== hoja principal
/// Abre la hoja de descuentos con las pestañas Cupones · Destinos · Reservas.
void mostrarDescuentos(BuildContext context, {int pestana = 0}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final pad = MediaQuery.of(ctx).padding;
      return Container(
        height: MediaQuery.of(ctx).size.height * 0.84,
        padding: EdgeInsets.fromLTRB(18, 10, 18, pad.bottom + 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: DefaultTabController(
          length: 3,
          initialIndex: pestana,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
              Row(
                children: [
                  Expanded(child: Text('Tus descuentos', style: title(20))),
                  const _InsigniaPlan(),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Cupones de locales afiliados, destinos con premios y reservas con beneficios.',
                style: body(13),
              ),
              const SizedBox(height: 12),
              Container(
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: C.mint,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: TabBar(
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: C.blue,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: C.dark,
                  labelStyle: body(14),
                  unselectedLabelStyle: body(14),
                  labelPadding: EdgeInsets.zero,
                  tabs: const [
                    Tab(text: 'Cupones'),
                    Tab(text: 'Destinos'),
                    Tab(text: 'Reservas'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Expanded(
                child: TabBarView(
                  children: [_TabCupones(), _TabDestinos(), _TabReservas()],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Píldora "Plus" o "Hazte Plus" en la esquina de la hoja.
class _InsigniaPlan extends StatelessWidget {
  const _InsigniaPlan();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: esPlus,
    builder: (_, plus, _) => GestureDetector(
      onTap: plus ? null : () => mostrarPlus(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: plus ? C.blue : C.lime,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.workspace_premium_rounded,
              size: 16,
              color: plus ? Colors.white : C.dark,
            ),
            const SizedBox(width: 4),
            Text(
              plus ? 'Plus' : 'Hazte Plus',
              style: body(12.5, plus ? Colors.white : C.dark),
            ),
          ],
        ),
      ),
    ),
  );
}

// ============================================================ pestaña cupones
class _TabCupones extends StatefulWidget {
  const _TabCupones();

  @override
  State<_TabCupones> createState() => _TabCuponesState();
}

class _TabCuponesState extends State<_TabCupones> {
  static const _cats = ['Todos', 'Comida', 'Hospedaje', 'Café', 'Artesanías'];
  String _cat = 'Todos';

  bool _pasa(_Cupon c) => _cat == 'Todos' || c.categoria == _cat;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_guardados, _usados, esPlus]),
      builder: (context, _) {
        final plus = esPlus.value;
        final misCupones = [
          ..._ganados,
          ..._cerca.where((c) => _guardados.value.contains(c.id)),
          if (plus)
            ..._exclusivosPlus.where((c) => _guardados.value.contains(c.id)),
        ].where(_pasa).toList();
        final disponibles = _cerca
            .where((c) => !_guardados.value.contains(c.id) && _pasa(c))
            .toList();
        final exclusivos = _exclusivosPlus
            .where((c) => !_guardados.value.contains(c.id) && _pasa(c))
            .toList();

        return ListView(
          children: [
            _chips(_cats, _cat, (v) => setState(() => _cat = v)),
            const SizedBox(height: 12),
            _seccion('Mis cupones', misCupones.length),
            if (misCupones.isEmpty)
              _vacio('No tienes cupones de esta categoría todavía.'),
            for (final c in misCupones)
              _tarjetaCupon(context, c, guardado: true),
            if (disponibles.isNotEmpty) ...[
              const SizedBox(height: 8),
              _seccion('Cerca de ti', disponibles.length),
              for (final c in disponibles) _tarjetaCupon(context, c),
            ],
            if (exclusivos.isNotEmpty) ...[
              const SizedBox(height: 8),
              _seccion('Exclusivos Plus', exclusivos.length, plus: true),
              for (final c in exclusivos)
                _tarjetaCupon(context, c, bloqueado: !plus),
            ],
            const SizedBox(height: 6),
            _nota(
              'Cada cupón se canjea una vez mostrando el código QR en el local afiliado.',
            ),
          ],
        );
      },
    );
  }

  Widget _tarjetaCupon(
    BuildContext context,
    _Cupon c, {
    bool guardado = false,
    bool bloqueado = false,
  }) {
    final usado = _usados.value.contains(c.id);
    final String texto;
    final VoidCallback onTap;
    if (bloqueado) {
      texto = 'Plus';
      onTap = () => mostrarPlus(context);
    } else if (usado) {
      texto = 'Usado';
      onTap = () {};
    } else if (guardado) {
      texto = 'Canjear';
      onTap = () => _canjear(context, c);
    } else {
      texto = 'Obtener';
      onTap = () {
        _guardados.value = {..._guardados.value, c.id};
        Toast.mostrar(
          context,
          'Cupón guardado en “Mis cupones”.',
          tipo: TipoToast.exito,
        );
      };
    }
    return Opacity(
      opacity: usado ? 0.55 : 1,
      child: _tarjeta(
        icono: bloqueado ? Icons.lock_rounded : c.icono,
        titulo: c.local,
        destacado: c.oferta,
        detalle: c.detalle,
        boton: _boton(texto, onTap, relleno: !usado, plus: bloqueado),
      ),
    );
  }
}

void _canjear(BuildContext context, _Cupon c) {
  final codigo =
      'SV-${c.id.toUpperCase()}-${(DateTime.now().millisecondsSinceEpoch % 10000).toString().padLeft(4, '0')}';
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text(c.local, style: title(17), textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.qr_code_2_rounded, size: 150, color: C.dark),
          Text(codigo, style: title(14, C.blue)),
          const SizedBox(height: 6),
          Text(c.oferta, style: body(15, C.blue)),
          const SizedBox(height: 6),
          Text(
            'Muestra este código en el local afiliado. Válido por 15 minutos.',
            textAlign: TextAlign.center,
            style: body(13),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text('Cerrar', style: body(15, C.dark)),
        ),
        TextButton(
          onPressed: () {
            // Aquí el backend registra el canje (y la comisión del local).
            _usados.value = {..._usados.value, c.id};
            Navigator.of(ctx).pop();
            Toast.mostrar(
              context,
              '¡Cupón canjeado! Disfruta tu descuento.',
              tipo: TipoToast.exito,
            );
          },
          child: Text('Ya lo usé', style: body(15, C.blue)),
        ),
      ],
    ),
  );
}

// =========================================================== pestaña destinos
class _TabDestinos extends StatelessWidget {
  const _TabDestinos();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_unidas, esPlus]),
      builder: (context, _) {
        final plus = esPlus.value;
        return ListView(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: C.lime.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(Icons.campaign_rounded, color: C.dark),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      plus
                          ? 'Eres Plus: ganas el doble de XP en cada destino de campaña.'
                          : 'Visita estos destinos y gana premios extra. Con Plus ganas el doble de XP.',
                      style: body(13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (final k in _campanas) _tarjetaCampana(context, k, plus),
            _nota(
              'Campañas promovidas por MITUR y alcaldías para impulsar el turismo en todo el país.',
            ),
          ],
        );
      },
    );
  }

  Widget _tarjetaCampana(BuildContext context, _Campana k, bool plus) {
    final unida = _unidas.value.contains(k.id);
    final xp = plus ? k.xp * 2 : k.xp;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: C.mint,
        borderRadius: BorderRadius.circular(20),
        border: unida ? Border.all(color: C.blue, width: 1.5) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconoRedondo(k.icono),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k.destino, style: title(14)),
                    Text(k.departamento, style: body(12.5)),
                  ],
                ),
              ),
              _etiqueta('Con ${k.patrocinador}'),
            ],
          ),
          const SizedBox(height: 8),
          Text(k.descripcion, style: body(13)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.card_giftcard_rounded, size: 18, color: C.blue),
              const SizedBox(width: 6),
              Expanded(child: Text(k.recompensa, style: body(13, C.blue))),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.bolt_rounded, size: 18, color: C.blue),
              const SizedBox(width: 6),
              Text('+$xp XP', style: body(13, C.blue)),
              if (plus) ...[const SizedBox(width: 6), _etiqueta('×2 Plus')],
              const Spacer(),
              Text(k.vigencia, style: body(11.5)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _boton('Ver en el mapa', () {
                Toast.mostrar(
                  context,
                  '${k.destino} marcado en el mapa.',
                  tipo: TipoToast.exito,
                );
                Navigator.of(context).pop();
              }, relleno: false),
              const SizedBox(width: 8),
              _boton(unida ? 'Participando' : 'Participar', () {
                if (unida) return;
                _unidas.value = {..._unidas.value, k.id};
                Toast.mostrar(
                  context,
                  'Te uniste a la campaña. ¡Visita ${k.destino} para ganar!',
                  tipo: TipoToast.exito,
                );
              }, relleno: !unida),
            ],
          ),
        ],
      ),
    );
  }
}

// =========================================================== pestaña reservas
class _TabReservas extends StatefulWidget {
  const _TabReservas();

  @override
  State<_TabReservas> createState() => _TabReservasState();
}

class _TabReservasState extends State<_TabReservas> {
  String _tipo = _tiposServicio.first;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_reservas, esPlus]),
      builder: (context, _) {
        final plus = esPlus.value;
        final lista = _servicios.where((s) => s.tipo == _tipo).toList();
        return ListView(
          children: [
            if (_reservas.value.isNotEmpty) ...[
              _seccion('Mis reservas', _reservas.value.length),
              for (final r in _reservas.value) _tarjetaReserva(r),
              const SizedBox(height: 8),
            ],
            _chips(_tiposServicio, _tipo, (v) => setState(() => _tipo = v)),
            const SizedBox(height: 12),
            if (!plus)
              GestureDetector(
                onTap: () => mostrarPlus(context),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: C.lime.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: C.dark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Con Plus tienes 10 % de descuento en todas tus reservas.',
                          style: body(13),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: C.dark),
                    ],
                  ),
                ),
              ),
            for (final s in lista)
              _tarjeta(
                icono: s.icono,
                titulo: s.nombre,
                destacado: plus
                    ? '\$${_precio(s.precio * (1 - _descuentoPlus))} c/u · antes \$${_precio(s.precio)}'
                    : '\$${_precio(s.precio)} por persona',
                detalle:
                    '${s.proveedor} · ${s.estrellas.toStringAsFixed(1)}/5\n${s.detalle}',
                boton: _boton('Reservar', () => _reservar(context, s)),
              ),
            _nota(
              'Reservas con proveedores verificados por SViaje. Pagas en la app y recibes tu comprobante al instante.',
            ),
          ],
        );
      },
    );
  }

  Widget _tarjetaReserva(_Reserva r) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: C.blue, width: 1.5),
    ),
    child: Row(
      children: [
        _iconoRedondo(Icons.event_available_rounded),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.s.nombre, style: title(13.5)),
              Text(
                '${r.fecha} · ${r.personas} ${r.personas == 1 ? 'persona' : 'personas'}',
                style: body(12.5),
              ),
              Text('Total: \$${_precio(r.total)}', style: body(13, C.blue)),
            ],
          ),
        ),
        _etiqueta('Confirmada'),
      ],
    ),
  );
}

/// Diálogo para elegir fecha y personas, con resumen de precio.
void _reservar(BuildContext context, _Servicio s) {
  final hoy = DateTime.now();
  final fechas = List.generate(5, (i) => hoy.add(Duration(days: i + 1)));
  var fecha = fechas.first;
  var personas = 1;

  showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) {
        final plus = esPlus.value;
        final subtotal = s.precio * personas;
        final desc = plus ? subtotal * _descuentoPlus : 0.0;
        final total = subtotal - desc;
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          title: Text(s.nombre, style: title(17), textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.proveedor, style: body(13)),
              const SizedBox(height: 12),
              Text('Fecha', style: title(14)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final f in fechas)
                    GestureDetector(
                      onTap: () => set(() => fecha = f),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: f == fecha ? C.blue : C.mint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _fechaCorta(f),
                          style: body(12.5, f == fecha ? Colors.white : C.dark),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text('Personas', style: title(14))),
                  IconButton(
                    onPressed: personas > 1
                        ? () => set(() => personas--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  Text('$personas', style: title(16)),
                  IconButton(
                    onPressed: personas < 10
                        ? () => set(() => personas++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              ),
              const Divider(),
              _filaPrecio('Subtotal', subtotal),
              if (plus) _filaPrecio('Descuento Plus (10 %)', -desc),
              _filaPrecio('Total', total, fuerte: true),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancelar', style: body(15, C.dark)),
            ),
            TextButton(
              onPressed: () {
                // Prototipo: aquí irá el pago real; el backend registra la
                // reserva y la comisión del proveedor.
                _reservas.value = [
                  ..._reservas.value,
                  _Reserva(s, _fechaCorta(fecha), personas, total),
                ];
                Navigator.of(ctx).pop();
                Toast.mostrar(
                  context,
                  '¡Reserva confirmada! La verás en “Mis reservas”.',
                  tipo: TipoToast.exito,
                );
              },
              child: Text('Confirmar', style: body(15, C.blue)),
            ),
          ],
        );
      },
    ),
  );
}

Widget _filaPrecio(String t, double v, {bool fuerte = false}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 2),
  child: Row(
    children: [
      Expanded(child: Text(t, style: fuerte ? title(14) : body(13.5))),
      Text(
        '${v < 0 ? '−' : ''}\$${_precio(v.abs())}',
        style: fuerte ? title(15, C.blue) : body(13.5),
      ),
    ],
  ),
);

String _precio(double v) => v.toStringAsFixed(2);

String _fechaCorta(DateTime d) {
  const dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
  const meses = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  return '${dias[d.weekday - 1]} ${d.day} ${meses[d.month - 1]}';
}

// ====================================================== piezas compartidas
Widget _chips(List<String> opciones, String sel, ValueChanged<String> onSel) =>
    SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final o in opciones)
            GestureDetector(
              onTap: () => onSel(o),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: o == sel ? C.dark : C.mint,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Text(
                  o,
                  style: body(13.5, o == sel ? Colors.white : C.dark),
                ),
              ),
            ),
        ],
      ),
    );

Widget _seccion(String t, int n, {bool plus = false}) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: Row(
    children: [
      if (plus) ...[
        const Icon(Icons.workspace_premium_rounded, size: 18, color: C.blue),
        const SizedBox(width: 4),
      ],
      Text(t, style: title(15)),
      const SizedBox(width: 6),
      Text('($n)', style: body(13)),
    ],
  ),
);

Widget _vacio(String t) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 10),
  child: Text(t, style: body(13, Colors.black54)),
);

Widget _nota(String t) => Padding(
  padding: const EdgeInsets.only(top: 4, bottom: 8),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Icons.info_outline_rounded, size: 16, color: Colors.black45),
      const SizedBox(width: 6),
      Expanded(child: Text(t, style: body(12, Colors.black54))),
    ],
  ),
);

Widget _iconoRedondo(IconData i) => Container(
  width: 46,
  height: 46,
  decoration: const BoxDecoration(color: C.lime, shape: BoxShape.circle),
  child: Icon(i, color: C.dark),
);

Widget _etiqueta(String t) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(10),
  ),
  child: Text(t, style: body(11.5, C.blue)),
);

Widget _tarjeta({
  required IconData icono,
  required String titulo,
  required String destacado,
  required String detalle,
  required Widget boton,
}) => Container(
  margin: const EdgeInsets.only(bottom: 10),
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    color: C.mint,
    borderRadius: BorderRadius.circular(20),
  ),
  child: Row(
    children: [
      _iconoRedondo(icono),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: title(14)),
            Text(destacado, style: body(14, C.blue)),
            Text(detalle, style: body(12)),
          ],
        ),
      ),
      const SizedBox(width: 8),
      boton,
    ],
  ),
);

Widget _boton(
  String t,
  VoidCallback onTap, {
  bool relleno = true,
  bool plus = false,
}) => GestureDetector(
  onTap: onTap,
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: relleno ? C.blue : Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: relleno ? null : Border.all(color: C.blue),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (plus) ...[
          const Icon(
            Icons.workspace_premium_rounded,
            size: 15,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
        ],
        Text(t, style: body(13, relleno ? Colors.white : C.blue)),
      ],
    ),
  ),
);
