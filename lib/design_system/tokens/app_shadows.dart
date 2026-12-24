import 'package:material_ui/material_ui.dart';

abstract final class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x080F172A), blurRadius: 12, offset: Offset(0, 3)),
  ];

  /// Soft, wide shadow under glass surfaces (faint brand-teal tint).
  static const List<BoxShadow> glass = [
    BoxShadow(color: Color(0x0F0F766E), blurRadius: 30, offset: Offset(0, 10)),
    BoxShadow(color: Color(0x060F172A), blurRadius: 8, offset: Offset(0, 2)),
  ];
}
