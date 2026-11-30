/// Rutas relativas a assets/images/. Si cambias un nombre de archivo,
/// solo lo cambias aquí.
class A {
  // Fondos
  static const splash = 'bg-splash.png';
  static const login = 'bg-login-sviaje.png';
  static const register = 'bg-register-sviaje.png';
  static const aviso = 'bg-elsalvador.png';

  // Fondos de pasto detrás de los cofres
  static const pastoInvitado = 'bg-pasto-invitado.png';
  static const pastoRegistrado = 'bg-pasto-registrado.png';

  // Fondo del ranking (cueva)
  static const rankingBg = 'bg-ranking.png';

  // Aureola/corona del 1.er lugar en el ranking
  static const nivelRanking = 'nivel-ranking.png';

  // Círculo de nivel del perfil (sin texto)
  static const nivelPerfil = 'nivel-perfil.png';

  // Logo animado del splash (Lottie). Ruta completa de asset.
  static const splashLottie = 'assets/video/animacion-sviaje-v1json.json';

  // Logos SVG (rutas completas de asset)
  static const logoOficial = 'assets/images/logo/logo-oficial.svg';
  static const logoMinimalista = 'assets/images/logo/logo-minimalista.svg';

  // Íconos Phosphor (duotone) — navbar y perfil
  static const iconCasa = 'assets/images/icons/house-simple-duotone.svg';
  static const iconRanking = 'assets/images/icons/ranking-duotone.svg';
  static const iconTienda = 'assets/images/icons/storefront-duotone.svg';
  static const iconLapiz = 'assets/images/icons/pencil-line-duotone.svg';

  // Avatar (por ahora solo el de invitado)
  static const avatar = 'avatares/t-invitado.png';

  // Tarjetas del onboarding
  static const onb1 = 'tarjetas/bg1.png';
  static const onb2 = 'tarjetas/bg2.png';
  static const onb3 = 'tarjetas/bg3.png';

  /// Cofres: tipo = invitado | comun | pcomun | raro | especial | legendario | ethereal
  /// estado: 0 cerrado, 1 abierto vacío, 2 abierto con monedas, 3 abierto con monedas y mapa.
  static String cofre(String tipo, int estado) => 'cofres/c-$tipo-$estado.png';
}
