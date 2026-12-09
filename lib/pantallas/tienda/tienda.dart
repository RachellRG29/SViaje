import 'package:flutter/material.dart';

import '../../tema/app_theme.dart';
import '../../tema/estado.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/sviaje_navbar.dart';
import '../../widgets/toast.dart';
import '../../servicios/api.dart' show ApiError;
import '../../servicios/sesion.dart';

// ============================================================================
//  PROTOTIPO · Tienda virtual de SViaje (fuente de ingreso 5) + SViaje Plus
//  (fuente de ingreso 1). Todo es de ejemplo: monedas, compras y suscripción
//  viven en memoria. Cuando haya backend, estas tres variables vendrán de la
//  cuenta del usuario y las compras se validarán en el servidor.
// ============================================================================

/// Saldo de monedas del usuario (de prueba).
final ValueNotifier<int> monedas = ValueNotifier<int>(500);

/// ¿Es miembro Plus? ($3.99 al mes)
final ValueNotifier<bool> esPlus = ValueNotifier<bool>(false);

/// Ids de los artículos que el usuario ya tiene.
final ValueNotifier<Set<String>> poseidos = ValueNotifier<Set<String>>(
  <String>{},
);

enum TipoArticulo { marco, fondo, sticker, avatar }

/// Un artículo de la tienda.
class Articulo {
  final String id;
  final String nombre;
  final String descripcion;
  final TipoArticulo tipo;
  final int precio; // en monedas
  final String? imagen; // relativo a assets/images/ (si no hay, se dibuja)
  final IconData? icono; // para stickers dibujados
  final List<Color> colores; // degradado de la vista previa
  final String? etiqueta; // Temporada, Marca aliada, Lugar turístico...
  final bool soloPlus; // exclusivo de miembros Plus
  final String? logro; // si se consigue SOLO ganándolo (cofres, misiones...)
  final String? desbloquea; // clave de coleccionable que abre ('marco:pupusas')
  final String? paquete; // id del paquete de stickers que abre
  const Articulo(
    this.id,
    this.nombre,
    this.tipo,
    this.precio, {
    this.descripcion = '',
    this.imagen,
    this.icono,
    this.colores = const [Color(0xFFCFE1A2), Color(0xFFE6F6EB)],
    this.etiqueta,
    this.soloPlus = false,
    this.logro,
    this.desbloquea,
    this.paquete,
  });
}

