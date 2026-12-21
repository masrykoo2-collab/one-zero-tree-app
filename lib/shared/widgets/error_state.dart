import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../design_system/tokens/app_spacing.dart';
import 'primary_button.dart';

class ErrorState extends StatelessWidget {
  const ErrorState({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.large),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            strings.errorTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.medium),
          PrimaryButton(label: strings.retry, onPressed: onRetry),
        ],
      ),
    );
  }
}
