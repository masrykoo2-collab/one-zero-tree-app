import 'package:material_ui/material_ui.dart';

import '../../design_system/tokens/app_colors.dart';
import '../../design_system/tokens/app_spacing.dart';

class BrandChip extends StatelessWidget {
  const BrandChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.small),
      shape: const StadiumBorder(
        side: BorderSide(color: AppColors.glassBorder),
      ),
      backgroundColor: AppColors.glassFill,
      selectedColor: AppColors.primary.withValues(alpha: 0.1),
      labelStyle: TextStyle(
        color: selected ? AppColors.primary : AppColors.secondaryText,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
    );
  }
}
