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
  DateTime? _lastBackPress;
  final List<int> _tabHistory = [];
  bool _goingBack = false;

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIndex = oldWidget.navigationShell.currentIndex;
    if (_goingBack) {
      _goingBack = false;
      return;
    }
    if (oldIndex != widget.navigationShell.currentIndex &&
        (_tabHistory.isEmpty || _tabHistory.last != oldIndex)) {
      _tabHistory.add(oldIndex);
    }
  }

  // Ahmed's rule: back goes one step back to the previous tab; the app
  // exits only with two back presses in a row while on home.
  void _onBackPressed() {
    if (widget.navigationShell.currentIndex != 0) {
      _lastBackPress = null;
      _goingBack = true;
      widget.navigationShell.goBranch(
        _tabHistory.isNotEmpty ? _tabHistory.removeLast() : 0,
      );
      return;
    }
    final now = DateTime.now();
    final last = _lastBackPress;
    if (last == null || now.difference(last) > const Duration(seconds: 2)) {
      _lastBackPress = now;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('دوس تاني للخروج'),
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }
    _lastBackPress = null;
    SystemNavigator.pop();
  }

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

    // Top store bar and bottom Dock on every shell page, account too.
    // Dock hides while typing so the focused field stays visible.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _onBackPressed();
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const StoreTopBar(),
              Expanded(child: widget.navigationShell),
            ],
          ),
        ),
        bottomNavigationBar: keyboardOpen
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
