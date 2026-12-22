import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'features/products/application/catalog_providers.dart';
import 'features/products/data/repositories/supabase_catalog_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  CatalogData catalog = const CatalogData.empty();
  try {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
    catalog = await loadCatalogFromSupabase(Supabase.instance.client)
        .timeout(const Duration(seconds: 30));
  } catch (error) {
    catalog = CatalogData.empty(loadError: '$error');
  }

  runApp(
    ProviderScope(
      overrides: [catalogDataProvider.overrideWithValue(catalog)],
      child: const OneZeroThreeApp(),
    ),
  );
}
