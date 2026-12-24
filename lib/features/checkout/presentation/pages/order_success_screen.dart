import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/whatsapp_service.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../shared/widgets/flow_button.dart';
import '../../domain/entities/order_receipt.dart';
import '../widgets/receipt_printer.dart';

/// Same flow as the website: receipt prints, customer tears it, 5 seconds
/// later the «تم تأكيد الأوردر» step shows, then back to the account page
/// where the recorded order lives.
class OrderSuccessScreen extends StatefulWidget {
  const OrderSuccessScreen({super.key, required this.receipt});

  final OrderReceiptData receipt;

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen> {
  bool _confirmed = false;
  final List<Timer> _timers = [];

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  void _handleTear() {
    _timers.add(
      Timer(const Duration(seconds: 5), () {
        if (!mounted) return;
        setState(() => _confirmed = true);
        _timers.add(
          Timer(const Duration(seconds: 3), () {
            if (mounted) context.go('/account');
          }),
        );
      }),
    );
  }

  Future<void> _openWhatsApp() async {
    try {
      await WhatsAppService.open(message: widget.receipt.whatsappMessage);
    } on PlatformException {
      // WhatsApp unavailable; the order is already recorded.
    } on StateError {
      // WhatsApp unavailable; the order is already recorded.
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final ar = strings.isArabic;
    final receipt = widget.receipt;
    final local = receipt.createdAt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    final date =
        '${two(local.day)}/${two(local.month)}/${local.year} '
        '${two(local.hour)}:${two(local.minute)}';

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.large,
            AppSpacing.medium,
            AppSpacing.large,
          ),
          children: [
            if (!_confirmed) ...[
              Text(
                ar ? 'إيصال طلبك' : 'Your order receipt',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                ar
                    ? 'اسحب الإيصال واقطعه عشان تأكد الأوردر'
                    : 'Pull and tear the receipt to confirm your order',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.secondaryText),
              ),
              const SizedBox(height: AppSpacing.large),
              Center(
                child: ReceiptPrinter(
                  store: 'One Zero Three',
                  address: receipt.displayAddress,
                  date: date,
                  orderNumber: receipt.reference,
                  phone: receipt.phoneNumber,
                  message: ar
                      ? 'شكرًا لطلبك من One Zero Three'
                      : 'Thanks for ordering from One Zero Three',
                  items: receipt.items,
                  shipping: receipt.shipping,
                  walletDiscount: receipt.walletDiscount,
                  subtotalOverride: receipt.subtotal,
                  totalOverride: receipt.total,
                  customerLines: [
                    '${ar ? 'الاسم' : 'Name'}: ${receipt.fullName}',
                    '${ar ? 'الهاتف' : 'Phone'}: ${receipt.phoneNumber}',
                    '${ar ? 'العنوان' : 'Address'}: ${receipt.displayAddress}',
                    if (receipt.notes != null && receipt.notes!.isNotEmpty)
                      '${ar ? 'ملحوظة للمندوب' : 'Courier note'}: ${receipt.notes}',
                    if (receipt.walletBalanceAfter != null)
                      ar
                          ? 'رصيد المحفظة المتبقي: ${receipt.walletBalanceAfter} ج.م'
                          : 'Remaining wallet balance: EGP ${receipt.walletBalanceAfter}',
                    ar ? 'الدفع: عند الاستلام' : 'Payment: cash on delivery',
                  ],
                  isArabic: ar,
                  onTear: _handleTear,
                ),
              ),
              if (WhatsAppService.isConfigured)
                Center(
                  child: SizedBox(
                    width: 340,
                    child: FlowButton(
                      label: ar
                          ? 'إرسال الطلب عبر واتساب'
                          : 'Send Order via WhatsApp',
                      icon: Icons.chat_outlined,
                      fillColor: const Color(0xFF25D366),
                      borderColor: const Color(0xFF25D366),
                      foregroundColor: const Color(0xFF128C4B),
                      onPressed: _openWhatsApp,
                    ),
                  ),
                ),
            ] else ...[
              const SizedBox(height: AppSpacing.large),
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.12),
                  ),
                  child: Icon(
                    Icons.check_circle,
                    size: 48,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              Text(
                ar ? 'تم تأكيد الأوردر' : 'Order confirmed',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                ar ? 'الأوردر اتسجل، وهتلاقيه في صفحة حسابك.' : 'Your order is recorded and will appear on your account page.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.secondaryText),
              ),
              const SizedBox(height: AppSpacing.medium),
              Center(
                child: Container(
                  width: 340,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    children: [
                      Text(
                        ar ? 'رقم الطلب' : 'Order Reference',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.secondaryText),
                      ),
                      Text(
                        receipt.reference,
                        textDirection: TextDirection.ltr,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        ar
                            ? 'احتفظ بهذا الرقم للمتابعة'
                            : 'Keep this number for follow-up',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.secondaryText),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
