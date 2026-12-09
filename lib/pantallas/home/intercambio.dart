import 'package:flutter/material.dart';

import '../../servicios/api.dart' show ApiError;
import '../../servicios/sesion.dart';
import '../../tema/app_theme.dart';
import '../../tema/estado.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/toast.dart';
import 'cofres_mapa.dart' show confirmar;

// ============================================================================
//  INTERCAMBIO DE COLECCIONABLES
//   · Arte      = fondos de perfil
//   · Stickers  = stickers de los paquetes
//   · Dibujos   = próximamente
//  Solo se intercambia lo que se ganó o compró (no lo que viene de inicio) y
//  no se puede recibir algo que ya se tiene. Los turistas cercanos son de
//  ejemplo; cuando haya servidor vendrán de personas reales.
// ============================================================================

void mostrarIntercambioColeccion(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _HojaIntercambio(),
  );
}

/// Un coleccionable intercambiable.
class _Item {
  const _Item(this.clave, this.nombre, this.archivo, this.esFondo);
  final String clave; // 'fondo:playa' o 'sticker:p-playa/sol'
  final String nombre;
  final String archivo; // relativo a assets/images/
  final bool esFondo;
}

_Item? _item(String clave) {
  for (final f in kFondos) {
    if ('fondo:${f.id}' == clave)
      return _Item(clave, f.nombre, f.archivo, true);
  }
  for (final p in kPaquetes) {
    for (final s in p.stickers) {
      if ('sticker:${s.id}' == clave) {
        return _Item(clave, '${s.nombre} (${p.nombre})', s.archivo, false);
      }
    }
  }
  return null;
}

/// Lo que la persona puede ofrecer: lo que ganó o compró.
List<_Item> _mios(int cat) {
  final ds = desbloqueados.value;
  if (cat == 0) {
    return [
      for (final f in kFondos)
        if (!f.desbloqueado && ds.contains('fondo:${f.id}'))
          _Item('fondo:${f.id}', f.nombre, f.archivo, true),
    ];
  }
  return [
    for (final p in kPaquetes)
      for (final s in p.stickers)
        if (ds.contains('sticker:${s.id}'))
          _Item(
            'sticker:${s.id}',
            '${s.nombre} (${p.nombre})',
            s.archivo,
            false,
          ),
  ];
}

/// ¿Ya lo tiene? ¿Puede recibirlo?
bool _loTengo(_Item it) => it.esFondo
    ? kFondos.any((f) => 'fondo:${f.id}' == it.clave && Coleccion.fondo(f))
    : desbloqueados.value.contains(it.clave);

bool _puedeRecibir(_Item it) {
  if (_loTengo(it)) return false;
  if (!it.esFondo) {
    for (final p in kPaquetes) {
      if (p.premium &&
          p.stickers.any((s) => 'sticker:${s.id}' == it.clave) &&
          !Sesion.esPremium) {
        return false; // el paquete Plus solo lo reciben miembros Plus
      }
    }
  }
  return true;
}

class _Vecino {
  const _Vecino(this.nombre, this.avatar, this.arte, this.sticker);
  final String nombre, avatar, arte, sticker;
}

const _vecinos = [
  _Vecino(
    'Cindy · Turista botánica',
    'avatares/t-botanica.png',
    'fondo:playa',
    'sticker:p-botanica/hibiscus',
  ),
  _Vecino(
    'Gil · Turista surfista',
    'avatares/t-surfista.png',
    'fondo:creador',
    'sticker:p-playa/concha',
  ),
  _Vecino(
    'Carla · Turista escaladora',
    'avatares/t-escaladora.png',
    'fondo:botanica',
    'sticker:p-playa/sol',
  ),
];

class _HojaIntercambio extends StatefulWidget {
  const _HojaIntercambio();
  @override
  State<_HojaIntercambio> createState() => _HojaIntercambioState();
}

class _HojaIntercambioState extends State<_HojaIntercambio> {
  static const _tabs = ['Arte', 'Stickers', 'Dibujos'];
  int _cat = 0;
  _Item? _sel; // lo que la persona ofrece

