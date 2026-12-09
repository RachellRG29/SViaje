import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../tema/app_theme.dart';
import '../tema/app_assets.dart';
import '../tema/estado.dart';
import '../pantallas/home/home.dart';
import '../pantallas/perfil/perfil.dart';
import '../pantallas/ranking/ranking.dart';
import '../pantallas/tienda/tienda.dart';
import 'app_widgets.dart';
import 'toast.dart';

/// Separación extra bajo la barra (súbela si te queda muy pegada abajo).
const double kSubirNavbar = 4;

/// Barra de navegación flotante de SViaje (Mapa, Ranking, Tienda, Perfil).
/// [selected]: 0 mapa, 1 ranking, 2 tienda, 3 perfil. El elegido se muestra
/// como píldora lima con su nombre.
class SviajeNavbar extends StatelessWidget {
  const SviajeNavbar({super.key, required this.selected});
  final int selected;

  /// Navega a la pestaña [i] con la MISMA animación (fundido) para todas.
  /// [actual] es la pestaña desde la que se navega (-1 si no es ninguna).
  static void irA(BuildContext context, int i, int actual) {
    if (i == actual) return;
    if (i >= 0 && i <= 3) {
      final Widget pagina = i == 0
          ? const HomeScreen()
          : i == 1
          ? const RankingScreen()
          : i == 2
          ? const TiendaScreen()
          : const PerfilScreen();
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          settings: RouteSettings(
            name: ['/home', '/ranking', '/tienda', '/perfil'][i],
          ),
          transitionDuration: const Duration(milliseconds: 280),
          reverseTransitionDuration: const Duration(milliseconds: 280),
          pageBuilder: (_, _, _) => pagina,
          transitionsBuilder: (_, a, _, child) => FadeTransition(
            opacity: CurvedAnimation(parent: a, curve: Curves.easeInOut),
            child: child,
          ),
        ),
        (_) => false,
      );
    } else {
      Toast.mostrar(context, 'Próximamente');
    }
  }

  Widget _icono(String asset, double size) => SvgPicture.asset(
    asset,
    width: size,
    height: size,
    colorFilter: const ColorFilter.mode(C.dark, BlendMode.srcIn),
  );

  Widget _item(
    BuildContext context,
    int i, {
    required Widget icono,
    required String etiqueta,
  }) {
    final sel = i == selected;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => irA(context, i, selected),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        height: 44,
        width: sel ? null : 44,
        padding: EdgeInsets.symmetric(horizontal: sel ? 14 : 0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: C.lime,
          borderRadius: BorderRadius.circular(30),
        ),
        child: sel
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icono,
                  const SizedBox(width: 8),
                  Text(etiqueta, style: body(16)),
                ],
              )
            : icono,
      ),
    );
  }

  Widget _avatar(double size) => ValueListenableBuilder<AvatarInfo>(
    valueListenable: avatarSel,
    builder: (_, a, _) => Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(1.5),
      decoration: const BoxDecoration(color: C.mint, shape: BoxShape.circle),
      child: ClipOval(child: img(a.archivo)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: kSubirNavbar),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: C.dark,
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _item(
                context,
                0,
                icono: _icono(A.iconCasa, 24),
                etiqueta: 'Mapa',
              ),
              const SizedBox(width: 12),
              _item(
                context,
                1,
                icono: _icono(A.iconRanking, 24),
                etiqueta: 'Ranking',
              ),
              const SizedBox(width: 12),
              _item(
                context,
                2,
                icono: _icono(A.iconTienda, 24),
                etiqueta: 'Tienda',
              ),
              const SizedBox(width: 12),
              _item(
                context,
                3,
                icono: _avatar(selected == 3 ? 30 : 40),
                etiqueta: 'Perfil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
