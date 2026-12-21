import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/localization/app_strings.dart';
import '../core/services/whatsapp_service.dart';
import '../features/cart/application/cart_provider.dart';
import '../shared/widgets/app_bottom_navigation.dart';

class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeIndex = switch (navigationShell.currentIndex) {
      0 => 0,
      1 => 1,
      2 => 3,
      _ => 4,
    };

    return Scaffold(
      body: SafeArea(child: navigationShell),
      bottomNavigationBar: AppBottomNavigation(
        selectedIndex: activeIndex,
        cartCount: ref.watch(cartCountProvider),
        onSelected: (index) {
          if (index == 2) {
            _openWhatsApp(context);
            return;
          }
          final branchIndex = switch (index) {
            0 => 0,
            1 => 1,
            3 => 2,
            _ => 3,
          };
          navigationShell.goBranch(
            branchIndex,
            initialLocation: branchIndex == navigationShell.currentIndex,
          );
        },
      ),
    );
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    final strings = AppStrings.of(context);
    if (!WhatsAppService.isConfigured) {
      _showMessage(context, strings.whatsappNotConfigured);
      return;
    }

    try {
      await WhatsAppService.open();
      if (!context.mounted) return;
    } on PlatformException {
      if (!context.mounted) return;
      _showMessage(context, strings.errorTitle);
    } on StateError {
      if (!context.mounted) return;
      _showMessage(context, strings.errorTitle);
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
