import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'features/notifications/notification_service.dart';
import 'features/products/application/catalog_providers.dart';
import 'features/products/data/repositories/supabase_catalog_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );

  final container = ProviderContainer();
  // اعرض Splash والواجهة فورًا، وحمّل الكتالوج الكبير بالتوازي
  // بدل ما فتح التطبيق يستنى كل جداول Supabase قبل أول فريم.
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const OneZeroThreeApp(),
    ),
  );
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  unawaited(_loadCatalog(container));
}

Future<void> _loadCatalog(ProviderContainer container) async {
  container.read(catalogLoadingProvider.notifier).state = true;
  try {
    container.read(catalogStateProvider.notifier).state =
        await loadCatalogFromSupabase(Supabase.instance.client)
            .timeout(const Duration(seconds: 30));
  } catch (error) {
    container.read(catalogStateProvider.notifier).state = CatalogData.empty(
      loadError: '$error',
    );
  } finally {
    container.read(catalogLoadingProvider.notifier).state = false;
  }
}
