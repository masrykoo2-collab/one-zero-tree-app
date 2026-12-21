import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/whatsapp_service.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/cart/application/cart_provider.dart';
import '../../../../features/cart/domain/entities/cart_line.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/demo_data_notice.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../application/order_draft_provider.dart';
import '../../domain/entities/order_draft.dart';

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
    final total = ref.watch(cartTotalProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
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
                  : Form(
                      key: _formKey,
                      child: ListView(
                        padding: const EdgeInsets.all(AppSpacing.medium),
                        children: [
                          const DemoDataNotice(),
                          const SizedBox(height: AppSpacing.medium),
                          Text(
                            strings.contactDetails,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppSpacing.small),
                          _buildField(
                            label: strings.fullName,
                            controller: _nameController,
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? strings.requiredField
                                : null,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: AppSpacing.small),
                          _buildField(
                            label: strings.phoneNumber,
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            validator: _validatePhone,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: AppSpacing.small),
                          _buildField(
                            label: strings.address,
                            controller: _addressController,
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? strings.requiredField
                                : null,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: AppSpacing.small),
                          _buildField(
                            label: strings.notes,
                            controller: _notesController,
                            maxLines: 3,
                            textInputAction: TextInputAction.done,
                          ),
                          const SizedBox(height: AppSpacing.large),
                          _OrderSummary(lines: lines, total: total),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: lines.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.medium),
                child: PrimaryButton(
                  label: strings.sendOrder,
                  icon: Icons.chat_outlined,
                  isLoading: _saving,
                  onPressed: _saving ? null : () => _submit(lines, total),
                ),
              ),
            ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label),
    );
  }

  String? _validatePhone(String? value) {
    final strings = AppStrings.of(context);
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 || digits.length > 15) return strings.invalidPhone;
    return null;
  }

  Future<void> _submit(List<CartLine> lines, int total) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context);
    final draft = OrderDraft(
      id: DateTime.now().toUtc().microsecondsSinceEpoch.toString(),
      createdAt: DateTime.now().toUtc(),
      fullName: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      address: _addressController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      demoTotal: total,
      items: [
        for (final line in lines)
          OrderDraftItem(
            productId: line.product.id,
            quantity: line.quantity,
            demoUnitPrice: line.product.demoPrice,
          ),
      ],
    );

    try {
      await ref.read(orderDraftRepositoryProvider).save(draft);
      if (!mounted) return;
      if (!WhatsAppService.isConfigured) {
        _showMessage('${strings.draftSaved} ${strings.whatsappNotConfigured}');
        return;
      }

      final totalText = NumberFormat.decimalPattern(locale.toLanguageTag())
          .format(total);
      final message = [
        '${strings.checkoutTitle} — ${draft.id}',
        for (final line in lines)
          '${line.product.nameFor(locale)} × ${line.quantity}',
        '${strings.total}: $totalText (${strings.price})',
        '${strings.fullName}: ${draft.fullName}',
        '${strings.phoneNumber}: ${draft.phoneNumber}',
        '${strings.address}: ${draft.address}',
        if (draft.notes != null) '${strings.notes}: ${draft.notes}',
      ].join('\n');
      await WhatsAppService.open(message: message);
    } on PlatformException {
      if (mounted) _showMessage(strings.errorTitle);
    } on StateError {
      if (mounted) _showMessage(strings.errorTitle);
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
  const _OrderSummary({required this.lines, required this.total});

  final List<CartLine> lines;
  final int total;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(total);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.checkoutTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.small),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xSmall),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${line.product.nameFor(Localizations.localeOf(context))} × ${line.quantity}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      NumberFormat.decimalPattern(
                        Localizations.localeOf(context).toLanguageTag(),
                      ).format(line.total),
                    ),
                  ],
                ),
              ),
            const Divider(height: AppSpacing.large),
            Row(
              children: [
                Expanded(child: Text(strings.total)),
                Text(
                  number,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: AppColors.primary),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xSmall),
            Text(
              strings.price,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: AppColors.secondaryText),
            ),
          ],
        ),
      ),
    );
  }
}
