import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:async';
import 'dart:convert';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../features/account/application/account_models.dart';
import '../../../../features/account/application/auth_service.dart';
import '../../../../features/account/data/egypt_locations.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/cart/application/cart_provider.dart';
import '../../../../features/cart/domain/entities/cart_line.dart';
import '../../../../features/cart/presentation/pages/cart_screen.dart'
    show moneyText;
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/responsive_content.dart';
import '../../../../features/wallet/application/wallet_service.dart';
import '../../../../features/wallet/presentation/wallet_widgets.dart';
import '../../application/order_draft_provider.dart';
import '../../data/repositories/supabase_order_recorder.dart';
import '../../domain/entities/order_draft.dart';
import '../../domain/entities/order_receipt.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  bool _saving = false;

  /// العنوان الافتراضي المحفوظ للعميل المسجل (لو موجود): بيعبّي
  /// الحقول نفسها عشان يقدر يراجعه ويعدّله للطلب ده. التعديل هنا
  /// ما بيغيّرش الافتراضي المحفوظ إلا لو اختار الحفظ صراحةً.
  CustomerAddress? _savedAddress;
  String? _governorate;
  String? _area;
  bool _saveAsDefault = false;
  bool _userEditedAddress = false;

  /// محفظة العميل المسجل: الرصيد بيتحمل مرة عند فتح الشاشة،
  /// واختيار الخصم ما يظهرش إلا لو الرصيد أكبر من صفر.
  int _walletBalance = 0;
  bool _useWallet = false;
  final _walletAttemptKeys = WalletAttemptKeyTracker();

  @override
  void initState() {
    super.initState();
    unawaited(_loadSavedAddress());
    unawaited(_loadWallet());
  }

  Future<void> _loadWallet() async {
    if (AuthService.currentUser == null) return;
    final snapshot = await ref.read(walletServiceProvider).fetchWallet();
    if (!mounted) return;
    setState(() {
      _walletBalance = snapshot.isAvailable ? snapshot.balanceEgp : 0;
      if (_walletBalance <= 0) _useWallet = false;
    });
  }

  Future<void> _loadSavedAddress() async {
    final user = AuthService.currentUser;
    if (user == null) return;
    final addresses = await AuthService.fetchAddresses();
    if (!mounted) return;
    if (addresses.isNotEmpty) {
      final saved = addresses.firstWhere(
        (address) => address.isDefault,
        orElse: () => addresses.first,
      );
      setState(() {
        _savedAddress = saved;
        // لو العميل بدأ يكتب قبل ما العنوان يوصل، ما نمسحش كتابته.
        if (!_userEditedAddress) _applyAddress(saved);
      });
      return;
    }

    // مسجل من غير عنوان محفوظ: نعبّي الاسم والتليفون والمحافظة
    // والمنطقة من حسابه (user_metadata، وprofiles احتياطيًا).
    final meta = user.userMetadata ?? const <String, dynamic>{};
    String metaText(String key) => (meta[key] as String?)?.trim() ?? '';
    var name = metaText('full_name');
    if (name.isEmpty) name = metaText('name');
    var phone = metaText('phone');
    var governorate = metaText('governorate');
    var area = metaText('area');
    if (name.isEmpty || phone.isEmpty || governorate.isEmpty || area.isEmpty) {
      final profile = await AuthService.fetchProfile(user.id);
      if (!mounted) return;
      String profileText(String key) =>
          (profile?[key] as String?)?.trim() ?? '';
      if (name.isEmpty) name = profileText('full_name');
      if (phone.isEmpty) phone = profileText('phone');
      if (governorate.isEmpty) governorate = profileText('governorate');
      if (area.isEmpty) area = profileText('area');
    }
    if (_userEditedAddress) return;
    setState(() {
      if (name.isNotEmpty) _nameController.text = name;
      if (phone.isNotEmpty) _phoneController.text = phone;
      _applyLocation(governorate, area);
    });
  }

  void _applyLocation(String governorate, String area) {
    if (!EgyptLocations.names.contains(governorate)) {
      _governorate = null;
      _area = null;
      return;
    }
    _governorate = governorate;
    _area = EgyptLocations.areasOf(governorate).contains(area) ? area : null;
  }

  void _applyAddress(CustomerAddress address) {
    _nameController.text = address.fullName;
    _phoneController.text = address.phone;
    _addressController.text = address.addressLine1;
    _applyLocation(address.governorate, address.city);
    _saveAsDefault = false;
  }

  bool get _isUsingSavedAddress {
    final saved = _savedAddress;
    if (saved == null) return false;
    return _nameController.text.trim() == saved.fullName &&
        _phoneController.text.trim() == saved.phone &&
        _governorate == saved.governorate &&
        _area == saved.city &&
        _addressController.text.trim() == saved.addressLine1;
  }

  /// العلامة المميزة المحفوظة بتفضل مع الطلب بس لو العنوان نفسه
  /// ما اتغيرش؛ لو غيّر المحافظة/المنطقة/التفاصيل ما بنلزقهاش
  /// في عنوان جديد ممكن ما تنطبقش عليه.
  String get _landmarkForOrder =>
      _isUsingSavedAddress ? (_savedAddress?.landmark ?? '') : '';

  void _markAddressEdited() => _userEditedAddress = true;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final lines = ref.watch(cartProvider);
    final subtotal = ref.watch(cartTotalProvider);
    // الشحن RN Express بيظهر ويتحدث فور اختيار المحافظة والمنطقة،
    // ومفيش شحن مجاني مهما كان الإجمالي. قبل اكتمال الاختيار أو
    // لو المحافظة لسه مفيش سعر مؤكد ليها، الإجمالي المعروض قبل
    // الشحن ومفيش سعر مخترع.
    final shippingQuote = AppConfig.shippingQuoteFor(
      governorate: _governorate,
      area: _area,
    );
    final shippingUnavailable =
        _governorate != null && _area != null && shippingQuote == null;
    final shipping = shippingQuote?.feeEgp ?? 0;
    final grandTotal = subtotal + shipping;
    final isSignedIn = AuthService.currentUser != null;
    final walletDiscount = _useWallet && shippingQuote != null
        ? expectedWalletDiscount(
            balanceEgp: _walletBalance,
            grandTotalEgp: grandTotal,
          )
        : 0;

    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    // وضع مضغوط مع الكيبورد: مسافات وحقول أصغر عشان يبان
    // الحقل واللي حواليه، مش الحقل والكيبورد بس (سامسونج أحمد).
    final gap = keyboardOpen ? AppSpacing.xSmall : AppSpacing.small;
    final cardPadding = keyboardOpen ? AppSpacing.small : AppSpacing.medium;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // مع الكيبورد: نخفي عنوان الصفحة عشان النموذج يفضل
            // باين حوالين الحقل من غير تكبير أو إخفاء باقي البيانات.
            if (!keyboardOpen)
              AppHeader(
                title: strings.checkoutTitle,
                showBack: true,
                onBack: () => context.pop(),
              ),
            Expanded(
              child: lines.isEmpty
                  ? EmptyState(
                      title: strings.emptyCartTitle,
                      message: strings.emptyCartBody,
                      actionLabel: strings.browseProducts,
                      onAction: () => context.go('/home'),
                    )
                  : ResponsiveContent(
                      maxWidth: 760,
                      padding: EdgeInsets.zero,
                      child: Form(
                        key: _formKey,
                        child: ListView(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.medium,
                            keyboardOpen ? 0 : AppSpacing.xSmall,
                            AppSpacing.medium,
                            keyboardOpen ? AppSpacing.xSmall : AppSpacing.large,
                          ),
                          children: [
                            Card(
                              child: Padding(
                                padding: EdgeInsets.all(cardPadding),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      strings.contactDetails,
                                      style: keyboardOpen
                                          ? Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                          : Theme.of(context)
                                                .textTheme
                                                .titleLarge,
                                    ),
                                    SizedBox(height: gap),
                                    if (_isUsingSavedAddress) ...[
                                      Container(
                                        padding: const EdgeInsets.all(
                                          AppSpacing.small,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(
                                            alpha: 0.04,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: AppColors.primary.withValues(
                                              alpha: 0.45,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Icon(
                                              Icons.location_on_outlined,
                                              color: AppColors.primary,
                                              size: 22,
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.xSmall,
                                            ),
                                            Expanded(
                                              child: Text(
                                                strings.isArabic
                                                    ? 'العنوان الافتراضي معبّى من إعدادات حسابك، وتقدر تعدّله للطلب ده.'
                                                    : 'Your default address is filled in from your account settings, and you can edit it for this order.',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyMedium,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(height: gap),
                                    ],
                                    _buildField(
                                      label: strings.fullName,
                                      controller: _nameController,
                                      validator: (value) =>
                                          value == null || value.trim().isEmpty
                                          ? strings.requiredField
                                          : null,
                                      textInputAction: TextInputAction.next,
                                      onChanged: (_) =>
                                          setState(_markAddressEdited),
                                    ),
                                    SizedBox(height: gap),
                                    _buildField(
                                      label: strings.phoneNumber,
                                      controller: _phoneController,
                                      keyboardType: TextInputType.phone,
                                      validator: _validatePhone,
                                      textInputAction: TextInputAction.next,
                                      onChanged: (_) =>
                                          setState(_markAddressEdited),
                                    ),
                                    SizedBox(height: gap),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _buildLocationDropdown(
                                            fieldKey: const Key(
                                              'checkout-governorate',
                                            ),
                                            label: strings.governorate,
                                            hint: strings.chooseGovernorate,
                                            value: _governorate,
                                            items: EgyptLocations.names,
                                            onChanged: _saving
                                                ? null
                                                : (value) => setState(() {
                                                    _markAddressEdited();
                                                    _governorate = value;
                                                    _area = null;
                                                  }),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.small),
                                        Expanded(
                                          child: _buildLocationDropdown(
                                            fieldKey: const Key(
                                              'checkout-area',
                                            ),
                                            label: strings.area,
                                            hint: strings.chooseArea,
                                            value: _area,
                                            items: EgyptLocations.areasOf(
                                              _governorate,
                                            ),
                                            onChanged:
                                                _saving || _governorate == null
                                                ? null
                                                : (value) => setState(() {
                                                    _markAddressEdited();
                                                    _area = value;
                                                  }),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: gap),
                                    _buildShippingNotice(
                                      strings,
                                      shippingQuote,
                                      shippingUnavailable,
                                    ),
                                    SizedBox(height: gap),
                                    _buildField(
                                      fieldKey: const Key(
                                        'checkout-detailed-address',
                                      ),
                                      label: strings.detailedAddress,
                                      hint: strings.detailedAddressHint,
                                      controller: _addressController,
                                      enabled:
                                          _governorate != null && _area != null,
                                      validator: (value) =>
                                          value == null || value.trim().isEmpty
                                          ? strings.requiredField
                                          : null,
                                      textInputAction: TextInputAction.next,
                                      onChanged: (_) =>
                                          setState(_markAddressEdited),
                                    ),
                                    SizedBox(height: gap),
                                    _buildField(
                                      fieldKey: const Key(
                                        'checkout-courier-note',
                                      ),
                                      label: strings.notes,
                                      hint: strings.courierNoteHint,
                                      controller: _notesController,
                                      maxLines: 2,
                                      textInputAction: TextInputAction.done,
                                    ),
                                    if (isSignedIn)
                                      CheckboxListTile(
                                        key: const Key(
                                          'checkout-save-default-address',
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              vertical: 6,
                                            ),
                                        dense: false,
                                        minVerticalPadding: 10,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        value: _saveAsDefault,
                                        onChanged: _saving
                                            ? null
                                            : (value) => setState(
                                                () => _saveAsDefault =
                                                    value ?? false,
                                              ),
                                        title: Text(
                                          strings.saveAsDefaultAddress,
                                        ),
                                        subtitle: Text(
                                          _savedAddress != null
                                              ? (strings.isArabic
                                                    ? 'تعديلك في الطلب ده مش هيغيّر العنوان الافتراضي إلا لو علّمت هنا.'
                                                    : 'Editing this order will not change your default address unless you check this.')
                                              : (strings.isArabic
                                                    ? 'هيتعبّى تلقائيًا في طلباتك الجاية.'
                                                    : 'It will be filled in automatically for your next orders.'),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: gap),
                            WalletCheckoutCard(
                              isSignedIn: isSignedIn,
                              balanceEgp: _walletBalance,
                              grandTotalEgp: grandTotal,
                              useWallet: _useWallet,
                              enabled: !_saving && shippingQuote != null,
                              onChanged: (value) =>
                                  setState(() => _useWallet = value),
                            ),
                            if (canUseWallet(
                              isSignedIn: isSignedIn,
                              balanceEgp: _walletBalance,
                            ))
                              SizedBox(height: gap),
                            _OrderSummary(
                              lines: lines,
                              subtotal: subtotal,
                              shipping: shipping,
                              grandTotal: grandTotal,
                              walletDiscount: walletDiscount,
                              governorate: _governorate,
                              area: _area,
                              shippingIsSelected: shippingQuote != null,
                              shippingUnavailable: shippingUnavailable,
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: lines.isEmpty || keyboardOpen
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                // زرار التأكيد يطلع فوق الكيبورد ويفضل باين
                // أثناء الكتابة (الشريط السفلي ما بيترفعش لوحده).
                padding: const EdgeInsets.all(AppSpacing.medium),
                child: PrimaryButton(
                  label: strings.sendOrder,
                  icon: Icons.chat_outlined,
                  isLoading: _saving,
                  onPressed: _saving || shippingUnavailable
                      ? null
                      : () => _submit(lines, subtotal, shipping, grandTotal),
                ),
              ),
            ),
    );
  }

  Widget _buildField({
    Key? fieldKey,
    required String label,
    String? hint,
    required TextEditingController controller,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    ValueChanged<String>? onChanged,
    bool enabled = true,
    int maxLines = 1,
  }) {
    return TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      // مساحة تحت الحقل عشان الحقل اللي بعده يبان معاه.
      scrollPadding: const EdgeInsets.only(bottom: 96, top: 24),
      key: fieldKey,
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      enabled: enabled && !_saving,
      maxLines: maxLines,
      decoration: InputDecoration(
        isDense: MediaQuery.viewInsetsOf(context).bottom > 0,
        contentPadding: MediaQuery.viewInsetsOf(context).bottom > 0
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
            : null,
        labelText: label,
        hintText: hint,
        floatingLabelBehavior: hint == null
            ? FloatingLabelBehavior.auto
            : FloatingLabelBehavior.always,
      ),
    );
  }

  Widget _buildLocationDropdown({
    required Key fieldKey,
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required ValueChanged<String?>? onChanged,
  }) {
    return KeyedSubtree(
      key: fieldKey,
      child: DropdownButtonFormField<String>(
        // المفتاح بيجبر الحقل يعيد البناء لما العنوان الافتراضي
        // يعبّي القيمة بعد فتح الشاشة.
        key: ValueKey('${fieldKey.toString()}-$value-${items.length}'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          isDense: MediaQuery.viewInsetsOf(context).bottom > 0,
          contentPadding: MediaQuery.viewInsetsOf(context).bottom > 0
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
              : null,
          labelText: label,
          hintText: hint,
        ),
        items: [
          for (final item in items)
            DropdownMenuItem(value: item, child: Text(item)),
        ],
        onChanged: onChanged,
        validator: (selected) => selected == null ? hint : null,
      ),
    );
  }

  Widget _buildShippingNotice(
    AppStrings strings,
    ShippingQuote? shippingQuote,
    bool shippingUnavailable,
  ) {
    final ar = strings.isArabic;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final String title;
    final String subtitle;
    if (shippingQuote != null) {
      title = ar
          ? 'مصاريف الشحن إلى $_governorate - $_area: ${moneyText(context, shippingQuote.feeEgp)}'
          : 'Shipping to $_governorate - $_area: ${moneyText(context, shippingQuote.feeEgp)}';
      subtitle = shippingQuote.deliveryHours == null
          ? (ar
                ? 'مدة التسليم هيتم تأكيدها مع الطلب.'
                : 'Delivery time will be confirmed with the order.')
          : (ar
                ? 'مدة التسليم المتوقعة ${shippingQuote.deliveryLabel(true)}.'
                : 'Expected delivery ${shippingQuote.deliveryLabel(false)}.');
    } else if (shippingUnavailable) {
      title = ar
          ? 'هيتم تأكيد مصاريف الشحن إلى $_governorate - $_area'
          : 'Shipping to $_governorate - $_area will be confirmed';
      subtitle = ar
          ? 'لسه مفيش سعر شحن مؤكد للمحافظة دي، فمش هنقدر نكمل الطلب دلوقتي. تواصل معانا على واتساب لتأكيد الشحن أو اختار عنوان تاني.'
          : 'There is no confirmed shipping fee for this governorate yet, so this order cannot be completed now. Contact us on WhatsApp to confirm shipping or choose another address.';
    } else if (_governorate == null) {
      title = ar
          ? 'اختار المحافظة والمنطقة عشان تظهر مصاريف الشحن هنا'
          : 'Choose your governorate and area to see the shipping fee here';
      subtitle = ar ? 'السعر هيظهر فور الاختيار، ومدة التسليم لو متاحة.' : 'The fee will appear as soon as you choose, with the delivery time when available.';
    } else {
      title = ar
          ? 'اختار المنطقة في $_governorate عشان تظهر مصاريف الشحن هنا'
          : 'Choose your area in $_governorate to see the shipping fee here';
      subtitle = ar ? 'السعر هيظهر فور اختيار المنطقة، ومدة التسليم لو متاحة.' : 'The fee will appear as soon as you choose the area, with the delivery time when available.';
    }
    return Container(
      key: const Key('checkout-shipping-notice'),
      padding: EdgeInsets.all(
        keyboardOpen ? AppSpacing.xSmall : AppSpacing.small,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.local_shipping_outlined,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.xSmall),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.primaryHover,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (!keyboardOpen) ...[
                  const SizedBox(height: AppSpacing.xSmall / 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.secondaryText),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _validatePhone(String? value) {
    final strings = AppStrings.of(context);
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 || digits.length > 15) return strings.invalidPhone;
    return null;
  }

  /// الحفظ كافتراضي بيحصل بس باختيار صريح من العميل المسجل.
  /// من غير العلامة، تعديل العنوان في الطلب ما يلمسش العنوان
  /// الافتراضي المحفوظ ولا يضيف عنوان جديد. best-effort: فشل
  /// الحفظ ما يوقفش الطلب نفسه.
  Future<void> _saveDefaultAddressIfRequested(OrderDraft draft) async {
    if (!_saveAsDefault ||
        AuthService.currentUser == null ||
        _isUsingSavedAddress) {
      return;
    }
    final phone = normalizeEgyptianPhone(draft.phoneNumber);
    if (phone == null) return;
    try {
      await AuthService.addAddress(
        CustomerAddress(
          id: '',
          fullName: draft.fullName,
          phone: phone,
          governorate: draft.governorate,
          city: draft.area,
          addressLine1: draft.address,
          landmark: draft.landmark,
          isDefault: true,
        ),
      );
    } catch (_) {}
  }

  Future<void> _submit(
    List<CartLine> lines,
    int subtotal,
    int shipping,
    int grandTotal,
  ) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (AppConfig.shippingQuoteFor(governorate: _governorate, area: _area) ==
        null) {
      final strings = AppStrings.of(context);
      _showMessage(
        strings.isArabic
            ? 'هيتم تأكيد مصاريف الشحن للمحافظة دي، ومش هنقدر نكمل الطلب دلوقتي.'
            : 'Shipping for this governorate will be confirmed, and this order cannot be completed now.',
      );
      return;
    }

    // خصم المحفظة مفعّل: الطلب بيروح للسيرفر بس
    // (place_order_with_wallet) — لا recordOrderBestEffort
    // ولا خصم محلي، ولو فشل السلة تفضل ومفيش نجاح وهمي.
    if (_useWallet) {
      await _submitWithWallet(lines);
      return;
    }

    setState(() => _saving = true);
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context);
    final now = DateTime.now().toUtc();
    final draft = OrderDraft(
      id: now.microsecondsSinceEpoch.toString(),
      createdAt: now,
      fullName: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      governorate: _governorate ?? '',
      area: _area ?? '',
      address: _addressController.text.trim(),
      landmark: _landmarkForOrder,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      // الإجمالي النهائي شامل الشحن، زي الموقع.
      total: grandTotal,
      items: [
        for (final line in lines)
          OrderDraftItem(
            productId: line.product.id,
            quantity: line.quantity,
            unitPrice: line.unitPrice,
            variantId: line.variant?.id,
            variantLabel: line.variant?.labelFor(locale),
          ),
      ],
    );

    try {
      await ref.read(orderDraftRepositoryProvider).save(draft);
      await _saveDefaultAddressIfRequested(draft);
      // Record-only into the store tables; failure never blocks WhatsApp.
      await recordOrderBestEffort(
        draft: draft,
        lines: lines,
        subtotal: subtotal,
        shipping: shipping,
        locale: locale.languageCode,
      );
      if (!mounted) return;
      final ar = strings.isArabic;
      String money(int amount) => moneyText(context, amount);
      final reference = 'OZT-APP-${draft.id}';
      final message = [
        ar
            ? 'طلب جديد من تطبيق One Zero Three'
            : 'New order from the One Zero Three app',
        '${ar ? 'رقم الطلب' : 'Order number'}: $reference',
        '',
        ar ? 'المنتجات:' : 'Items:',
        for (final line in lines)
          '- ${line.product.nameFor(locale)}'
              '${line.variant != null && line.variant!.hasMeaningfulLabel ? ' - ${line.variant!.labelFor(locale)}' : ''}'
              ' × ${line.quantity} '
              '(${money(line.unitPrice)} × ${line.quantity} = ${money(line.total)})',
        '',
        '${strings.subtotal}: ${money(subtotal)}',
        '${ar ? 'الشحن' : 'Shipping'}: ${money(shipping)}',
        '${ar ? 'الإجمالي النهائي' : 'Grand total'}: ${money(grandTotal)}',
        '',
        '${strings.fullName}: ${draft.fullName}',
        '${strings.phoneNumber}: ${draft.phoneNumber}',
        '${strings.governorate}: ${draft.governorate}',
        '${strings.area}: ${draft.area}',
        '${strings.detailedAddress}: ${draft.address}',
        if (draft.landmark.isNotEmpty)
          '${ar ? 'علامة مميزة' : 'Landmark'}: ${draft.landmark}',
        if (draft.notes != null) '${strings.notes}: ${draft.notes}',
      ].join('\n');
      final receipt = OrderReceiptData(
        reference: reference,
        createdAt: draft.createdAt,
        fullName: draft.fullName,
        phoneNumber: draft.phoneNumber,
        governorate: draft.governorate,
        area: draft.area,
        address: draft.address,
        landmark: draft.landmark,
        notes: draft.notes,
        items: [
          for (final line in lines)
            ReceiptItemData(
              name:
                  '${line.product.nameFor(locale)}'
                  '${line.variant != null && line.variant!.hasMeaningfulLabel ? ' - ${line.variant!.labelFor(locale)}' : ''}',
              quantity: line.quantity,
              price: line.unitPrice,
            ),
        ],
        subtotal: subtotal,
        shipping: shipping,
        total: grandTotal,
        whatsappMessage: message,
      );
      await ref.read(cartProvider.notifier).clear();
      if (!mounted) return;
      context.go('/order-success', extra: receipt);
    } on PlatformException {
      if (mounted) _showMessage(strings.errorTitle);
    } on StateError {
      if (mounted) _showMessage(strings.errorTitle);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// طلب بخصم محفظة: السيرفر بيحسب الأسعار والشحن والخصم وبيخصم
  /// ذريًا مع إنشاء الطلب. الفشل = رسالة خطأ والسلة زي ما هي،
  /// من غير انتقال لنجاح/واتساب. النجاح = أرقام السيرفر ورقم
  /// طلبه في الإيصال وواتساب.
  Future<void> _submitWithWallet(List<CartLine> lines) async {
    final strings = AppStrings.of(context);
    if (!canUseWallet(
      isSignedIn: AuthService.currentUser != null,
      balanceEgp: _walletBalance,
    )) {
      _showMessage(walletAuthRequiredFailure.message(strings.isArabic));
      return;
    }
    final locale = Localizations.localeOf(context);
    final fullName = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final notes = _notesController.text.trim();
    // عقد p_customer: governorate_code = المحافظة المختارة،
    // city = المنطقة، address_line1 = العنوان بالتفصيل فقط،
    // وnotes = ملحوظة المندوب (null لو فاضية).
    final customer = <String, dynamic>{
      'full_name': fullName,
      'phone': phone,
      'alt_phone': null,
      'governorate_code': _governorate ?? '',
      'city': _area ?? '',
      'address_line1': _addressController.text.trim(),
      'landmark': _landmarkForOrder,
      'notes': notes.isEmpty ? null : notes,
    };
    final items = <Map<String, dynamic>>[
      for (final line in lines)
        {
          'product_id': line.product.dbId ?? line.product.id,
          'variant_id':
              line.variant?.id ??
              line.product.defaultVariant?.id ??
              '${line.product.dbId ?? line.product.id}-default',
          'quantity': line.quantity,
        },
    ];
    // نفس البيانات = نفس المفتاح، فإعادة الضغط ما تخصمش مرتين.
    final idempotencyKey = _walletAttemptKeys.keyFor(
      jsonEncode({
        'items': items,
        'customer': customer,
        'locale': locale.languageCode,
      }),
    );

    setState(() => _saving = true);
    try {
      final result = await ref
          .read(walletServiceProvider)
          .placeOrderWithWallet(
            idempotencyKey: idempotencyKey,
            items: items,
            customer: customer,
            locale: locale.languageCode,
          );
      if (!mounted) return;

      final now = DateTime.now().toUtc();
      final draft = OrderDraft(
        id: now.microsecondsSinceEpoch.toString(),
        createdAt: now,
        fullName: fullName,
        phoneNumber: phone,
        governorate: _governorate ?? '',
        area: _area ?? '',
        address: _addressController.text.trim(),
        landmark: _landmarkForOrder,
        notes: notes.isEmpty ? null : notes,
        total: result.totalEgp,
        items: [
          for (final line in lines)
            OrderDraftItem(
              productId: line.product.id,
              quantity: line.quantity,
              unitPrice: line.unitPrice,
              variantId: line.variant?.id,
              variantLabel: line.variant?.labelFor(locale),
            ),
        ],
      );
      // الطلب اتسجل واتخصم على السيرفر خلاص؛ حفظ المسودة المحلية
      // والعنوان best-effort ومش بيوقفوا النجاح.
      try {
        await ref.read(orderDraftRepositoryProvider).save(draft);
      } catch (_) {}
      await _saveDefaultAddressIfRequested(draft);
      if (!mounted) return;
      final ar = strings.isArabic;
      String money(int amount) => moneyText(context, amount);
      final message = [
        ar
            ? 'طلب جديد من تطبيق One Zero Three'
            : 'New order from the One Zero Three app',
        '${ar ? 'رقم الطلب' : 'Order number'}: ${result.referenceId}',
        '',
        ar ? 'المنتجات:' : 'Items:',
        for (final line in lines)
          '- ${line.product.nameFor(locale)}'
              '${line.variant != null && line.variant!.hasMeaningfulLabel ? ' - ${line.variant!.labelFor(locale)}' : ''}'
              ' × ${line.quantity} '
              '(${money(line.unitPrice)} × ${line.quantity} = ${money(line.total)})',
        '',
        '${strings.subtotal}: ${money(result.subtotalEgp)}',
        '${ar ? 'الشحن' : 'Shipping'}: ${money(result.shippingEgp)}',
        if (result.walletDiscountEgp > 0)
          '${strings.walletDiscount}: -${money(result.walletDiscountEgp)}',
        '${ar ? 'الإجمالي النهائي' : 'Grand total'}: ${money(result.totalEgp)}',
        if (result.walletDiscountEgp > 0)
          '${ar ? 'رصيد المحفظة المتبقي' : 'Remaining wallet balance'}: ${money(result.walletBalanceEgp)}',
        '',
        '${strings.fullName}: $fullName',
        '${strings.phoneNumber}: $phone',
        '${strings.governorate}: ${draft.governorate}',
        '${strings.area}: ${draft.area}',
        '${strings.detailedAddress}: ${draft.address}',
        if (draft.landmark.isNotEmpty)
          '${ar ? 'علامة مميزة' : 'Landmark'}: ${draft.landmark}',
        if (draft.notes != null) '${strings.notes}: ${draft.notes}',
      ].join('\n');
      final receipt = OrderReceiptData(
        reference: result.referenceId,
        createdAt: draft.createdAt,
        fullName: fullName,
        phoneNumber: phone,
        governorate: draft.governorate,
        area: draft.area,
        address: draft.address,
        landmark: draft.landmark,
        notes: draft.notes,
        items: [
          for (final line in lines)
            ReceiptItemData(
              name:
                  '${line.product.nameFor(locale)}'
                  '${line.variant != null && line.variant!.hasMeaningfulLabel ? ' - ${line.variant!.labelFor(locale)}' : ''}',
              quantity: line.quantity,
              price: line.unitPrice,
            ),
        ],
        subtotal: result.subtotalEgp,
        shipping: result.shippingEgp,
        total: result.totalEgp,
        whatsappMessage: message,
        walletDiscount: result.walletDiscountEgp,
        walletBalanceAfter: result.walletBalanceEgp,
      );
      setState(() => _walletBalance = result.walletBalanceEgp);
      await ref.read(cartProvider.notifier).clear();
      if (!mounted) return;
      context.go('/order-success', extra: receipt);
    } on WalletFailure catch (e) {
      // السلة تفضل، ومفيش انتقال لنجاح/واتساب بخصم وهمي.
      if (mounted) _showMessage(e.message(strings.isArabic));
    } catch (_) {
      if (mounted) {
        _showMessage(walletGenericFailure.message(strings.isArabic));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({
    required this.lines,
    required this.subtotal,
    required this.shipping,
    required this.grandTotal,
    this.walletDiscount = 0,
    this.governorate,
    this.area,
    this.shippingIsSelected = false,
    this.shippingUnavailable = false,
  });

  final List<CartLine> lines;
  final int subtotal;
  final int shipping;
  final int grandTotal;

  /// خصم المحفظة المتوقع (صفر لو الاختيار مش مفعّل).
  final int walletDiscount;
  final String? governorate;
  final String? area;
  final bool shippingIsSelected;
  final bool shippingUnavailable;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.isArabic ? 'ملخص الطلب' : 'Order summary',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.small),
            for (final line in lines) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 52,
                    child: AppImage(
                      imageUrl: line.product.imageUrl,
                      aspectRatio: 1,
                      fit: BoxFit.contain,
                      icon: Icons.devices_other_outlined,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.small),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          line.product.nameFor(locale),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          '${moneyText(context, line.unitPrice)} × ${line.quantity}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.secondaryText),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xSmall),
                  Text(
                    moneyText(context, line.total),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.small),
            ],
            const Divider(height: AppSpacing.large),
            _SummaryRow(
              label: strings.subtotal,
              value: moneyText(context, subtotal),
            ),
            const SizedBox(height: AppSpacing.xSmall),
            _SummaryRow(
              label: shippingIsSelected || shippingUnavailable
                  ? (strings.isArabic
                        ? 'الشحن إلى $governorate - $area'
                        : 'Shipping to $governorate - $area')
                  : (strings.isArabic ? 'الشحن' : 'Shipping'),
              value: shippingIsSelected
                  ? moneyText(context, shipping)
                  : shippingUnavailable
                  ? (strings.isArabic
                        ? 'هيتم تأكيد مصاريف الشحن'
                        : 'Shipping fee to be confirmed')
                  : (strings.isArabic
                        ? 'يُحسب بعد اختيار المحافظة والمنطقة'
                        : 'Calculated after choosing governorate and area'),
            ),
            if (walletDiscount > 0) ...[
              const SizedBox(height: AppSpacing.xSmall),
              _SummaryRow(
                label: strings.walletDiscount,
                value: '-${moneyText(context, walletDiscount)}',
                valueColor: AppColors.primary,
              ),
            ],
            const Divider(height: AppSpacing.large),
            _SummaryRow(
              label: walletDiscount > 0
                  ? strings.walletTotalAfterDiscount
                  : shippingIsSelected
                  ? (strings.isArabic ? 'الإجمالي النهائي' : 'Grand total')
                  : (strings.isArabic
                        ? 'الإجمالي قبل الشحن'
                        : 'Total before shipping'),
              value: moneyText(context, grandTotal - walletDiscount),
              emphasized: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool emphasized;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: style?.copyWith(
              color:
                  valueColor ??
                  (emphasized ? AppColors.primary : AppColors.primaryText),
              fontWeight: emphasized || valueColor != null
                  ? FontWeight.w700
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}