  Future<void> _cambiar(_Vecino v, _Item suyo) async {
    final mio = _sel;
    if (mio == null) {
      Toast.mostrar(context, 'Primero elige lo que quieres ofrecer');
      return;
    }
    final si = await confirmar(
      context,
      titulo: '¿Intercambiar?',
      texto:
          'Das "${mio.nombre}" y recibes "${suyo.nombre}" de ${v.nombre.split(' · ').first}.',
      si: 'Sí, intercambiar',
      no: 'Cancelar',
    );
    if (!si || !mounted) return;
    try {
      // El servidor valida y hace el cambio (y quita el fondo si estaba puesto).
      await Sesion.intercambiar(mio.clave, suyo.clave);
    } on ApiError catch (e) {
      if (mounted) Toast.mostrar(context, e.mensaje, tipo: TipoToast.error);
      return;
    }
    if (!mounted) return;
    setState(() => _sel = null);
    Toast.mostrar(
      context,
      '¡Intercambio hecho! Ahora tienes ${suyo.nombre}',
      tipo: TipoToast.exito,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    final alto = MediaQuery.of(context).size.height * 0.8;
    return Container(
      height: alto,
      padding: EdgeInsets.fromLTRB(18, 10, 18, pad.bottom + 14),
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
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Intercambio de coleccionables', style: title(19)),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Cambia uno de los tuyos con un turista cerca de ti. Solo se intercambia lo que ganaste o compraste.',
              style: body(13),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Padding(
                  padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _cat = i;
                      _sel = null;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: i == _cat ? C.blue : C.mint,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        _tabs[i],
                        style: body(14, i == _cat ? Colors.white : C.blue),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _cat == 2
                ? _proximamente()
                : ValueListenableBuilder<Set<String>>(
                    valueListenable: desbloqueados,
                    builder: (_, _, _) => _contenido(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _proximamente() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.brush_rounded, size: 54, color: C.blue),
        const SizedBox(height: 10),
        Text('Próximamente', style: title(18)),
        const SizedBox(height: 4),
        Text(
          'Los dibujos se podrán intercambiar muy pronto.',
          textAlign: TextAlign.center,
          style: body(13),
        ),
      ],
    ),
  );

  Widget _contenido() {
    final mios = _mios(_cat);
    final unidad = _cat == 0 ? 'fondos' : 'stickers';
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Text('Tú ofreces', style: title(15)),
        const SizedBox(height: 8),
        if (mios.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: C.mint,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              'Aún no tienes $unidad para intercambiar. Consíguelos en cofres, en retos o en la tienda.',
              style: body(13),
            ),
          )
        else
          SizedBox(
            height: 98,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: mios.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => _tarjetaMia(mios[i]),
            ),
          ),
        const SizedBox(height: 16),
        Text('Cerca de ti ahora', style: title(15)),
        const SizedBox(height: 8),
        ..._vecinosConOferta(),
        const SizedBox(height: 8),
        Text(
          'Los turistas cercanos son de ejemplo hasta que conectemos el servidor.',
          style: body(11),
        ),
      ],
    );
  }

  Widget _tarjetaMia(_Item it) {
    final sel = _sel?.clave == it.clave;
    return GestureDetector(
      onTap: () => setState(() => _sel = sel ? null : it),
      child: Container(
        width: 84,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: C.mint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? C.blue : C.lime, width: sel ? 2 : 1),
        ),
        child: Column(
          children: [
            Expanded(child: _Vista(it)),
            const SizedBox(height: 4),
            Text(
              it.nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: body(10.5),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _vecinosConOferta() {
    final filas = <Widget>[];
    for (final v in _vecinos) {
      final it = _item(_cat == 0 ? v.arte : v.sticker);
      if (it == null || !_puedeRecibir(it)) continue;
      filas.add(_filaVecino(v, it));
    }
    if (filas.isEmpty) {
      filas.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Por ahora nadie cerca tiene algo que no tengas. Vuelve a mirar más tarde.',
            style: body(13),
          ),
        ),
      );
    }
    return filas;
  }

  Widget _filaVecino(_Vecino v, _Item it) {
    final listo = _sel != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: C.mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: ClipOval(child: img(v.avatar)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.nombre, style: title(13)),
                    Text(
                      'Ofrece: ${it.nombre}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: body(12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(width: 52, height: 52, child: _Vista(it)),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () => _cambiar(v, it),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: listo ? C.blue : C.blue.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  listo ? 'Intercambiar' : 'Elige qué ofreces',
                  style: body(12.5, Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Imagen del coleccionable: el fondo recortado, el sticker completo.
class _Vista extends StatelessWidget {
  const _Vista(this.item);
  final _Item item;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: Container(
      color: Colors.white,
      padding: EdgeInsets.all(item.esFondo ? 0 : 4),
      child: Image.asset(
        'assets/images/${item.archivo}',
        width: double.infinity,
        height: double.infinity,
        fit: item.esFondo ? BoxFit.cover : BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(
          item.esFondo ? Icons.image_rounded : Icons.emoji_emotions_rounded,
          color: C.blue,
        ),
      ),
    ),
  );
}
