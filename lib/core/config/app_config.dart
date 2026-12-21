import 'package:flutter/widgets.dart';

abstract final class AppConfig {
  static const String appName = 'One Zero Three';
  static const Locale defaultLocale = Locale('ar');
  static const List<Locale> supportedLocales = [Locale('ar'), Locale('en')];
  static const String whatsappNumber = String.fromEnvironment(
    'WHATSAPP_NUMBER',
  );
}
