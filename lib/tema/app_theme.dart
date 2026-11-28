import 'package:flutter/material.dart';

class C {
  static const mint = Color(0xFFE6F6EB);
  static const blue = Color(0xFF1E56CD);
  static const lime = Color(0xFFCFE1A2);
  static const dark = Color(0xFF211D1E);
}

/// Títulos: McLaren
TextStyle title([double s = 20, Color c = C.dark]) =>
    TextStyle(fontFamily: 'McLaren', fontSize: s, color: c);

/// Textos: Sulphur Point
TextStyle body([double s = 14, Color c = C.dark]) =>
    TextStyle(fontFamily: 'SulphurPoint', fontSize: s, color: c);
