import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../servicios/api.dart' show ApiError;
import '../../servicios/mapa_servicios.dart';
import '../../servicios/sesion.dart';
import '../../servicios/ubicacion.dart';
import '../../tema/app_assets.dart';
import '../../tema/app_theme.dart';
import '../../tema/estado.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/sviaje_navbar.dart';
import '../../widgets/toast.dart';
import 'cofres_mapa.dart';
import 'ficha_lugar.dart';
import 'home_extras.dart';

/// Pasos del reto de un cofre.
///   none      -> sin tarjeta
///   offer     -> "Cofre sorpresa" con [Aceptar reto]
///   challenge -> caminando hacia el cofre
///   arrived   -> llegó: [Recoger mapa]
///   reward    -> cofre abierto con mapa
enum Stage { none, offer, challenge, arrived, reward }

/// false (normal): hay que caminar hasta el cofre o el destino; el botón solo
/// muestra cuántos metros faltan. Para probar en casa sin moverte:
///   flutter run ... --dart-define=MODO_PRUEBA=true
const bool kModoPrueba = bool.fromEnvironment('MODO_PRUEBA');

/// A cuántos metros del cofre se considera "llegaste".
const double kRadioLlegada = 40;

/// A cuántos metros del destino de SViajito se considera "llegamos".
const double kRadioSViajito = 120;

