import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.onAction,
    this.actionLabel,
    super.key,
  });

  final String title;
  final VoidCallback? onAction;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel ?? strings.viewAll),
          ),
      ],
    );
  }
}
