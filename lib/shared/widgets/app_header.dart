import 'package:material_ui/material_ui.dart';

import '../../design_system/tokens/app_colors.dart';
import '../../design_system/tokens/app_spacing.dart';
import 'app_brand_mark.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({
    this.title,
    this.showBack = false,
    this.onBack,
    this.actions = const [],
    this.compact = false,
    super.key,
  });

  final String? title;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget> actions;

  /// هيدر أصغر لصفحة منتجات الكاتيجوري بس (ملاحظة 2): زرار
  /// السهم 40 وأيقونته 20 والعنوان 17 والبادينج الرأسي 8،
  /// بدل 48/24/20/12. باقي الصفحات على الحجم العادي.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: compact ? AppSpacing.xSmall : AppSpacing.small,
      ),
      child: Row(
        children: [
          if (showBack) ...[
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.5),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: onBack ?? () => Navigator.maybePop(context),
                icon: Icon(Icons.arrow_back, size: compact ? 20 : null),
                constraints: compact
                    ? const BoxConstraints.tightFor(width: 40, height: 40)
                    : null,
                padding: compact ? EdgeInsets.zero : null,
                // من غير دول ماتيريال بيفرض حد أدنى 48 لهدف اللمس.
                style: compact
                    ? IconButton.styleFrom(
                        minimumSize: const Size(40, 40),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      )
                    : null,
              ),
            ),
          ],
          Expanded(
            child: title == null
                ? const AppBrandMark()
                : Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: compact
                        ? Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontSize: 17)
                        : Theme.of(context).textTheme.titleLarge,
                  ),
          ),
          ...actions,
        ],
      ),
    );
  }
}
