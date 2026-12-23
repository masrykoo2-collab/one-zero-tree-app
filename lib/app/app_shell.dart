import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/localization/app_strings.dart';
import '../core/services/whatsapp_service.dart';
import '../features/cart/application/cart_provider.dart';
import '../features/categories/presentation/widgets/category_picker_sheet.dart';
import '../shared/widgets/app_bottom_navigation.dart';
import '../shared/widgets/store_top_bar.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _categoryPickerOpen = false;

  @override
  Widget build(BuildContext context) {
    final activeIndex = _categoryPickerOpen
        ? 1
        : switch (widget.navigationShell.currentIndex) {
            0 => 0,
            1 => 1,
            2 => 3,
            _ => 4,
          };

    // Top store bar on every shell page (incl. account); bottom Dock
    // hidden on the account branch (index 3).
    final showBottomBar = widget.navigationShell.currentIndex != 3;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const StoreTopBar(),
            Expanded(child: widget.navigationShell),
          ],
        ),
      ),
      bottomNavigationBar: !showBottomBar
          ? null
          : AppBottomNavigation(
              selectedIndex: activeIndex,
              cartCount: ref.watch(cartCountProvider),
              onSelected: (index) {
                if (index == 2) {
                  _openWhatsApp(context);
                  return;
                }
                if (index == 1) {
                  _openCategoryPicker(context);
                  return;
                }
                final branchIndex = switch (index) {
                  0 => 0,
                  3 => 2,
                  _ => 3,
                };
                widget.navigationShell.goBranch(
                  branchIndex,
                  initialLocation:
                      branchIndex == widget.navigationShell.currentIndex,
                );
              },
            ),
    );
  }

  Future<void> _openCategoryPicker(BuildContext context) async {
    setState(() => _categoryPickerOpen = true);
    try {
      final categoryId = await showCategoryPickerSheet(context);
      if (!mounted || categoryId == null) return;
      this.context.push('/categories/$categoryId/products');
    } finally {
      if (mounted) setState(() => _categoryPickerOpen = false);
    }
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