const _catalogo = <Articulo>[
  // ---------------- Temporada (avatares vestidos según la época)
  Articulo(
    'av-navidad',
    'Botánica · Navidad',
    TipoArticulo.avatar,
    350,
    descripcion: 'Tu avatar con gorro navideño. Solo hasta fin de temporada.',
    imagen: 'avatares/t-botanica.png',
    colores: [Color(0xFFE9B7B7), Color(0xFFFFF1E6)],
    etiqueta: 'Temporada',
  ),
  Articulo(
    'av-campero',
    'Pollo Campero',
    TipoArticulo.avatar,
    420,
    descripcion: 'Avatar de la marca aliada. Cada compra apoya al convenio.',
    imagen: 'avatares/t-degustadora.png',
    colores: [Color(0xFFFFD9A6), Color(0xFFFFF4E0)],
    etiqueta: 'Marca aliada',
  ),
  // ---------------- Avatares vestidos de un lugar turístico
  Articulo(
    'av-suchitoto',
    'Explorador · Suchitoto',
    TipoArticulo.avatar,
    380,
    descripcion: 'Avatar vestido con el estilo de Suchitoto.',
    imagen: 'avatares/t-explorador.png',
    colores: [Color(0xFFBFD9C4), Color(0xFFE6F6EB)],
    etiqueta: 'Lugar turístico',
  ),
  Articulo(
    'av-sviajito',
    'SViajito Plus',
    TipoArticulo.avatar,
    0,
    descripcion: 'Versión especial de SViajito, solo para miembros Plus.',
    icono: Icons.smart_toy_rounded,
    colores: [Color(0xFF1E56CD), Color(0xFF6C93E8)],
    etiqueta: 'Plus',
    soloPlus: true,
  ),
  // ---------------- Marcos
  Articulo(
    'm-pupusas',
    'Marco Pupusas',
    TipoArticulo.marco,
    120,
    descripcion: 'Un marco bien salvadoreño para tu avatar.',
    imagen: 'marcos/m-pupusas.png',
    desbloquea: 'marco:pupusas',
  ),
  Articulo(
    'm-futbol',
    'Marco Fútbol',
    TipoArticulo.marco,
    150,
    descripcion: 'Para los que viven la cancha.',
    imagen: 'marcos/m-futbol.png',
    desbloquea: 'marco:futbol',
  ),
  Articulo(
    'm-hortensias',
    'Marco Hortensias',
    TipoArticulo.marco,
    180,
    descripcion: 'Flores azules alrededor de tu avatar.',
    imagen: 'marcos/m-hortensias.png',
    desbloquea: 'marco:hortensias',
  ),
  Articulo(
    'm-videojuego',
    'Marco Videojuego',
    TipoArticulo.marco,
    200,
    descripcion: 'Para los que juegan en serio. También sale en cofres raros.',
    imagen: 'marcos/m-videojuego.png',
    desbloquea: 'marco:videojuego',
  ),
  Articulo(
    'm-explorador',
    'Marco Explorador',
    TipoArticulo.marco,
    0,
    descripcion: 'Marco mensual exclusivo para miembros Plus.',
    imagen: 'marcos/m-explorador.png',
    etiqueta: 'Plus',
    soloPlus: true,
    desbloquea: 'marco:explorador',
  ),
  // ---------------- Fondos
  Articulo(
    'f-botanica',
    'Fondo Botánico',
    TipoArticulo.fondo,
    250,
    descripcion: 'Un fondo verde y tranquilo para tu perfil.',
    imagen: 'fondosPerfil/bg-botanica.png',
    desbloquea: 'fondo:botanica',
  ),
  Articulo(
    'f-playa',
    'Fondo Playa',
    TipoArticulo.fondo,
    300,
    descripcion: 'El mejor día de playa en tu perfil.',
    imagen: 'fondosPerfil/bg-playa.png',
    desbloquea: 'fondo:playa',
  ),
  Articulo(
    'f-creador',
    'Fondo Creador de contenido',
    TipoArticulo.fondo,
    300,
    descripcion: 'Para quienes cuentan El Salvador a su manera.',
    imagen: 'fondosPerfil/bg-creador-c.png',
    desbloquea: 'fondo:creador',
  ),
  // ---------------- Paquetes de stickers (se compran completos)
  Articulo(
    'pk-botanica',
    'Stickers · Botánica',
    TipoArticulo.sticker,
    200,
    descripcion: 'Hibiscus, izote, loto, maquilishuat y más. 10 stickers.',
    icono: Icons.local_florist_rounded,
    colores: [Color(0xFFBFD9C4), Color(0xFFE6F6EB)],
    etiqueta: 'Paquete',
    paquete: 'p-botanica',
  ),
  Articulo(
    'pk-playa',
    'Stickers · Playa',
    TipoArticulo.sticker,
    300,
    descripcion: 'Concha, flotador, helado, sol y más. 11 stickers.',
    icono: Icons.beach_access_rounded,
    colores: [Color(0xFF9CC9F0), Color(0xFFE5F3FF)],
    etiqueta: 'Paquete',
    paquete: 'p-playa',
  ),
  Articulo(
    'pk-morado',
    'Stickers · Morado Premium',
    TipoArticulo.sticker,
    0,
    descripcion: 'El paquete exclusivo para miembros Plus. 10 stickers.',
    icono: Icons.auto_awesome_rounded,
    colores: [Color(0xFFB79CE8), Color(0xFFEFE6FF)],
    etiqueta: 'Plus',
    soloPlus: true,
    paquete: 'p-morado-premium',
  ),
];

