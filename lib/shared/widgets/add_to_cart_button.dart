import 'package:material_ui/material_ui.dart';

import '../../design_system/tokens/app_colors.dart';

/// Small product-card add button: only «إضافة», then a green ✓
/// after tapping. No icon.
class AddToCartButton extends StatefulWidget {
  const AddToCartButton({
    required this.onAdd,
    required this.enabled,
    super.key,
  });

  final VoidCallback onAdd;
  final bool enabled;

  @override
  State<AddToCartButton> createState() => _AddToCartButtonState();
}

class _AddToCartButtonState extends State<AddToCartButton> {
  bool _added = false;

  void _tap() {
    if (!widget.enabled || _added) return;
    widget.onAdd();
    setState(() => _added = true);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Semantics(
      button: true,
      label: isArabic ? 'إضافة للسلة' : 'Add to cart',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 72,
        height: 34,
        decoration: BoxDecoration(
          color: _added
              ? const Color(0xFF16A34A)
              : widget.enabled
              ? AppColors.primary
              : AppColors.background,
          borderRadius: BorderRadius.circular(999),
          border: widget.enabled
              ? null
              : Border.all(color: AppColors.cardBorder),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.enabled ? _tap : null,
            borderRadius: BorderRadius.circular(999),
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Text(
                  _added
                      ? '✓'
                      : widget.enabled
                      ? (isArabic ? 'إضافة' : 'Add')
                      : (isArabic ? 'نفد' : 'Out'),
                  key: ValueKey<String>(_added ? 'added-check' : 'add-label'),
                  style: TextStyle(
                    color: widget.enabled
                        ? Colors.white
                        : AppColors.secondaryText,
                    fontSize: _added ? 18 : 13,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
