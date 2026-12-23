import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// FlowButton (21st.dev @xubohuah) in Flutter: pill button with a border
/// and an arrow; on hover/press a black circle expands from the arrow side
/// to fill the button, the text turns white, the arrow slides, and the
/// button shrinks slightly while pressed.
class FlowButton extends StatefulWidget {
  const FlowButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expand = true,
    this.height = 52,
    this.fillColor = const Color(0xFF09090B),
    this.borderColor = const Color(0xFF09090B),
    this.foregroundColor = const Color(0xFF09090B),
    this.backgroundColor = Colors.white,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expand;
  final double height;
  final Color fillColor;
  final Color borderColor;
  final Color foregroundColor;
  final Color backgroundColor;

  @override
  State<FlowButton> createState() => _FlowButtonState();
}

class _FlowButtonState extends State<FlowButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _activating = false;
  Timer? _timer;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;
  bool get _filled => _enabled && (_hovered || _pressed || _activating);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _tap() {
    if (!_enabled || _activating) return;
    setState(() => _activating = true);
    // Let the circle fill first, then run the action.
    _timer = Timer(const Duration(milliseconds: 190), () {
      if (!mounted) return;
      setState(() => _activating = false);
      widget.onPressed!();
    });
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final textColor = _filled ? Colors.white : widget.foregroundColor;
    // arrow_forward auto-mirrors in RTL (matchTextDirection).
    const arrow = Icons.arrow_forward;

    final button = AnimatedScale(
      scale: _pressed && _enabled ? 0.97 : 1,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _enabled ? _tap : null,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: Opacity(
            opacity: _enabled ? 1 : 0.45,
            child: Container(
              height: widget.height,
              decoration: BoxDecoration(
                color: widget.backgroundColor,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: widget.borderColor, width: 1.5),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth.isFinite
                        ? constraints.maxWidth
                        : 220.0;
                    final diameter = width * 2.2;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        // Expanding black circle from the arrow side.
                        AnimatedPositionedDirectional(
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeInOutCubic,
                          end: _filled ? -diameter / 2 + width / 2 : -28,
                          top: widget.height / 2 - diameter / 2,
                          width: _filled ? diameter : 8,
                          height: _filled ? diameter : 8,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.fillColor,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            mainAxisSize: widget.expand
                                ? MainAxisSize.max
                                : MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (widget.isLoading)
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: textColor,
                                  ),
                                )
                              else ...[
                                if (widget.icon != null) ...[
                                  Icon(widget.icon, size: 18, color: textColor),
                                  const SizedBox(width: 8),
                                ],
                                Flexible(
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 250),
                                    style:
                                        Theme.of(context).textTheme.labelLarge
                                            ?.copyWith(
                                              color: textColor,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ) ??
                                        TextStyle(
                                          color: textColor,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                    child: Text(
                                      widget.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                AnimatedSlide(
                                  offset: _filled
                                      ? Offset(rtl ? -0.35 : 0.35, 0)
                                      : Offset.zero,
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOutCubic,
                                  child: Icon(
                                    arrow,
                                    size: 18,
                                    color: textColor,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: widget.expand
          ? SizedBox(width: double.infinity, child: button)
          : button,
    );
  }
}