/// ¿Ya lo tiene? (comprado aquí o ganado en cofres y retos)
bool _loTengo(Articulo a, Set<String> comprados) {
  if (comprados.contains(a.id)) return true;
  if (a.desbloquea != null && desbloqueados.value.contains(a.desbloquea)) {
    return true;
  }
  if (a.paquete != null) {
    for (final p in kPaquetes) {
      if (p.id == a.paquete) return Coleccion.completo(p);
    }
  }
  return false;
}

const _categorias = ['Todo', 'Marcos', 'Fondos', 'Stickers', 'Avatares'];

// ============================================================================
class TiendaScreen extends StatefulWidget {
  const TiendaScreen({super.key});
  @override
  State<TiendaScreen> createState() => _TiendaScreenState();
}

class _TiendaScreenState extends State<TiendaScreen> {
  int _cat = 0;

  List<Articulo> get _visibles {
    // "Todo" sigue el orden de las pestañas: marcos, fondos, stickers, avatares.
    if (_cat == 0) {
      return [
        for (final tipo in TipoArticulo.values)
          ..._catalogo.where((a) => a.tipo == tipo),
      ];
    }
    final t = TipoArticulo.values[_cat - 1];
    return _catalogo.where((a) => a.tipo == t).toList();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    final ancho = MediaQuery.of(context).size.width;
    final cardW = (ancho - 24 - 12) / 2;
    final temporada = _catalogo
        .where((a) => a.etiqueta == 'Temporada')
        .toList();

    return Scaffold(
      backgroundColor: C.mint,
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(bottom: pad.bottom + 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _encabezado(pad.top),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _BannerPlus(onTap: () => mostrarPlus(context)),
                ),
                const SizedBox(height: 14),
                _categoriasBarra(),
                const SizedBox(height: 14),
                if (_cat == 0 && temporada.isNotEmpty) ...[
                  _tituloSeccion('Temporada de Navidad'),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 196,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      scrollDirection: Axis.horizontal,
                      itemCount: temporada.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => _TarjetaArticulo(
                        articulo: temporada[i],
                        ancho: cardW,
                        onTap: () => _abrir(temporada[i]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _tituloSeccion('Todo el catálogo'),
                  const SizedBox(height: 8),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final a in _visibles)
                        _TarjetaArticulo(
                          articulo: a,
                          ancho: cardW,
                          onTap: () => _abrir(a),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: pad.bottom + 14,
            child: const SviajeNavbar(selected: 2),
          ),
        ],
      ),
    );
  }

  Widget _encabezado(double top) => Container(
    padding: EdgeInsets.fromLTRB(22, top + 14, 16, 18),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tienda', style: title(28, C.blue)),
              const SizedBox(height: 2),
              Text('Personaliza tu viaje', style: body(15)),
            ],
          ),
        ),
        // Saldo (toca el "+" para recargar monedas de prueba)
        ValueListenableBuilder<int>(
          valueListenable: monedas,
          builder: (_, m, _) => GestureDetector(
            onTap: () => Sesion.recargarPrueba(100),
            child: Container(
              height: 36,
              padding: const EdgeInsets.fromLTRB(10, 0, 6, 0),
              decoration: BoxDecoration(
                color: C.mint,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: C.lime),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    size: 20,
                    color: Color(0xFFF2B01E),
                  ),
                  const SizedBox(width: 6),
                  Text('$m', style: title(15)),
                  const SizedBox(width: 6),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: C.blue,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add, size: 16, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _categoriasBarra() => SizedBox(
    height: 34,
    child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      scrollDirection: Axis.horizontal,
      itemCount: _categorias.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) => GestureDetector(
        onTap: () => setState(() => _cat = i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: i == _cat ? C.blue : Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _categorias[i],
            style: body(15, i == _cat ? Colors.white : C.blue),
          ),
        ),
      ),
    ),
  );

  Widget _tituloSeccion(String t) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Text(t, style: title(16)),
  );

  void _abrir(Articulo a) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _HojaArticulo(articulo: a),
    );
  }
}

