import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../design_system/tokens/app_colors.dart';
import '../../design_system/tokens/app_spacing.dart';

class ProductPrice extends StatelessWidget {
  const ProductPrice({
    required this.amount,
    this.emphasized = false,
    super.key,
  });

  final int amount;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final price = NumberFormat.decimalPattern(locale).format(amount);
    return FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(child: Text(
          price,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: emphasized
              ? Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                )
              : Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: AppColors.primary),
        )),
        const SizedBox(width: AppSpacing.xSmall / 2),
        Text(
          strings.price,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: AppColors.secondaryText),
        ),
      ],
    ));
  }
}
