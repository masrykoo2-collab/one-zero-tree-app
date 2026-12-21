import 'package:material_ui/material_ui.dart';

import '../../design_system/tokens/app_spacing.dart';
import 'app_brand_mark.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({
    this.title,
    this.showBack = false,
    this.onBack,
    this.actions = const [],
    super.key,
  });

  final String? title;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: AppSpacing.small,
      ),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: onBack ?? () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back),
            ),
          Expanded(
            child: title == null
                ? const AppBrandMark()
                : Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
          ),
          ...actions,
        ],
      ),
    );
  }
}
