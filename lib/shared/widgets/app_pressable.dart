import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart' show SemanticsSortKey;

import '../../design_system/tokens/app_colors.dart';
import '../../design_system/tokens/app_motion.dart';

class AppPressable extends StatefulWidget {
  const AppPressable({
    required this.child,
    this.onPressed,
    this.enabled = true,
    this.semanticLabel,
    this.semanticSortKey,
    this.borderRadius,
    this.pressScale = AppMotion.pressScale,
    super.key,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final bool enabled;
  final String? semanticLabel;
  final SemanticsSortKey? semanticSortKey;
  final BorderRadius? borderRadius;
  final double pressScale;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _pressed = false;
  bool _showFocus = false;

  @override
  Widget build(BuildContext context) {
    final interactive = widget.enabled && widget.onPressed != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : AppMotion.press;
    final pressed = _pressed && interactive;

    return FocusableActionDetector(
      enabled: interactive,
      onShowFocusHighlight: (value) {
        if (_showFocus != value) setState(() => _showFocus = value);
      },
      child: Semantics(
        button: true,
        enabled: interactive,
        label: widget.semanticLabel,
        sortKey: widget.semanticSortKey,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: interactive
              ? (_) => setState(() => _pressed = true)
              : null,
          onTapUp: interactive ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: interactive
              ? () => setState(() => _pressed = false)
              : null,
          onTap: interactive ? widget.onPressed : null,
          child: AnimatedContainer(
            duration: duration,
            curve: AppMotion.standardCurve,
            foregroundDecoration: _showFocus
                ? BoxDecoration(
                    borderRadius: widget.borderRadius,
                    border: Border.all(color: AppColors.primary, width: 2),
                  )
                : null,
            child: AnimatedScale(
              scale: pressed ? widget.pressScale : 1,
              duration: duration,
              curve: AppMotion.standardCurve,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
