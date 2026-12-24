import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/components/glass_surface.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../cart/presentation/pages/cart_screen.dart' show moneyText;

/// منتج واحد في طلب حقيقي (من order_items)، لعرضه في كارت التتبع.
class OrderTrackingItemData {
  const OrderTrackingItemData({
    required this.name,
    required this.quantity,
    required this.unitPriceEgp,
    this.variantLabel,
    this.imageUrl,
  });

  final String name;
  final int quantity;
  final int unitPriceEgp;
  final String? variantLabel;
  final String? imageUrl;

  int get lineTotalEgp => unitPriceEgp * quantity;
}

/// خطوات التايملاين الخمسة بالترتيب، زي تصميم تتبع الطلب بالظبط.
const List<String> orderTrackingStepLabelsAr = [
  'تم التأكيد',
  'التحضير',
  'في شركة الشحن',
  'في الطريق إليك',
  'تم التوصيل ليك',
];

const List<String> orderTrackingStepLabelsEn = [
  'Confirmed',
  'Preparing',
  'With the shipping company',
  'Out for delivery',
  'Delivered to you',
];

/// الحالات اللي بتتعرض كشارة من غير أي تقدم في التايملاين.
bool isNoProgressOrderStatus(String status) =>
    status == 'cancelled' ||
    status == 'returned' ||
    status == 'return_requested';

/// رقم الخطوة الحالية (0..4) لحالة الطلب:
/// - pending = ‎-1 (الطلب وصل ولسه قبل التأكيد، مفيش خطوة خلصت)
/// - confirmed/preparing/shipped/out_for_delivery/delivered = 0..4
/// - cancelled/returned/return_requested/غير معروفة = null (شارة بس)
int? trackingStepIndexForStatus(String status) => switch (status) {
  'pending' => -1,
  'confirmed' => 0,
  'preparing' => 1,
  'shipped' => 2,
  'out_for_delivery' => 3,
  'delivered' => 4,
  _ => null,
};

/// اسم الحالة للشارة وقائمة «طلباتي».
String trackingStatusLabel(String status, {required bool isArabic}) {
  if (!isArabic) {
    return switch (status) {
      'pending' => 'Pending confirmation',
      'confirmed' => 'Confirmed',
      'preparing' => 'Preparing',
      'shipped' => 'With the shipping company',
      'out_for_delivery' => 'Out for delivery',
      'delivered' => 'Delivered to you',
      'return_requested' => 'Return requested',
      'returned' => 'Returned',
      'cancelled' => 'Cancelled',
      _ => status,
    };
  }
  return switch (status) {
    'pending' => 'قيد التأكيد',
    'confirmed' => 'تم التأكيد',
    'preparing' => 'التحضير',
    'shipped' => 'في شركة الشحن',
    'out_for_delivery' => 'في الطريق إليك',
    'delivered' => 'تم التوصيل ليك',
    'return_requested' => 'تم طلب المرتجع',
    'returned' => 'تم المرتجع',
    'cancelled' => 'ملغي',
    _ => status,
  };
}

const Color _progressGreen = Color(0xFF16A34A);
const Color _pendingAmber = Color(0xFFB45309);
const Color _cancelledRed = Color(0xFFDC2626);
const Color _returnPurple = Color(0xFF7C3AED);

Color _statusColor(String status) => switch (status) {
  'pending' => _pendingAmber,
  'cancelled' => _cancelledRed,
  'return_requested' || 'returned' => _returnPurple,
  'delivered' || 'out_for_delivery' => _progressGreen,
  _ => AppColors.primary,
};

/// كارت تتبع الطلب الجديد (نفس تصميم الويب سايت):
/// كارت أبيض بحواف دائرية، هيدر برقم الطلب وزر نسخ وشارة حالة،
/// صندوق منتجات ببلاطات متداخلة وعدد المنتجات والإجمالي، تايملاين
/// رأسي متحرك بخط تقدم أخضر ونقاط حالة، وصف مندوب أسفل بزرّي
/// واتساب/اتصال. البيانات كلها حقيقية من الطلب؛ مفيش أي جزء ديمو.
///
/// صف المندوب: الأزرار بتتفعل بس لما الحالة تبقى out_for_delivery
/// ورقم المندوب يتوفر فعلًا ([courierPhone]) — لحد ما API شركة الشحن
/// يجهز الرقم مش موجود، فالنص بيقول إنه هيظهر والأزرار معطلة،
/// من غير أي رقم أو اسم أو صورة مخترعة.
class OrderTrackingCard extends StatelessWidget {
  const OrderTrackingCard({
    super.key,
    required this.reference,
    required this.status,
    required this.items,
    required this.totalEgp,
    this.createdAt,
    this.subtotalEgp,
    this.shippingEgp,
    this.customerName,
    this.addressLine,
    this.declaredItemsCount,
    this.declaredPiecesCount,
    this.courierPhone,
    this.onRefresh,
    this.onCopyReference,
    this.onCourierWhatsApp,
    this.onCourierCall,
  });