// ------------------------------------------------------------ banner Plus
class _BannerPlus extends StatelessWidget {
  const _BannerPlus({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E56CD), Color(0xFF3F7BEA)],
        ),
        boxShadow: [
          BoxShadow(
            color: C.lime.withValues(alpha: 0.6),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ValueListenableBuilder<bool>(
        valueListenable: esPlus,
        builder: (_, plus, _) => Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: C.lime,
                        size: 22,
                      ),
                      const SizedBox(width: 6),
                      Text('SViaje Plus', style: title(18, Colors.white)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    plus ? 'Eres Miembro Plus. ¡Gracias por apoyar a SViaje!' : 'Sin anuncios, XP doble los fines de semana, más cofres y skins exclusivas.',
                    style: body(13, Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: C.lime,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(plus ? 'Ver' : r'$3.99/mes', style: body(14, C.dark)),
            ),
          ],
        ),
      ),
    ),
  );
}

// -------------------------------------------------------- tarjeta artículo
class _TarjetaArticulo extends StatelessWidget {
  const _TarjetaArticulo({
    required this.articulo,
    required this.ancho,
    required this.onTap,
  });
  final Articulo articulo;
  final double ancho;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = articulo;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: ancho,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: ancho * 0.62,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: VistaArticulo(articulo: a),
                  ),
                  if (a.etiqueta != null)
                    Positioned(left: 6, top: 6, child: _Etiqueta(a.etiqueta!)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                a.nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: title(13),
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
              child: _estado(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _estado() {
    final a = articulo;
    return ValueListenableBuilder<Set<String>>(
      valueListenable: poseidos,
      builder: (_, tengo, _) {
        if (_loTengo(a, tengo)) {
          return Row(
            children: [
              const Icon(Icons.check_circle_rounded, size: 16, color: C.blue),
              const SizedBox(width: 4),
              Text('Tuyo', style: body(13, C.blue)),
            ],
          );
        }
        if (a.logro != null) {
          return Row(
            children: [
              const Icon(Icons.lock_outline, size: 16, color: C.dark),
              const SizedBox(width: 4),
              Text('Se gana', style: body(13)),
            ],
          );
        }
        if (a.soloPlus) {
          return Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                size: 16,
                color: C.blue,
              ),
              const SizedBox(width: 4),
              Text('Solo Plus', style: body(13, C.blue)),
            ],
          );
        }
        return Row(
          children: [
            const Icon(
              Icons.monetization_on_rounded,
              size: 17,
              color: Color(0xFFF2B01E),
            ),
            const SizedBox(width: 4),
            Text('${a.precio}', style: body(14)),
          ],
        );
      },
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) {
    final plus = texto == 'Plus';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: plus ? C.blue : C.lime,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(texto, style: body(10.5, plus ? Colors.white : C.dark)),
    );
  }
}

/// Vista previa de un artículo (la usan la tarjeta y la hoja de compra).
class VistaArticulo extends StatelessWidget {
  const VistaArticulo({super.key, required this.articulo});
  final Articulo articulo;

