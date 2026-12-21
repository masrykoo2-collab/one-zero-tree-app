import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../design_system/tokens/app_colors.dart';

class CartBadgeButton extends StatelessWidget {
  const CartBadgeButton({
    required this.count,
    required this.onPressed,
    super.key,
  });

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: AppStrings.of(context).cart,
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(count > 99 ? '99+' : '$count'),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.shopping_bag_outlined),
      ),
    );
  }
}
