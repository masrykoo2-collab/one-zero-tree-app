import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../core/services/whatsapp_service.dart';
import '../../features/cart/application/cart_provider.dart';
import '../../features/categories/presentation/widgets/category_picker_sheet.dart';
import 'app_bottom_navigation.dart';
import 'store_top_bar.dart';

/// Wrapper for pages pushed outside the main shell. The top store bar is
/// always present; the bottom Dock only on browsing pages
/// ([showBottomBar]), never on product/account/checkout-type pages.
class BrowseScaffold extends ConsumerStatefulWidget {
  const BrowseScaffold({
    required this.child,
    this.showBottomBar = true,
    this.selectedIndex = -1,
    super.key,
  });

  final Widget child;
  final bool showBottomBar;
  final int selectedIndex;

  @override
  ConsumerState<BrowseScaffold> createState() => _BrowseScaffoldState();
}

class _BrowseScaffoldState extends ConsumerState<BrowseScaffold> {
  bool _categoryPickerOpen = false;

  @override
  Widget build(BuildContext context) {
    // أثناء الكتابة الكيبورد بياخد مساحة كبيرة، فالدوک يختفي
    // عشان الحقل اللي بيكتب فيه يفضل باين.
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardOpen = keyboardHeight > 0;
    final showBottomBar = widget.showBottomBar && !keyboardOpen;
    return Scaffold(
      // الصفحات اللي جوه عندها Scaffold داخلي بيصغّر نفسه مع
      // الكيبورد؛ لو الخارجي صغّر كمان، الكيبورد بيتحسب مرتين
      // والمساحة الباينة بتختفي وبيطلع overflow (اسكرين آيفون
      // أحمد 2026-12-24). الدوك بيختفي أثناء الكتابة أصلًا.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // مع الكيبورد الشريط العلوي بياكل من مساحة النموذج.
            if (!keyboardOpen) const StoreTopBar(),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                removeBottom: showBottomBar,
                // الـScaffold الخارجي بيخفي viewInsets عن جسمه،
                // فنرجعها للصفحة الداخلية عشان الـScaffold بتاعها
                // يصغّر مرة واحدة وزرار التأكيد يطلع فوق الكيبورد.
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    viewInsets: EdgeInsets.only(bottom: keyboardHeight),
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: showBottomBar
          ? AppBottomNavigation(
              selectedIndex: _categoryPickerOpen ? 1 : widget.selectedIndex,
              cartCount: ref.watch(cartCountProvider),
              onSelected: _onSelected,
            )
          : null,
    );
  }

  void _onSelected(int index) {
    switch (index) {
      case 0:
        context.go('/home');
      case 1:
        _openCategoryPicker();
      case 2:
        _openWhatsApp();
      case 3:
        context.go('/cart');
      default:
        context.go('/account');
    }
  }

  Future<void> _openCategoryPicker() async {
    setState(() => _categoryPickerOpen = true);
    try {
      final categoryId = await showCategoryPickerSheet(context);
      if (!mounted || categoryId == null) return;
      context.push('/categories/$categoryId/products');
    } finally {
      if (mounted) setState(() => _categoryPickerOpen = false);
    }
  }

  Future<void> _openWhatsApp() async {
    final strings = AppStrings.of(context);
    if (!WhatsAppService.isConfigured) {
      _showMessage(strings.whatsappNotConfigured);
      return;
    }
    try {
      await WhatsAppService.open();
    } on PlatformException {
      if (mounted) _showMessage(strings.errorTitle);
    } on StateError {
      if (mounted) _showMessage(strings.errorTitle);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