// Tipo de cofre: lo decide el servidor según nivel y plan (Sesion.tipoCofre).
//   Invitado: 'invitado' · Registrado: comun / pcomun / raro
//   Plus: además especial / legendario / ethereal

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _mapa = MapController();
  final _buscarCtrl = TextEditingController();
  final _foco = FocusNode();
  Timer? _debounce;
  StreamSubscription<LatLng>? _gps;

  // Ubicación del usuario
  LatLng _yo = kSanSalvador;
  bool _tengoGps = false;

  // Cofres
  List<Cofre> _cofres = [];
  final Set<int> _abiertos = {};
  Cofre? _cofre;
  Stage _stage = Stage.none;
  List<LatLng> _caminoCofre = [];

  // Búsqueda y ficha
  int _chip = -1;
  List<Lugar> _resultados = [];
  bool _buscando = false;
  String? _errorBusqueda;
  Lugar? _lugar;
  Lugar? _secreto;

  // Ruta
  Ruta? _ruta;
  Modo _modo = Modo.caminar;
  bool _calculando = false;
  bool _navegando = false;
  int _paso = 1; // próxima maniobra a ejecutar

  // Reto de SViajito: él te guía hasta el destino del año
  bool _conSViajito = false;
  String? _tipoRecompensa; // tipo de cofre que regala SViajito

  late final AnimationController _compass = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat(reverse: true);

  static const _chips = [
    'Naturaleza',
    'Playa',
    'Gastronomía',
    'Explorar',
    'Cultura',
  ];
  static const _consultas = [
    'parque nacional',
    'playa',
    'restaurante',
    'mirador',
    'museo',
  ];

  @override
  void initState() {
    super.initState();
    _iniciarUbicacion();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _gps?.cancel();
    _compass.dispose();
    _buscarCtrl.dispose();
    _foco.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- ubicación
  Future<void> _iniciarUbicacion() async {
    final p = await Ubicacion.actual();
    if (!mounted) return;
    setState(() {
      if (p != null) {
        _yo = p;
        _tengoGps = true;
      }
      _cofres = generarCofres(_yo);
      _cofre = _masCercano();
      _stage = Stage.offer;
    });
    _moverMapa(_yo, 15.5);
    if (p != null) {
      _gps = Ubicacion.seguir().listen(_alMover, onError: (_) {});
    } else {
      Toast.mostrar(
        context,
        'Activa tu ubicación para ver cofres y rutas cerca de ti',
        duracion: const Duration(seconds: 4),
      );
    }
  }

  void _moverMapa(LatLng p, double zoom) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        _mapa.move(p, zoom);
      } catch (_) {}
    });
  }

  Cofre? _masCercano() {
    final libres = _cofres.where((c) => !_abiertos.contains(c.id)).toList();
    if (libres.isEmpty) return null;
    libres.sort(
      (a, b) => metrosEntre(_yo, a.punto).compareTo(metrosEntre(_yo, b.punto)),
    );
    return libres.first;
  }

  void _alMover(LatLng p) {
    if (!mounted) return;
    setState(() => _yo = p);

    // Navegación: seguir al usuario y avanzar de paso.
    if (_navegando && _ruta != null) {
      try {
        _mapa.move(p, _mapa.camera.zoom);
      } catch (_) {}
      final pasos = _ruta!.pasos;
      if (_paso < pasos.length &&
          metrosEntre(p, pasos[_paso].punto) <
              (_ruta!.modo == Modo.auto ? 35 : 20)) {
        setState(() => _paso++);
      }
      if (_conSViajito) {
        if (metrosEntre(p, _destinoSViajito.punto) < kRadioSViajito) {
          _llegoSViajito();
        }
      } else if (_lugar != null && metrosEntre(p, _lugar!.punto) < 30) {
        Toast.mostrar(
          context,
          '¡Llegaste a ${_lugar!.nombre}!',
          tipo: TipoToast.exito,
        );
        _salirDeRuta();
      }
    }

    // Reto del cofre: ¿ya llegó?
    if (_stage == Stage.challenge &&
        _cofre != null &&
        metrosEntre(p, _cofre!.punto) <= kRadioLlegada) {
      setState(() => _stage = Stage.arrived);
    }
  }

  // ----------------------------------------------------------------- cofres
  void _tocarCofre(Cofre c) {
    FocusScope.of(context).unfocus();
    setState(() {
      _lugar = null;
      _ruta = null;
      _navegando = false;
      _conSViajito = false;
      _cofre = c;
      _caminoCofre = [];
      _stage = Stage.offer;
    });
  }

  Future<void> _aceptarReto() async {
    final c = _cofre;
    if (c == null) return;
    setState(() {
      _stage = Stage.challenge;
      _caminoCofre = [_yo, c.punto];
    });
    try {
      final r = await Ruteador.calcular(_yo, c.punto, Modo.caminar);
      if (mounted && _cofre == c && _stage == Stage.challenge) {
        setState(() => _caminoCofre = r.puntos);
      }
    } catch (_) {
      // se queda la línea recta
    }
  }

  Future<void> _cerrarCofre() async {
    final enReto = _stage == Stage.challenge || _stage == Stage.arrived;
    final si = await confirmar(
      context,
      titulo: enReto ? '¿Salir del reto?' : '¿No quieres este reto?',
      texto: enReto
          ? 'Dejarás de ir hacia el cofre. Podrás volver a tocarlo en el mapa cuando quieras.'
          : 'El cofre seguirá en el mapa por si cambias de idea.',
      si: 'Sí, cerrar',
      no: 'Seguir',
    );
    if (!si || !mounted) return;
    setState(() {
      _stage = Stage.none;
      _caminoCofre = [];
    });
  }

  void _botonDistancia() {
    final c = _cofre;
    if (c == null) return;
    final d = metrosEntre(_yo, c.punto);
    if (d <= kRadioLlegada || kModoPrueba) {
      setState(() => _stage = Stage.arrived);
    } else {
      Toast.mostrar(
        context,
        'Aún estás a ${formatoDistancia(d)} del cofre. ¡Camina hacia él!',
      );
    }
  }

  /// Último paso: el cofre se abre, desaparece del mapa y la tarjeta se cierra.
  bool _reclamando = false;

  Future<void> _reclamar() async {
    if (_reclamando) return;
    final c = _cofre;
    final deSViajito = _tipoRecompensa != null;
    if (Sesion.esInvitado) {
      // El invitado no se lleva la recompensa: se le invita a registrarse.
      if (c != null) _abiertos.add(c.id);
      setState(() {
        _stage = Stage.none;
        _caminoCofre = [];
        _cofre = null;
        _tipoRecompensa = null;
      });
      if (mounted) Navigator.pushNamed(context, '/aviso');
      return;
    }
    _reclamando = true;
    try {
      // El servidor decide el premio, la XP y las monedas.
      final r = await Sesion.abrirCofre(deSViajito ? 'sviajito' : 'mapa');
      if (!mounted) return;
      if (c != null) _abiertos.add(c.id);
      setState(() {
        _stage = Stage.none;
        _caminoCofre = [];
        _cofre = null;
        _tipoRecompensa = null;
      });
      final extra = [
        '+${r.xp} XP',
        if (r.premio != null) 'Desbloqueaste: ${r.premio}',
        if (r.subioNivel) '¡Subiste de nivel!',
      ].join(' · ');
      Toast.mostrar(
        context,
        '¡Mapa guardado! $extra',
        tipo: TipoToast.exito,
        duracion: const Duration(seconds: 4),
      );
      await _revelarSecreto();
    } on ApiError catch (e) {
      // No se pierde el cofre: sigue en pantalla para volver a intentar.
      if (mounted) Toast.mostrar(context, e.mensaje, tipo: TipoToast.error);
    } finally {
      _reclamando = false;
    }
  }

  /// El mapa secreto revela un lugar cercano (cuando se conecte el servidor,
  /// este lugar vendrá de la base de datos).
  Future<void> _revelarSecreto() async {
    const q = ['restaurante', 'parque', 'mirador', 'museo', 'cafetería'];
    try {
      final r = await Buscador.buscar(
        q[math.Random().nextInt(q.length)],
        cerca: _yo,
      );
      if (!mounted || r.isEmpty) return;
      final lejos = r.where((l) => metrosEntre(_yo, l.punto) > 300).toList();
      final l = lejos.isNotEmpty ? lejos.first : r.first;
      setState(() {
        _secreto = l;
        _lugar = l;
      });
      _moverMapa(l.punto, 15.5);
    } catch (_) {}
  }

  // --------------------------------------------------------------- búsqueda
  void _alEscribir(String t) {
    _debounce?.cancel();
    setState(() => _chip = -1);
    if (t.trim().length < 2) {
      setState(() {
        _resultados = [];
        _errorBusqueda = null;
        _buscando = false;
      });
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 450),
      () => _buscar(t.trim()),
    );
  }

  Future<void> _buscar(
    String q, {
    bool desdeChip = false,
    bool completa = false,
  }) async {
    if (q.isEmpty) return;
    setState(() {
      _buscando = true;
      _errorBusqueda = null;
    });
    try {
      final r = await Buscador.buscar(
        q,
        cerca: _yo,
        autocompletar: !desdeChip,
        incluirGoogle: completa,
      );
      if (!mounted) return;
      if (!desdeChip && _buscarCtrl.text.trim() != q) {
        return; // ya escribió otra cosa
      }
      setState(() {
        _resultados = r;
        _buscando = false;
        _errorBusqueda = r.isEmpty ? 'No encontramos "$q"' : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _buscando = false;
        _resultados = [];
        _errorBusqueda = 'No pudimos buscar. Revisa tu internet.';
      });
    }
  }

  void _tocarChip(int k) {
    FocusScope.of(context).unfocus();
    _debounce?.cancel();
    _buscarCtrl.clear();
    setState(() => _chip = _chip == k ? -1 : k);
    if (_chip == -1) {
      setState(() => _resultados = []);
      return;
    }
    _buscar(_consultas[k], desdeChip: true);
  }

  void _limpiarBusqueda() {
    _debounce?.cancel();
    _buscarCtrl.clear();
    setState(() {
      _resultados = [];
      _errorBusqueda = null;
      _buscando = false;
      _chip = -1;
    });
  }

  void _elegirLugar(Lugar l) {
    FocusScope.of(context).unfocus();
    setState(() {
      _resultados = [];
      _errorBusqueda = null;
      _lugar = l;
      _secreto = _secreto?.id == l.id ? _secreto : null;
      _ruta = null;
      _navegando = false;
      _conSViajito = false;
    });
    _moverMapa(l.punto, 16);
  }

  void _cerrarFicha() => setState(() {
    _lugar = null;
    _secreto = null;
    _conSViajito = false;
  });

  // ------------------------------------------------------------------- ruta
  Future<void> _comoLlegar() async {
    final l = _lugar;
    if (l == null) return;
    setState(() {
      _calculando = true;
      _ruta = null;
      _navegando = false;
    });
    try {
      final r = await Ruteador.calcular(_yo, l.punto, _modo);
      if (!mounted) return;
      setState(() {
        _ruta = r;
        _calculando = false;
        _paso = r.pasos.length > 1 ? 1 : 0;
      });
      try {
        _mapa.fitCamera(
          CameraFit.coordinates(
            coordinates: r.puntos,
            padding: const EdgeInsets.fromLTRB(50, 240, 50, 330),
            maxZoom: 17,
          ),
        );
      } catch (_) {}
    } catch (_) {
      if (!mounted) return;
      setState(() => _calculando = false);
      Toast.mostrar(
        context,
        'No pudimos calcular la ruta. Revisa tu internet.',
        tipo: TipoToast.error,
      );
    }
  }

  void _cambiarModo(Modo m) {
    if (m == _modo) return;
    setState(() => _modo = m);
    _comoLlegar();
  }

  void _iniciarNavegacion() {
    if (_ruta == null) return;
    if (!_tengoGps) {
      Toast.mostrar(
        context,
        'Activa tu ubicación para recibir indicaciones paso a paso',
      );
    }
    setState(() {
      _navegando = true;
      _paso = _ruta!.pasos.length > 1 ? 1 : 0;
    });
    _moverMapa(_yo, 17.5);
  }

  void _salirDeRuta() => setState(() {
    _ruta = null;
    _navegando = false;
    _calculando = false;
    if (_conSViajito) {
      // Salir de la ruta cancela el reto de SViajito.
      _conSViajito = false;
      _lugar = null;
    }
  });

  // ---------------------------------------------------------------- SViajito
  /// Destino del reto del año: Volcán de Izalco (Cerro Verde).
  static final Lugar _destinoSViajito = Lugar(
    id: 'sviajito-izalco',
    nombre: 'Volcán de Izalco',
    direccion: 'Parque Nacional Cerro Verde, Izalco',
    ciudad: 'Izalco',
    tipo: 'Volcán',
    icono: Icons.terrain_rounded,
    punto: const LatLng(13.8140, -89.6330),
  );

  /// La persona aceptó el reto: SViajito aparece en el mapa y arma la ruta.
  void _aceptarSViajito() {
    FocusScope.of(context).unfocus();
    _debounce?.cancel();
    setState(() {
      _stage = Stage.none;
      _cofre = null;
      _caminoCofre = [];
      _resultados = [];
      _errorBusqueda = null;
      _secreto = null;
      _conSViajito = true;
      _lugar = _destinoSViajito;
      _modo = Modo.auto;
      _navegando = false;
    });
    Toast.mostrar(
      context,
      '¡SViajito te acompaña! Elige cómo ir y toca Iniciar.',
      tipo: TipoToast.exito,
    );
    _comoLlegar();
  }

  String _mensajeSViajito() {
    final d = metrosEntre(_yo, _destinoSViajito.punto);
    if (!_navegando) {
      return '¡Hoy vamos al Volcán de Izalco! Elige cómo ir y toca Iniciar: yo voy contigo.';
    }
    if (d < 1000) {
      return '¡Ya casi! Estamos a ${formatoDistancia(d)} de la cima.';
    }
    return 'Voy delante de ti. Nos faltan ${formatoDistancia(d)}; sigue las indicaciones.';
  }

  bool _llegando = false;

  /// Llegaron al destino: el servidor sortea el cofre de SViajito
  /// (común, poco común o raro) y solo lo da una vez al año.
  Future<void> _llegoSViajito() async {
    if (_llegando) return;
    _llegando = true;
    try {
      final tipo = await Sesion.llegadaSViajito();
      if (!mounted) return;
      setState(() {
        _ruta = null;
        _navegando = false;
        _calculando = false;
        _conSViajito = false;
        _lugar = null;
        _tipoRecompensa = tipo;
        _cofre = Cofre(-1, _destinoSViajito.punto);
        _stage = Stage.reward;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.status != 0) {
        // Ya lo reclamó este año (u otro error del servidor): termina el reto.
        setState(() {
          _ruta = null;
          _navegando = false;
          _calculando = false;
          _conSViajito = false;
          _lugar = null;
        });
      }
      Toast.mostrar(context, e.mensaje, tipo: TipoToast.error);
    } finally {
      _llegando = false;
    }
  }

  /// SViajito va ~150 m por delante de ti sobre la ruta (null si no hay ruta).
  LatLng? _puntoSViajito() {
    final r = _ruta;
    if (!_conSViajito || r == null || r.puntos.length < 2) return null;
    final pts = r.puntos;
    var i = 0;
    var mejor = double.infinity;
    for (var k = 0; k < pts.length; k++) {
      final dy = pts[k].latitude - _yo.latitude;
      final dx = (pts[k].longitude - _yo.longitude) * 0.97;
      final d = dx * dx + dy * dy;
      if (d < mejor) {
        mejor = d;
        i = k;
      }
    }
    var acum = 0.0;
    while (i < pts.length - 1 && acum < 150) {
      acum += metrosEntre(pts[i], pts[i + 1]);
      i++;
    }
    return pts[i];
  }

  void _centrar() => _moverMapa(_yo, 16);

  // ------------------------------------------------------------------ build
  double _altoHeader(double top) => top + (Sesion.esRegistrado ? 138 : 108);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final pad = mq.padding;
    final alto = _altoHeader(pad.top);
    final hayFicha = _lugar != null;
    final hayRuta = _ruta != null || _calculando;
    final mostrarBusqueda =
        _resultados.isNotEmpty || _buscando || _errorBusqueda != null;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          _mapaWidget(),
          // Cabecera + chips
          Positioned(left: 0, right: 0, top: 0, child: _header(pad.top)),
          if (!hayRuta && !mostrarBusqueda)
            Positioned(left: 0, right: 0, top: alto + 8, child: _chipsBarra()),
          // Resultados de búsqueda
          if (mostrarBusqueda)
            Positioned(
              left: 12,
              right: 12,
              top: alto + 8,
              child: _panelResultados(mq.size.height * 0.4),
            ),
          // Indicación de navegación
          if (_navegando && _ruta != null && _paso < _ruta!.pasos.length)
            Positioned(
              left: 12,
              right: 12,
              top: alto + 8,
              child: BannerIndicacion(
                paso: _ruta!.pasos[_paso],
                metros: metrosEntre(_yo, _ruta!.pasos[_paso].punto),
              ),
            ),
          // Evento de SViajito
          if (!hayRuta && !mostrarBusqueda && !hayFicha)
            Positioned(
              left: 12,
              top: alto + 46,
              child: EventoSViajitoPill(onAceptar: _aceptarSViajito),
            ),
          // Atajos (SViajito, misión, descuentos, intercambio, mi ubicación)
          if (!mostrarBusqueda && !_navegando)
            Positioned(
              right: 12,
              top: alto + 46,
              child: BotonesRapidosHome(onUbicacion: _centrar),
            ),
          // Panel inferior: ruta > ficha > cofre
          if (hayRuta && _lugar != null)
            Positioned(
              left: 14,
              right: 14,
              bottom: pad.bottom + 100,
              child: PanelRuta(
                lugar: _lugar!,
                ruta: _ruta,
                modo: _modo,
                navegando: _navegando,
                calculando: _calculando,
                onModo: _cambiarModo,
                onIniciar: _iniciarNavegacion,
                onSalir: _salirDeRuta,
                mensajeSViajito: _conSViajito ? _mensajeSViajito() : null,
                onSimularLlegada: _conSViajito && kModoPrueba
                    ? _llegoSViajito
                    : null,
              ),
            )
          else if (hayFicha)
            Positioned.fill(
              child: FichaLugar(
                key: ValueKey(_lugar!.id),
                lugar: _lugar!,
                distancia: metrosEntre(_yo, _lugar!.punto),
                secreto: _secreto?.id == _lugar!.id,
                onCerrar: _cerrarFicha,
                onComoLlegar: _comoLlegar,
              ),
            )
          else if (_stage != Stage.none && _cofre != null)
            Positioned(
              left: 14,
              right: 14,
              bottom: pad.bottom + 100,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (w, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.08),
                      end: Offset.zero,
                    ).animate(a),
                    child: w,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey('$_stage-${_cofre!.id}'),
                  child: _panelCofre(),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: pad.bottom + 14,
            child: const SviajeNavbar(selected: 0),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------- mapa
  Widget _mapaWidget() {
    final tipo = Sesion.tipoCofre;
    final sv = _puntoSViajito();
    return FlutterMap(
      mapController: _mapa,
      options: MapOptions(
        initialCenter: _yo,
        initialZoom: 15.5,
        onTap: (_, _) {
          FocusScope.of(context).unfocus();
          if (_resultados.isNotEmpty) setState(() => _resultados = []);
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.sviaje.app',
        ),
        PolylineLayer(
          polylines: [
            if (_caminoCofre.length > 1 && _ruta == null)
              Polyline(
                points: _caminoCofre,
                color: const Color(0xFF8E5CC9),
                strokeWidth: 5,
              ),
            if (_ruta != null)
              Polyline(
                points: _ruta!.puntos,
                color: C.blue,
                strokeWidth: 6,
                borderColor: Colors.white,
                borderStrokeWidth: 2,
              ),
          ],
        ),
        MarkerLayer(
          markers: [
            // Cofres sin abrir
            for (final c in _cofres)
              if (!_abiertos.contains(c.id))
                Marker(
                  point: c.punto,
                  width: 54,
                  height: 54,
                  child: GestureDetector(
                    onTap: () => _tocarCofre(c),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _cofre?.id == c.id && _stage != Stage.none
                              ? C.blue
                              : C.lime,
                          width: 2.5,
                        ),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 6),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/${A.cofre(tipo, 0)}',
                        fit: BoxFit.contain,
                        cacheWidth: 120,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.inventory_2_rounded,
                          color: C.dark,
                        ),
                      ),
                    ),
                  ),
                ),
            // Lugar secreto
            if (_secreto != null)
              Marker(
                point: _secreto!.punto,
                width: 46,
                height: 46,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.purple.shade200,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withValues(alpha: 0.4),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.card_giftcard, color: Colors.white),
                ),
              ),
            // Lugar elegido
            if (_lugar != null && _secreto?.id != _lugar!.id)
              Marker(
                point: _lugar!.punto,
                width: 48,
                height: 48,
                alignment: Alignment.topCenter,
                child: const Icon(
                  Icons.location_on,
                  size: 48,
                  color: Color(0xFFE5483B),
                ),
              ),
            // SViajito, guiándote
            if (sv != null)
              Marker(
                point: sv,
                width: 70,
                height: 70,
                child: const _MarcadorSViajito(),
              ),
            // Tú
            Marker(
              point: _yo,
              width: 30,
              height: 30,
              child: Container(
                decoration: BoxDecoration(
                  color: C.blue,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3.5),
                  boxShadow: [
                    BoxShadow(
                      color: C.blue.withValues(alpha: 0.45),
                      blurRadius: 12,
                      spreadRadius: 3,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // -------------------------------------------------------------- cabecera
  Widget _header(double top) => Container(
    padding: EdgeInsets.fromLTRB(20, top + 4, 20, 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.12),
          blurRadius: 12,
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
                '¿A dónde vamos, ${Sesion.primerNombre}?',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: title(18),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 46,
              height: 46,
              padding: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: C.blue, width: 2),
              ),
              child: ValueListenableBuilder<AvatarInfo>(
                valueListenable: avatarSel,
                builder: (_, a, _) => ClipOval(child: img(a.archivo)),
              ),
            ),
          ],
        ),
        if (Sesion.esRegistrado) ...[
          const SizedBox(height: 8),
          const _FilaNivel(),
        ],
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: TextField(
            controller: _buscarCtrl,
            focusNode: _foco,
            style: body(14),
            textInputAction: TextInputAction.search,
            onChanged: _alEscribir,
            onSubmitted: (t) {
              _debounce?.cancel();
              // Al pulsar "buscar" se hace la búsqueda completa.
              _buscar(t.trim(), completa: true);
            },
            decoration: InputDecoration(
              hintText: '¿Qué lugar quieres descubrir?',
              hintStyle: body(14),
              isDense: true,
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _buscarCtrl,
                builder: (_, v, _) => v.text.isEmpty
                    ? const Icon(Icons.search, color: C.dark, size: 20)
                    : GestureDetector(
                        onTap: _limpiarBusqueda,
                        child: const Icon(
                          Icons.close_rounded,
                          color: C.dark,
                          size: 20,
                        ),
                      ),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 18),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: const BorderSide(color: C.dark),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: const BorderSide(color: C.blue, width: 1.5),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _chipsBarra() => SizedBox(
    height: 26,
    child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      scrollDirection: Axis.horizontal,
      itemCount: _chips.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, k) => GestureDetector(
        onTap: () => _tocarChip(k),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: C.mint,
            border: k == _chip ? Border.all(color: C.blue, width: 1.2) : null,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(_chips[k], style: body(12)),
        ),
      ),
    ),
  );

  Widget _panelResultados(double maxAlto) => Material(
    color: Colors.white,
    elevation: 6,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxAlto),
      child: _buscando
          ? const Padding(
              padding: EdgeInsets.all(22),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: C.blue,
                  ),
                ),
              ),
            )
          : _resultados.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                _errorBusqueda ?? '',
                textAlign: TextAlign.center,
                style: body(14),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 6),
              shrinkWrap: true,
              itemCount: _resultados.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: C.lime.withValues(alpha: 0.7)),
              itemBuilder: (_, i) {
                final l = _resultados[i];
                return InkWell(
                  onTap: () => _elegirLugar(l),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: C.mint,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(l.icono, size: 20, color: C.blue),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: title(14),
                              ),
                              Text(
                                '${l.tipo} · ${l.ciudad ?? l.direccion}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: body(12),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatoDistancia(metrosEntre(_yo, l.punto)),
                          style: body(12, C.blue),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    ),
  );

  // --------------------------------------------------------- tarjetas cofre
  Widget _panelCofre() {
    final c = _cofre!;
    final d = metrosEntre(_yo, c.punto);
    switch (_stage) {
      case Stage.offer:
        return _card(
          estado: 0,
          tag: 'Cofre sorpresa',
          badge: 'a ${formatoDistancia(d)}',
          text: 'Completa el reto y recibe tu mapa secreto de un sitio que pocos locales conocen.',
          button: 'Aceptar reto',
          onTap: _aceptarReto,
          onCerrar: _cerrarCofre,
        );
      case Stage.challenge:
        return _challenge(formatoDistancia(d), _botonDistancia);
      case Stage.arrived:
        return _challenge(
          'Recoger mapa',
          () => setState(() => _stage = Stage.reward),
          arrived: true,
        );
      case Stage.reward:
        if (_tipoRecompensa != null) {
          return _card(
            estado: 3,
            tag: 'Regalo de SViajito',
            tipoCofre: _tipoRecompensa,
            text:
                '¡Lo logramos juntos! SViajito te regala un cofre ${nombreCofre(_tipoRecompensa!)} con un mapa secreto. Ábrelo y sigue explorando.',
            footer: '¡Gracias por venir!',
            button: 'Exploremos',
            onTap: _reclamar,
          );
        }
        return _card(
          estado: 3,
          tag: 'Tu primer mapa',
          text: 'Enhorabuena has conseguido tu primer mapa, ahora revísalo y descubre más sitios turísticos de nuestro hermoso país.',
          footer: 'Nos vemos pronto!',
          button: 'Exploremos',
          onTap: _reclamar,
        );
      case Stage.none:
        return const SizedBox.shrink();
    }
  }

  BoxDecoration get _panelDeco => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(28),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.14),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ],
  );

  Widget _botonX(VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 6),
        ],
      ),
      child: const Icon(Icons.close_rounded, size: 18, color: C.dark),
    ),
  );

  Widget _card({
    required int estado,
    required String tag,
    String? badge,
    required String text,
    String? footer,
    required String button,
    required VoidCallback onTap,
    VoidCallback? onCerrar,
    String? tipoCofre,
  }) {
    final abierto = estado == 3;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _panelDeco,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: abierto ? 130 : 112,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: img(
                      Sesion.esInvitado ? A.pastoInvitado : A.pastoRegistrado,
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: abierto ? -22 : 0,
                  bottom: 0,
                  child: img(
                    A.cofre(tipoCofre ?? Sesion.tipoCofre, estado),
                    fit: BoxFit.contain,
                  ),
                ),
                Positioned(left: 0, bottom: 0, child: _etiqueta(tag)),
                if (badge != null)
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: C.lime,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(badge, style: body(13, C.blue)),
                    ),
                  ),
                if (onCerrar != null)
                  Positioned(right: 6, top: 6, child: _botonX(onCerrar)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
            child: Text(text, style: body(13)),
          ),
          if (footer == null)
            pillButton(button, onTap, w: 200, h: 34)
          else
            Row(
              children: [
                Expanded(child: Text(footer, style: body(12))),
                pillButton(button, onTap, w: 150, h: 34),
              ],
            ),
        ],
      ),
    );
  }

  /// Pestaña blanca pegada abajo a la izquierda de la imagen.
  Widget _etiqueta(String t) => Container(
    padding: const EdgeInsets.fromLTRB(4, 6, 14, 2),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.only(topRight: Radius.circular(18)),
    ),
    child: Text(t, style: title(17)),
  );

  Widget _challenge(
    String btn,
    VoidCallback onTap, {
    bool arrived = false,
  }) => Stack(
    clipBehavior: Clip.none,
    alignment: Alignment.topCenter,
    children: [
      Container(
        margin: const EdgeInsets.only(top: 28),
        padding: const EdgeInsets.fromLTRB(16, 34, 16, 14),
        decoration: _panelDeco,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(arrived ? '¡Llegaste!' : 'Tu primer reto', style: title(17)),
            const SizedBox(height: 8),
            Text(
              arrived ? 'Estás junto al cofre. Recoge tu primer mapa secreto.' : 'Dirígete hacia el cofre que te indica el mapa. Al estar cerca aparecerá tu primer mapa secreto.',
              textAlign: TextAlign.center,
              style: body(12.5),
            ),
            const SizedBox(height: 12),
            pillButton(btn, onTap, w: 200, h: 34),
          ],
        ),
      ),
      Positioned(right: 8, top: 36, child: _botonX(_cerrarCofre)),
      // Brújula en un círculo blanco que sobresale por arriba
      Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.redAccent.withValues(alpha: 0.35),
              blurRadius: 14,
            ),
          ],
        ),
        child: AnimatedBuilder(
          animation: _compass,
          builder: (_, _) => Transform.rotate(
            angle: arrived ? 0 : math.sin(_compass.value * math.pi) * .8,
            child: const Icon(
              Icons.explore_outlined,
              size: 34,
              color: Colors.redAccent,
            ),
          ),
        ),
      ),
    ],
  );
}

