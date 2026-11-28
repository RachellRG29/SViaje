import 'package:flutter/material.dart';

import 'tema/app_theme.dart';
import 'pantallas/splash/splash.dart';
import 'pantallas/onboarding/onboarding_screen.dart';
import 'pantallas/home/home.dart';
import 'pantallas/auth/auth.dart';

void main() => runApp(const SViajeApp());

class SViajeApp extends StatelessWidget {
  const SViajeApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SViaje',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'SulphurPoint',
      colorScheme: ColorScheme.fromSeed(seedColor: C.blue),
      scaffoldBackgroundColor: Colors.white,
      useMaterial3: true,
    ),
    initialRoute: '/',
    routes: {
      '/': (_) => const SplashScreen(),
      '/onboarding': (_) => const OnboardingScreen(),
      '/home': (_) => const HomeScreen(),
      '/aviso': (_) => const AvisoScreen(),
      '/register': (_) => const RegisterScreen(),
      '/login': (_) => const LoginScreen(),
    },
  );
}