  final String reference;
  final String status;
  final List<OrderTrackingItemData> items;
  final int totalEgp;
  final DateTime? createdAt;
  final int? subtotalEgp;
  final int? shippingEgp;
  final String? customerName;
  final String? addressLine;

  /// عدد المنتجات/القطع لما تفاصيل المنتجات مش متاحة (طلب محفوظ
  /// على الجهاز من غير أسماء منتجات) — بيتحسب من [items] لو موجودة.
  final int? declaredItemsCount;
  final int? declaredPiecesCount;

  /// رقم المندوب الحقيقي لما يتوفر من شركة الشحن؛ null دلوقتي.
  final String? courierPhone;

  final VoidCallback? onRefresh;

  /// للاختبارات؛ الافتراضي نسخ للحافظة + رسالة تأكيد.
  final VoidCallback? onCopyReference;
  final VoidCallback? onCourierWhatsApp;
  final VoidCallback? onCourierCall;

  int get _itemsCount =>
      items.isNotEmpty ? items.length : (declaredItemsCount ?? 0);

  int get _piecesCount => items.isNotEmpty
      ? items.fold(0, (sum, item) => sum + item.quantity)
      : (declaredPiecesCount ?? 0);

  bool get _courierEnabled =>
      status == 'out_for_delivery' &&
      (courierPhone?.trim().isNotEmpty ?? false);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final ar = strings.isArabic;
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final statusColor = _statusColor(status);
    final stepIndex = trackingStepIndexForStatus(status);

    // Glass material, no BackdropFilter: this card repeats in the
    // my-orders list, so translucency + edge + shadow carry the look.
    return Container(
      decoration: glassDecoration(
        borderRadius: BorderRadius.circular(24),
        strong: true,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // الهيدر: أيقونة + رقم الطلب وزر النسخ + شارة الحالة.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.local_shipping_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    strings.trackOrder,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              Container(
                key: const Key('order-tracking-status-badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      trackingStatusLabel(status, isArabic: ar),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (onRefresh != null)
                IconButton(
                  tooltip: ar ? 'تحديث' : 'Refresh',
                  visualDensity: VisualDensity.compact,
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh, size: 20),
                ),
            ],
          ),
          // رقم الطلب في سطر كامل عشان ما يتقصش جنب شارة الحالة.
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 56),
            child: Row(
              children: [
                Text(
                  '${strings.orderNumber}: ',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.secondaryText),
                ),
                Flexible(
                  child: Directionality(
                    textDirection: ui.TextDirection.ltr,
                    child: Text(
                      reference,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.secondaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('order-tracking-copy'),
                  tooltip: ar ? 'نسخ رقم الطلب' : 'Copy order number',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: () => _copyReference(context, ar),
                  icon: const Icon(
                    Icons.copy_outlined,
                    size: 16,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          if (createdAt != null) ...[
            const SizedBox(height: 2),
            _MetaRow(
              icon: Icons.calendar_today_outlined,
              text:
                  '${ar ? 'تاريخ الطلب' : 'Order date'}: '
                  '${DateFormat.yMMMd(localeTag).add_jm().format(createdAt!.toLocal())}',
            ),
          ],
          if ((customerName?.trim().isNotEmpty ?? false)) ...[
            const SizedBox(height: 4),
            _MetaRow(icon: Icons.person_outline, text: customerName!.trim()),
          ],
          if ((addressLine?.trim().isNotEmpty ?? false)) ...[
            const SizedBox(height: 4),
            _MetaRow(
              icon: Icons.location_on_outlined,
              text: addressLine!.trim(),
            ),
          ],
          const SizedBox(height: 16),
          _ProductsBox(
            items: items,
            itemsCount: _itemsCount,
            piecesCount: _piecesCount,
            totalEgp: totalEgp,
            subtotalEgp: subtotalEgp,
            shippingEgp: shippingEgp,
          ),
          const SizedBox(height: 20),
          if (stepIndex == null)
            _NoProgressNotice(status: status, isArabic: ar)
          else ...[
            Text(
              ar ? 'حالة الطلب' : 'Order status',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            _TrackingTimeline(
              stepIndex: stepIndex,
              isArabic: ar,
              pendingHint: status == 'pending',
            ),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),
          _CourierRow(
            enabled: _courierEnabled,
            courierPhone: courierPhone?.trim(),
            status: status,
            isArabic: ar,
            onWhatsApp: onCourierWhatsApp ?? _openCourierWhatsApp,
            onCall: onCourierCall ?? _callCourier,
          ),
        ],
      ),
    );
  }

  Future<void> _copyReference(BuildContext context, bool ar) async {
    if (onCopyReference != null) {
      onCopyReference!();
      return;
    }
    await Clipboard.setData(ClipboardData(text: reference));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ar ? 'تم نسخ رقم الطلب' : 'Order number copied')),
    );
  }

  String get _courierDigits =>
      (courierPhone ?? '').replaceAll(RegExp(r'\D'), '');

  Future<void> _openCourierWhatsApp() async {
    var digits = _courierDigits;
    if (digits.startsWith('0')) digits = '2$digits';
    await launchUrl(
      Uri.parse('https://wa.me/$digits'),
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> _callCourier() async {
    await launchUrl(Uri.parse('tel:$_courierDigits'));
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.secondaryText),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.secondaryText),
          ),
        ),
      ],
    );
  }
}

