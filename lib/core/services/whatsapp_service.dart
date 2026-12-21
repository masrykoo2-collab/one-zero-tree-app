import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';

abstract final class WhatsAppService {
  static String get _number =>
      AppConfig.whatsappNumber.replaceAll(RegExp(r'\D'), '');

  static bool get isConfigured => _number.isNotEmpty;

  static Future<void> open({String? message}) async {
    if (!isConfigured) {
      throw StateError('Store WhatsApp number is not configured.');
    }

    final uri = Uri.parse('https://wa.me/$_number')
        .replace(queryParameters: message == null ? null : {'text': message});
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      throw StateError('Unable to open the WhatsApp link: $uri');
    }
  }
}
