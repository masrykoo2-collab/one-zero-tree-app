import 'package:flutter/widgets.dart';

abstract final class AppConfig {
  static const String appName = 'One Zero Three';
  static const Locale defaultLocale = Locale('ar');
  static const List<Locale> supportedLocales = [Locale('ar'), Locale('en')];

  /// Store WhatsApp (same number as the website).
  static const String whatsappNumber = String.fromEnvironment(
    'WHATSAPP_NUMBER',
    defaultValue: '201094885643',
  );

  /// Same Supabase project as the website (one catalog, one dashboard).
  /// The publishable key is public by design; RLS is the protection.
  static const String supabaseUrl = 'https://qevayiwzcplronhtmuhx.supabase.co';
  static const String supabasePublishableKey =
      'sb_publishable_jH1WrVZvVaNFIJGCMC7q6A_JEHo8NWb';

  static const String websiteBaseUrl = 'https://wan-zero-three.vercel.app';

  /// Deep link for Google sign-in. Must also be added to Supabase Auth
  /// redirect URLs for the main project.
  static const String authRedirectUrl = 'com.onezerothree.app://login-callback';

  static const int shippingFeeEgp = 75;
  static const int freeShippingFromEgp = 3000;

  static String absoluteImageUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    return '$websiteBaseUrl$url';
  }
}
