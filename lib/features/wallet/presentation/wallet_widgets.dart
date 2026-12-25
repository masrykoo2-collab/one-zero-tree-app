import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/app_strings.dart';
import '../../../design_system/components/glass_surface.dart';
import '../../../design_system/tokens/app_colors.dart';
import '../../../design_system/tokens/app_spacing.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/responsive_content.dart';
import '../application/wallet_service.dart';

String _money(AppStrings strings, int amount) =>
    strings.isArabic ? '$amount ج.م' : 'EGP $amount';

String _signedMoney(AppStrings strings, int amount) =>
    amount > 0 ? '+${_money(strings, amount)}' : _money(strings, amount);

/// صفحة المحفظة (منفصلة من صفحة الحساب): الرصيد الحالي،
/// إضافة رصيد بالكود، والحركات.
class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: strings.isArabic ? 'المحفظة' : 'Wallet',
              showBack: true,
              onBack: () => context.pop(),
            ),
            const Expanded(
              child: ResponsiveContent(
                maxWidth: 760,
                padding: EdgeInsets.zero,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.medium,
                    AppSpacing.xSmall,
                    AppSpacing.medium,
                    AppSpacing.large,
                  ),
                  child: WalletSection(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// قسم المحفظة: الرصيد، إضافة رصيد بكود، وسجل حركات مختصر.
class WalletSection extends ConsumerStatefulWidget {
  const WalletSection({super.key});

  @override
  ConsumerState<WalletSection> createState() => _WalletSectionState();
}

class _WalletSectionState extends ConsumerState<WalletSection> {
  final _codeController = TextEditingController();
  WalletSnapshot? _snapshot;
  bool _loading = true;
  bool _redeeming = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final snapshot = await ref.read(walletServiceProvider).fetchWallet();
    if (!mounted) return;
    setState(() {
      _snapshot = snapshot;
      _loading = false;
    });
  }

  Future<void> _redeem() async {
    final strings = AppStrings.of(context);
    setState(() => _redeeming = true);
    try {
      final result = await ref
          .read(walletServiceProvider)
          .redeemCode(_codeController.text);
      if (!mounted) return;
      _codeController.clear();
      _showMessage(
        strings.isArabic
            ? 'تمت إضافة ${_money(strings, result.creditedEgp)} لمحفظتك. رصيدك دلوقتي ${_money(strings, result.balanceEgp)}.'
            : '${_money(strings, result.creditedEgp)} was added to your wallet. Your balance is now ${_money(strings, result.balanceEgp)}.',
      );
      await _load();
    } on WalletFailure catch (e) {
      if (mounted) _showMessage(e.message(strings.isArabic));
    } finally {
      if (mounted) setState(() => _redeeming = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _transactionLabel(AppStrings strings, WalletTransaction tx) {
    final ar = strings.isArabic;
    return switch (tx.type) {
      'code_redeem' ||
      'redeem' ||
      'code' => ar ? 'إضافة رصيد بكود' : 'Balance added by code',
      'order_discount' ||
      'order' ||
      'purchase' => ar ? 'خصم من طلب' : 'Order discount',
      'refund' => ar ? 'استرجاع رصيد' : 'Balance refunded',
      _ =>
        tx.amountEgp >= 0
            ? (ar ? 'إضافة رصيد' : 'Balance added')
            : (ar ? 'خصم رصيد' : 'Balance deducted'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final snapshot = _snapshot;
    // Balance hero card: brand-tinted glass with real backdrop blur.
    return GlassSurface(
      blur: 16,
      tint: const Color(0xFFD9EFEC),
      borderColor: AppColors.primary.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.xSmall),
              Expanded(
                child: Text(
                  strings.walletTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (_loading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (snapshot != null && snapshot.isAvailable)
                Text(
                  _money(strings, snapshot.balanceEgp),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xSmall),
          if (!_loading && (snapshot == null || !snapshot.isAvailable))
            Text(
              strings.walletUnavailable,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.secondaryText),
            )
          else ...[
            Text(
              strings.isArabic
                  ? 'رصيدك الحالي يقدر يقلل إجمالي طلبك الجاي.'
                  : 'Your balance can reduce your next order total.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.secondaryText),
            ),
            const SizedBox(height: AppSpacing.small),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
                    scrollPadding: const EdgeInsets.only(bottom: 160),
                    controller: _codeController,
                    enabled: !_redeeming,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.none,
                    decoration: InputDecoration(
                      labelText: strings.walletCodeLabel,
                      hintText: strings.walletCodeHint,
                    ),
                    onSubmitted: (_) {
                      if (!_redeeming) _redeem();
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.xSmall),
                FilledButton(
                  onPressed: _redeeming ? null : _redeem,
                  child: _redeeming
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(strings.walletAddBalance),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.small),
            Text(
              strings.walletTransactions,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.xSmall),
            if (snapshot == null || snapshot.transactions.isEmpty)
              Text(
                strings.walletNoTransactions,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.secondaryText),
              )
            else
              for (final tx in snapshot.transactions.take(5))
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.xSmall / 2,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        tx.amountEgp >= 0
                            ? Icons.add_circle_outline
                            : Icons.remove_circle_outline,
                        size: 18,
                        color: tx.amountEgp >= 0
                            ? AppColors.primary
                            : AppColors.secondaryText,
                      ),
                      const SizedBox(width: AppSpacing.xSmall),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _transactionLabel(strings, tx),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            if (tx.createdAt != null)
                              Text(
                                tx.createdAt!
                                    .toLocal()
                                    .toIso8601String()
                                    .substring(0, 10),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppColors.secondaryText),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        _signedMoney(strings, tx.amountEgp),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: tx.amountEgp >= 0
                              ? AppColors.primary
                              : AppColors.primaryText,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

/// اختيار استخدام رصيد المحفظة في إتمام الطلب. ما بيظهرش للضيف
/// ولا للمسجل برصيد صفر. الخصم المعروض متوقع؛ الحقيقي من السيرفر.
class WalletCheckoutCard extends StatelessWidget {
  const WalletCheckoutCard({
    super.key,
    required this.isSignedIn,
    required this.balanceEgp,
    required this.grandTotalEgp,
    required this.useWallet,
    required this.onChanged,
    this.enabled = true,
  });

  final bool isSignedIn;
  final int balanceEgp;
  final int grandTotalEgp;
  final bool useWallet;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!canUseWallet(isSignedIn: isSignedIn, balanceEgp: balanceEgp)) {
      return const SizedBox.shrink();
    }
    final strings = AppStrings.of(context);
    final discount = expectedWalletDiscount(
      balanceEgp: balanceEgp,
      grandTotalEgp: grandTotalEgp,
    );
    final totalAfter = grandTotalEgp - discount;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppSpacing.xSmall),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.walletUseBalance,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        strings.isArabic
                            ? 'رصيدك ${_money(strings, balanceEgp)}'
                            : 'Your balance is ${_money(strings, balanceEgp)}',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.secondaryText),
                      ),
                    ],
                  ),
                ),
                _WalletToggle(useWallet: useWallet, enabled: enabled, isArabic: strings.isArabic, onChanged: onChanged),
              ],
            ),
            if (useWallet) ...[
            const SizedBox(height: AppSpacing.xSmall),
            Row(
              children: [
                Expanded(child: Text(strings.walletDiscount)),
                Text(
                  '-${_money(strings, discount)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xSmall),
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.walletTotalAfterDiscount,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  _money(strings, totalAfter),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            ],
          ],
        ),
      ),
    );
  }
}