/// صندوق المنتجات: بلاطات متداخلة + عدد المنتجات/القطع + الإجمالي،
/// وتحت تفاصيل كل منتج × الكمية وسعره.
class _ProductsBox extends StatelessWidget {
  const _ProductsBox({
    required this.items,
    required this.itemsCount,
    required this.piecesCount,
    required this.totalEgp,
    required this.subtotalEgp,
    required this.shippingEgp,
  });

  final List<OrderTrackingItemData> items;
  final int itemsCount;
  final int piecesCount;
  final int totalEgp;
  final int? subtotalEgp;
  final int? shippingEgp;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final ar = strings.isArabic;
    return Container(
      key: const Key('order-tracking-products'),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.glassBorder),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _OverlappingTiles(items: items, declaredCount: itemsCount),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ar
                          ? '$itemsCount ${itemsCount == 1 ? 'منتج' : 'منتجات'}'
                          : '$itemsCount ${itemsCount == 1 ? 'item' : 'items'}',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      ar
                          ? '$piecesCount ${piecesCount == 1 ? 'قطعة' : 'قطع'}'
                          : '$piecesCount ${piecesCount == 1 ? 'piece' : 'pieces'}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.secondaryText),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    ar ? 'الإجمالي' : 'Total',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.secondaryText),
                  ),
                  Text(
                    moneyText(context, totalEgp),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        (item.variantLabel?.trim().isNotEmpty ?? false)
                            ? '${item.name} (${item.variantLabel!.trim()})'
                            : item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '× ${item.quantity}',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.secondaryText),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      moneyText(context, item.lineTotalEgp),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
          ],
          if (subtotalEgp != null || shippingEgp != null) ...[
            const Divider(height: 1),
            const SizedBox(height: 10),
            if (subtotalEgp != null)
              _AmountRow(
                label: strings.subtotal,
                value: moneyText(context, subtotalEgp!),
              ),
            if (shippingEgp != null)
              _AmountRow(
                label: ar ? 'الشحن' : 'Shipping',
                value: moneyText(context, shippingEgp!),
              ),
          ],
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.secondaryText),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// بلاطات منتجات متداخلة (صورة المنتج الحقيقية لو متاحة، وإلا أول
/// حرف من اسمه على خلفية هادية — من غير صور مخترعة).
class _OverlappingTiles extends StatelessWidget {
  const _OverlappingTiles({required this.items, required this.declaredCount});

  final List<OrderTrackingItemData> items;
  final int declaredCount;

  static const double _tileSize = 52;
  static const double _overlapStep = 36;
  static const int _maxTiles = 4;

