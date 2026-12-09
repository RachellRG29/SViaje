import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng, Distance;

import '../../tema/app_theme.dart';

/// Un cofre sorpresa en el mapa.
class Cofre {
  const Cofre(this.id, this.punto);
  final int id;
  final LatLng punto;
}

/// Reparte [n] cofres alrededor de [centro]: unos cerca y otros más lejos,
/// en distintas direcciones, para que el turista salga a explorar.
List<Cofre> generarCofres(LatLng centro, {int n = 5, math.Random? azar}) {
  final r = azar ?? math.Random();
  const base = [250.0, 450.0, 700.0, 1100.0, 1800.0]; // metros
  const calc = Distance();
  final primero = r.nextDouble() * 360; // dirección inicial al azar
  return [
    for (var i = 0; i < n; i++)
      Cofre(
        i,
        calc.offset(
          centro,
          base[i % base.length] * (0.85 + r.nextDouble() * 0.3),
          (primero + i * (360 / n) + r.nextDouble() * 30 - 15) % 360,
        ),
      ),
  ];
}

/// Diálogo de confirmación con el estilo de la app.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String texto,
  String si = 'Sí, cerrar',
  String no = 'Seguir',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text(titulo, textAlign: TextAlign.center, style: title(17)),
      content: Text(texto, textAlign: TextAlign.center, style: body(14)),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(no, style: body(15, C.blue)),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(si, style: body(15, const Color(0xFFE5483B))),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Probabilidades (en %) del cofre que regala SViajito. Son un poco mejores
/// que las de un cofre normal, pero el común sigue pudiendo salir.
const Map<String, int> kPesosSViajito = {'comun': 40, 'pcomun': 38, 'raro': 22};

/// Sortea el cofre de SViajito. Si la persona es Plus y le toca un tipo
/// premium ([premiumTipo]), ese tipo también entra al sorteo (12 %).
String cofreConSViajito({String? premiumTipo, math.Random? azar}) {
  final r = azar ?? math.Random();
  final pesos = <String, int>{...kPesosSViajito};
  if (premiumTipo != null && premiumTipo.isNotEmpty) pesos[premiumTipo] = 12;
  final total = pesos.values.fold<int>(0, (a, b) => a + b);
  var n = r.nextInt(total);
  for (final e in pesos.entries) {
    if (n < e.value) return e.key;
    n -= e.value;
  }
  return 'comun';
}

/// Nombre legible del tipo de cofre.
String nombreCofre(String tipo) => switch (tipo) {
  'comun' => 'común',
  'pcomun' => 'poco común',
  'raro' => 'raro',
  'especial' => 'especial',
  'legendario' => 'legendario',
  'ethereal' => 'ethereal',
  _ => tipo,
};
