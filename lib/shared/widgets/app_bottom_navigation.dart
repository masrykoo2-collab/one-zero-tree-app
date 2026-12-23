import 'dart:ui' show ImageFilter;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../design_system/tokens/app_colors.dart';

/// Dock-style floating bottom bar (xevrion-dock look, in Flutter):
/// floating pill, circular icons that magnify when selected/pressed,
/// a little bounce on tap, and a dot under the active item.
/// Same items and actions as before: home, categories, WhatsApp, cart,
/// account.
class AppBottomNavigation extends StatelessWidget {
  static const double categoryPickerClearance = 104;

  const AppBottomNavigation({
    required this.selectedIndex,
    required this.cartCount,
    required this.onSelected,
    super.key,
  });

  final int selectedIndex;
  final int cartCount;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final items = [
      (icon: Icons.home_outlined, label: strings.home),
      (icon: Icons.grid_view_outlined, label: strings.categories),
      (icon: Icons.chat_bubble_outline, label: strings.whatsapp),
      (icon: Icons.shopping_bag_outlined, label: strings.cart),
      (icon: Icons.person_outline, label: strings.account),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card.withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.cardBorder),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var index = 0; index < items.length; index++)
                        Expanded(
                          child: _DockItem(
                            icon: items[index].icon,
                            label: items[index].label,
                            selected: selectedIndex == index,
                            isWhatsApp: index == 2,
                            badgeCount: index == 3 ? cartCount : 0,
                            onTap: () => onSelected(index),
                            key: ValueKey<String>('bottom-navigation-$index'),
                          ),
                        ),
                    ],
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

class _DockItem extends StatefulWidget {
  const _DockItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.isWhatsApp,
    required this.badgeCount,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool isWhatsApp;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  State<_DockItem> createState() => _DockItemState();
}

class _DockItemState extends State<_DockItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce;
  bool _hovered = false;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _bounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  void _tap() {
    if (!MediaQuery.disableAnimationsOf(context)) {
      _bounce.forward(from: 0);
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final color = widget.isWhatsApp
        ? Colors.white
        : selected
        ? AppColors.primary
        : AppColors.secondaryText;
    final magnified = _hovered || _pressed || selected;
    final scale = _pressed
        ? 1.28
        : _hovered
        ? 1.22
        : selected
        ? 1.16
        : 1.0;

    return Semantics(
      button: true,
      selected: selected,
      label: widget.label,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _tap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _bounce,
                builder: (context, child) {
                  // Little dock bounce: up, down, settle.
                  final t = _bounce.value;
                  final dy = t == 0
                      ? 0.0
                      : -10 *
                            (t < 0.45
                                ? Curves.easeOut.transform(t / 0.45)
                                : 1 -
                                      Curves.easeInOut.transform(
                                        (t - 0.45) / 0.55,
                                      ));
                  return Transform.translate(
                    offset: Offset(0, dy),
                    child: child,
                  );
                },
                child: AnimatedScale(
                  scale: scale,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.isWhatsApp
                              ? AppColors.primary
                              : selected
                              ? AppColors.primary.withValues(alpha: 0.14)
                              : magnified
                              ? AppColors.primary.withValues(alpha: 0.08)
                              : AppColors.background.withValues(alpha: 0.65),
                          border: Border.all(
                            color: widget.isWhatsApp
                                ? AppColors.background
                                : AppColors.cardBorder,
                            width: widget.isWhatsApp ? 3 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: magnified ? 0.18 : 0.08,
                              ),
                              blurRadius: magnified ? 14 : 8,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: widget.isWhatsApp
                            ? SvgPicture.asset(
                                'assets/icons/whatsapp.svg',
                                width: 22,
                                height: 22,
                                colorFilter: const ColorFilter.mode(
                                  Colors.white,
                                  BlendMode.srcIn,
                                ),
                              )
                            : Icon(widget.icon, color: color, size: 22),
                      ),
                      if (widget.badgeCount > 0)
                        PositionedDirectional(
                          top: -4,
                          end: -6,
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              widget.badgeCount > 99
                                  ? '99+'
                                  : '${widget.badgeCount}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: AppColors.onPrimary,
                                    fontSize: 9,
                                  ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: widget.isWhatsApp
                      ? AppColors.primary
                      : selected
                      ? AppColors.primary
                      : AppColors.secondaryText,
                  fontWeight: selected || widget.isWhatsApp
                      ? FontWeight.w600
                      : FontWeight.w400,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: selected ? 5 : 0,
                height: 5,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