  @override
  Widget build(BuildContext context) {
    final total = items.isNotEmpty ? items.length : declaredCount;
    final shown = total.clamp(0, _maxTiles);
    final extra = total - shown;
    final tileCount = shown + (extra > 0 ? 1 : 0);
    if (tileCount == 0) {
      return const _Tile(child: Icon(Icons.inventory_2_outlined, size: 22));
    }
    return SizedBox(
      width: _tileSize + (tileCount - 1) * _overlapStep,
      height: _tileSize,
      child: Stack(
        children: [
          for (var index = shown - 1; index >= 0; index--)
            PositionedDirectional(
              start: index * _overlapStep,
              child: _Tile(
                child: items.isNotEmpty
                    ? _tileContent(context, items[index])
                    : const Icon(
                        Icons.inventory_2_outlined,
                        size: 22,
                        color: AppColors.secondaryText,
                      ),
              ),
            ),
          if (extra > 0)
            PositionedDirectional(
              start: shown * _overlapStep,
              child: _Tile(
                child: Text(
                  '+$extra',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tileContent(BuildContext context, OrderTrackingItemData item) {
    final url = item.imageUrl?.trim() ?? '';
    if (url.isNotEmpty) {
      return AppImage(imageUrl: url, icon: Icons.inventory_2_outlined);
    }
    final initial = item.name.trim().isEmpty
        ? '؟'
        : item.name.trim().characters.first;
    return Center(
      child: Text(
        initial,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _OverlappingTiles._tileSize,
      height: _OverlappingTiles._tileSize,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Center(child: child),
    );
  }
}

/// التايملاين الرأسي المتحرك: خط تقدم أخضر بيتملى لحد الخطوة
/// الحالية، ونقطة لكل خطوة (علامة صح للخلصت والحالية).
class _TrackingTimeline extends StatelessWidget {
  const _TrackingTimeline({
    required this.stepIndex,
    required this.isArabic,
    required this.pendingHint,
  });

  /// ‎-1 قبل التأكيد، 0..4 للخطوات الخمسة.
  final int stepIndex;
  final bool isArabic;
  final bool pendingHint;

  static const double _rowHeight = 54;
  static const double _dotSize = 28;

  @override
  Widget build(BuildContext context) {
    final labels = isArabic
        ? orderTrackingStepLabelsAr
        : orderTrackingStepLabelsEn;
    final fraction = stepIndex <= 0 ? 0.0 : stepIndex / (labels.length - 1);
    return Semantics(
      key: const Key('order-tracking-timeline'),
      label: isArabic
          ? 'حالة الطلب: ${stepIndex < 0 ? 'قيد التأكيد' : labels[stepIndex]}'
          : 'Order status: ${stepIndex < 0 ? 'Pending confirmation' : labels[stepIndex]}',
      child: Stack(
        children: [
          // خط الخلفية وخط التقدم الأخضر المتحرك ورا النقاط.
          PositionedDirectional(
            start: (_dotSize - 3) / 2,
            top: _dotSize / 2,
            bottom: _rowHeight - _dotSize / 2,
            width: 3,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: fraction),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return Align(
                      alignment: Alignment.topCenter,
                      child: FractionallySizedBox(
                        key: const Key('order-tracking-progress-fill'),
                        heightFactor: value.clamp(0.0, 1.0),
                        widthFactor: 1,
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: _progressGreen,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              for (var index = 0; index < labels.length; index++)
                SizedBox(
                  height: _rowHeight,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StepDot(
                        done: index <= stepIndex,
                        current: index == stepIndex,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                labels[index],
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(
                                      color: index <= stepIndex
                                          ? AppColors.primaryText
                                          : AppColors.secondaryText,
                                      fontWeight: index == stepIndex
                                          ? FontWeight.w800
                                          : index < stepIndex
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                              ),
                              if (pendingHint && index == 0)
                                Text(
                                  isArabic ? 'الطلب وصل ومستني تأكيد المتجر' : 'Order received, waiting for store confirmation',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppColors.secondaryText,
                                      ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.done, required this.current});

  final bool done;
  final bool current;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      width: _TrackingTimeline._dotSize,
      height: _TrackingTimeline._dotSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? _progressGreen : AppColors.card,
        border: Border.all(
          color: done ? _progressGreen : AppColors.cardBorder,
          width: current ? 3 : 2,
        ),
        boxShadow: current
            ? [
                BoxShadow(
                  color: _progressGreen.withValues(alpha: 0.25),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: done
          ? const Icon(Icons.check, size: 16, color: Colors.white)
          : null,
    );
  }
}

/// ملغي/مرتجع: شارة الحالة فوق + تنبيه، من غير تايملاين تقدم.
class _NoProgressNotice extends StatelessWidget {
  const _NoProgressNotice({required this.status, required this.isArabic});

  final String status;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    final (icon, text) = switch (status) {
      'cancelled' => (
        Icons.cancel_outlined,
        isArabic
            ? 'الطلب ده اتلغى. لو ده مش بطلبك، تواصل مع المتجر على واتساب.'
            : 'This order was cancelled. If that was not you, contact the store on WhatsApp.',
      ),
      'return_requested' => (
        Icons.assignment_return_outlined,
        isArabic
            ? 'تم تسجيل طلب المرتجع، المتجر هيتواصل معاك لترتيب الاستلام.'
            : 'Return requested, the store will contact you to arrange pickup.',
      ),
      'returned' => (
        Icons.assignment_return_outlined,
        isArabic
            ? 'المرتجع تم واستلمنا المنتج.'
            : 'Return completed, we received the item.',
      ),
      _ => (
        Icons.info_outline,
        isArabic
            ? 'حالة الطلب: ${trackingStatusLabel(status, isArabic: true)}'
            : 'Order status: ${trackingStatusLabel(status, isArabic: false)}',
      ),
    };
    return Container(
      key: const Key('order-tracking-no-progress'),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// صف المندوب أسفل الكارت: واتساب/اتصال بيتفعلوا بس مع حالة
/// out_for_delivery ورقم حقيقي؛ غير كده معطلين وبدون بيانات مخترعة.
class _CourierRow extends StatelessWidget {
  const _CourierRow({
    required this.enabled,
    required this.courierPhone,
    required this.status,
    required this.isArabic,
    required this.onWhatsApp,
    required this.onCall,
  });

  final bool enabled;
  final String? courierPhone;
  final String status;
  final bool isArabic;
  final VoidCallback onWhatsApp;
  final VoidCallback onCall;

  String get _subtitle {
    if (enabled) return courierPhone!;
    return switch (status) {
      'delivered' =>
        isArabic ? 'الطلب اتسلم خلاص' : 'This order has been delivered',
      'cancelled' || 'returned' || 'return_requested' =>
        isArabic
            ? 'مفيش مندوب للطلب ده دلوقتي'
            : 'No courier for this order right now',
      _ => isArabic ? 'رقم المندوب هيظهر لما الطلب يبقى في الطريق إليك' : 'The courier number will appear once your order is out for delivery',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const Key('order-tracking-courier'),
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.5),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Icon(
            Icons.person_outline,
            color: enabled ? _progressGreen : AppColors.secondaryText,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isArabic ? 'مندوب التوصيل' : 'Delivery courier',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                _subtitle,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.secondaryText),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _CourierButton(
          buttonKey: const Key('order-tracking-courier-whatsapp'),
          tooltip: isArabic ? 'واتساب المندوب' : 'Courier WhatsApp',
          enabled: enabled,
          filled: true,
          onPressed: onWhatsApp,
          child: SvgPicture.asset(
            'assets/icons/whatsapp.svg',
            width: 20,
            height: 20,
            colorFilter: ColorFilter.mode(
              enabled ? Colors.white : AppColors.secondaryText,
              BlendMode.srcIn,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _CourierButton(
          buttonKey: const Key('order-tracking-courier-call'),
          tooltip: isArabic ? 'اتصال بالمندوب' : 'Call the courier',
          enabled: enabled,
          filled: false,
          onPressed: onCall,
          child: Icon(
            Icons.call_outlined,
            size: 20,
            color: enabled ? AppColors.primary : AppColors.secondaryText,
          ),
        ),
      ],
    );
  }
}

class _CourierButton extends StatelessWidget {
  const _CourierButton({
    required this.buttonKey,
    required this.tooltip,
    required this.enabled,
    required this.filled,
    required this.onPressed,
    required this.child,
  });

  final Key buttonKey;
  final String tooltip;
  final bool enabled;
  final bool filled;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled
            ? (enabled ? _progressGreen : AppColors.background)
            : AppColors.card,
        shape: CircleBorder(
          side: BorderSide(
            color: filled && enabled ? _progressGreen : AppColors.cardBorder,
          ),
        ),
        child: InkWell(
          key: buttonKey,
          customBorder: const CircleBorder(),
          onTap: enabled ? onPressed : null,
          child: SizedBox(width: 44, height: 44, child: Center(child: child)),
        ),
      ),
    );
  }
}
