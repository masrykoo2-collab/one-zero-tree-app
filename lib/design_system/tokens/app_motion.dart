import 'package:material_ui/material_ui.dart';

abstract final class AppMotion {
  static const Duration press = Duration(milliseconds: 100);
  static const Duration sectionEntry = Duration(milliseconds: 220);
  static const Duration carousel = Duration(milliseconds: 240);
  static const Duration stagger = Duration(milliseconds: 34);
  static const Curve standardCurve = Curves.easeOutCubic;
  static const double pressScale = 0.985;
}