/// زرار تفعيل المحفظة بحواف واضحة.
class _WalletToggle extends StatelessWidget {
  const _WalletToggle({
    required this.useWallet,
    required this.enabled,
    required this.isArabic,
    required this.onChanged,
  });

  final bool useWallet;
  final bool enabled;
  final bool isArabic;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final border = useWallet ? AppColors.primary : const Color(0xFF5F726C);
    return Semantics(
      button: true,
      toggled: useWallet,
      label: isArabic ? 'استخدام رصيد المحفظة' : 'Use wallet balance',
      child: InkWell(
        key: const Key('wallet-toggle'),
        borderRadius: BorderRadius.circular(999),
        onTap: enabled ? () => onChanged(!useWallet) : null,
        child: Container(
          width: 104,
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: useWallet
                ? AppColors.primary
                : (AppColors.isDark
                      ? const Color(0xFF24332E)
                      : const Color(0xFFE3E8E6)),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border, width: 2.5),
            boxShadow: const [
              BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  useWallet ? Icons.check : Icons.close,
                  size: 20,
                  color: useWallet ? AppColors.primary : const Color(0xFF5F726C),
                ),
              ),
              Text(
                useWallet
                    ? (isArabic ? 'مفعّل' : 'On')
                    : (isArabic ? 'مقفول' : 'Off'),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: useWallet ? Colors.white : AppColors.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