/// "Nivel 20 ▬▬▬▬▬▬ 340/500" (solo usuarios registrados).
class _FilaNivel extends StatelessWidget {
  const _FilaNivel();
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Usuario?>(
    valueListenable: Sesion.usuario,
    builder: (_, u, _) {
      if (u == null) return const SizedBox.shrink();
      final f = u.xpSiguiente <= 0
          ? 0.0
          : (u.xp / u.xpSiguiente).clamp(0.0, 1.0);
      return Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: BoxDecoration(
              color: C.lime,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('Nivel ${u.nivel}', style: body(13)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: f,
                minHeight: 6,
                backgroundColor: C.dark,
                color: C.blue,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text('${u.xp}/${u.xpSiguiente}', style: body(13)),
        ],
      );
    },
  );
}

/// SViajito sobre el mapa: carita azul con brillo y su nombre.
class _MarcadorSViajito extends StatelessWidget {
  const _MarcadorSViajito();
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: C.mint,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(
              color: C.lime.withValues(alpha: 0.9),
              blurRadius: 14,
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipOval(
          child: Image.asset(
            kSViajitoCabeza,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(
              Icons.smart_toy_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ),
      const SizedBox(height: 2),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(
          color: C.dark,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text('SViajito', style: body(11, Colors.white)),
      ),
    ],
  );
}
