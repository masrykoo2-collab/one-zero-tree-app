import 'package:material_ui/material_ui.dart';

abstract final class AppRadii {
  static const double small = 8;
  static const double button = 12;
  static const double input = 12;
  static const double card = 16;
  static const double pill = 999;

  static const BorderRadius cardBorderRadius = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius buttonBorderRadius = BorderRadius.all(
    Radius.circular(button),
  );
  static const BorderRadius inputBorderRadius = BorderRadius.all(
    Radius.circular(input),
  );
  static const BorderRadius pillBorderRadius = BorderRadius.all(
    Radius.circular(pill),
  );
}

typedef AppRadius = AppRadii;