  @override
  Widget build(BuildContext context) {
    final a = articulo;
    final fondo = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: a.colores,
        ),
      ),
    );

    switch (a.tipo) {
      case TipoArticulo.fondo:
        return Stack(
          fit: StackFit.expand,
          children: [
            fondo,
            if (a.imagen != null)
              Image.asset(
                'assets/images/${a.imagen}',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              )
            else
              Center(child: Icon(a.icono, size: 38, color: Colors.white)),
          ],
        );
      case TipoArticulo.marco:
        return Stack(
          fit: StackFit.expand,
          children: [
            fondo,
            LayoutBuilder(
              builder: (_, c) {
                final d =
                    (c.maxHeight < c.maxWidth ? c.maxHeight : c.maxWidth) * 0.8;
                return Center(
                  child: SizedBox(
                    width: d,
                    height: d,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: d * 0.86,
                          height: d * 0.86,
                          child: ClipOval(child: img(kAvatares.first.archivo)),
                        ),
                        if (a.imagen != null)
                          Image.asset(
                            'assets/images/${a.imagen}',
                            width: d,
                            height: d,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      case TipoArticulo.avatar:
        return Stack(
          fit: StackFit.expand,
          children: [
            fondo,
            Center(
              child: a.imagen != null
                  ? LayoutBuilder(
                      builder: (_, c) {
                        final d =
                            (c.maxHeight < c.maxWidth
                                ? c.maxHeight
                                : c.maxWidth) *
                            0.78;
                        return SizedBox(
                          width: d,
                          height: d,
                          child: ClipOval(child: img(a.imagen!)),
                        );
                      },
                    )
                  : Icon(a.icono, size: 54, color: Colors.white),
            ),
          ],
        );
      case TipoArticulo.sticker:
        final paq = a.paquete == null
            ? null
            : kPaquetes.where((p) => p.id == a.paquete).firstOrNull;
        if (paq != null) {
          // Paquete: se ven sus stickers de verdad.
          return Stack(
            fit: StackFit.expand,
            children: [
              fondo,
              LayoutBuilder(
                builder: (_, c) {
                  final lado = (c.maxHeight < c.maxWidth
                      ? c.maxHeight
                      : c.maxWidth);
                  final cuantos = c.maxWidth > 250 ? 6 : 4;
                  final d = lado * (cuantos == 6 ? 0.42 : 0.40);
                  return Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final s in paq.stickers.take(cuantos))
                          SizedBox(
                            width: d,
                            height: d,
                            child: Image.asset(
                              'assets/images/${s.archivo}',
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.emoji_emotions_rounded,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          );
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            fondo,
            Center(
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Icon(a.icono, size: 36, color: C.dark),
              ),
            ),
          ],
        );
    }
  }
}

// ----------------------------------------------------------- hoja de compra
class _HojaArticulo extends StatelessWidget {
  const _HojaArticulo({required this.articulo});
  final Articulo articulo;

  @override
  Widget build(BuildContext context) {
    final a = articulo;
    final pad = MediaQuery.of(context).padding;
    return Container(
      padding: EdgeInsets.fromLTRB(18, 10, 18, pad.bottom + 18),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Asa(),
          const SizedBox(height: 14),
          SizedBox(
            height: 180,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: VistaArticulo(articulo: a),
            ),
          ),
          const SizedBox(height: 14),
          Text(a.nombre, style: title(19)),
          const SizedBox(height: 6),
          Text(a.descripcion, textAlign: TextAlign.center, style: body(14)),
          const SizedBox(height: 16),
          ValueListenableBuilder<Set<String>>(
            valueListenable: poseidos,
            builder: (_, tengo, _) => _accion(context, _loTengo(a, tengo)),
          ),
        ],
      ),
    );
  }

  Widget _accion(BuildContext context, bool loTengo) {
    final a = articulo;
    if (loTengo) {
      return Text(
        'Ya lo tienes. Equípalo desde tu perfil.',
        style: body(14, C.blue),
      );
    }
    if (a.logro != null) {
      return Column(
        children: [
          const Icon(Icons.lock_outline, color: C.dark),
          const SizedBox(height: 4),
          Text(a.logro!, textAlign: TextAlign.center, style: body(14)),
        ],
      );
    }
    if (a.soloPlus) {
      return ValueListenableBuilder<bool>(
        valueListenable: esPlus,
        builder: (_, plus, _) => plus
            ? pillButton(
                'Conseguir gratis',
                () {
                  if (!Sesion.requiereCuenta(context, 'conseguir artículos')) {
                    return;
                  }
                  _comprar(context, a);
                },
                w: 250,
                h: 42,
              )
            : pillButton(
                'Hazte Plus para tenerlo',
                () {
                  Navigator.of(context).pop();
                  mostrarPlus(context);
                },
                w: 250,
                h: 42,
              ),
      );
    }
    return pillButton(
      'Comprar · ${a.precio} monedas',
      () {
        if (!Sesion.requiereCuenta(context, 'comprar en la tienda')) return;
        if (monedas.value < a.precio) {
          final faltan = a.precio - monedas.value;
          _aviso(context, 'Te faltan $faltan monedas', tipo: TipoToast.info);
          return;
        }
        _comprar(context, a);
      },
      w: 250,
      h: 42,
    );
  }

  /// El servidor cobra y entrega; la app solo muestra el resultado.
  Future<void> _comprar(BuildContext context, Articulo a) async {
    try {
      await Sesion.comprar(a.id);
      if (!context.mounted) return;
      _aviso(context, '¡Conseguiste ${a.nombre}!');
      Navigator.of(context).pop();
    } on ApiError catch (e) {
      if (!context.mounted) return;
      _aviso(context, e.mensaje, tipo: TipoToast.info);
    }
  }
}

void _aviso(
  BuildContext context,
  String t, {
  TipoToast tipo = TipoToast.exito,
}) => Toast.mostrar(context, t, tipo: tipo);

class _Asa extends StatelessWidget {
  const _Asa();
  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 4,
    decoration: BoxDecoration(
      color: Colors.black26,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}

// ------------------------------------------------------------- hoja Plus
/// Abre la hoja de SViaje Plus (también se puede llamar desde otras pantallas).
void mostrarPlus(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _HojaPlus(),
  );
}

class _HojaPlus extends StatelessWidget {
  const _HojaPlus();

  static const _beneficios = [
    'Navega sin anuncios',
    'Registra lugares nuevos en el mapa',
    'Ruleta SVUELTA: 15 % de premio raro (en vez de 10 %)',
    'Un giro extra cada semana',
    'XP multiplicada los fines de semana',
    'Más cofres sorpresa y mejores recompensas',
    'Stickers, marcos y skins exclusivos cada mes',
    'Versión especial de SViajito',
    'Insignia “Miembro Plus”',
    'Acceso anticipado a los Puntos Misteriosos nuevos',
  ];

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    final alto = MediaQuery.of(context).size.height * 0.82;
    return Container(
      height: alto,
      padding: EdgeInsets.fromLTRB(20, 10, 20, pad.bottom + 18),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const _Asa(),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                color: C.blue,
                size: 28,
              ),
              const SizedBox(width: 8),
              Text('SViaje Plus', style: title(24, C.blue)),
            ],
          ),
          const SizedBox(height: 4),
          Text(r'$3.99 al mes · cancela cuando quieras', style: body(14)),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: [
                for (final b in _beneficios)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          margin: const EdgeInsets.only(top: 1),
                          decoration: const BoxDecoration(
                            color: C.lime,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check,
                            size: 15,
                            color: C.dark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(b, style: body(15))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<bool>(
            valueListenable: esPlus,
            builder: (_, plus, _) => plus
                ? Text('Ya eres Miembro Plus ✓', style: title(16, C.blue))
                : pillButton(
                    r'Suscribirme · $3.99/mes',
                    () {
                      if (!Sesion.requiereCuenta(context, 'hacerte Plus')) {
                        return;
                      }
                      esPlus.value = true; // prototipo: aquí irá el pago real
                      _aviso(context, '¡Ahora eres Miembro Plus!');
                      Navigator.of(context).pop();
                    },
                    w: 270,
                    h: 44,
                  ),
          ),
        ],
      ),
    );
  }
}
