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
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: compact ? AppSpacing.xSmall / 2 : AppSpacing.small,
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
                icon: const Icon(Icons.arrow_back),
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
                        ? Theme.of(context).textTheme.titleMedium
                        : Theme.of(context).textTheme.titleLarge,
                  ),
          ),
          ...actions,
        ],
      ),
    );
  }
}
