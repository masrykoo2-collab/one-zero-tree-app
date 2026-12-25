import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_shadows.dart';

/// Premium glassmorphism material for One Zero Three (visual only).
///
/// Same layout, order and behaviour everywhere it is used; only the
/// surface material changes: translucent gradient fill, a light shiny
/// edge and a soft shadow over the calm brand-tinted background.
///
/// Performance rule: real [BackdropFilter] blur is reserved for a few
/// bounded hero surfaces (top bar, account profile, wallet balance).
/// Long lists (product cards, orders) use [glassDecoration] instead —
/// translucency + edge + shadow with no per-item blur.

/// Glass decoration without blur, for cards inside scrolling lists.
BoxDecoration glassDecoration({
  BorderRadiusGeometry borderRadius = AppRadii.cardBorderRadius,
  bool strong = false,
  Color? tint,
  Color? borderColor,
  bool shadow = true,
}) {
  final base = tint ?? (AppColors.isDark ? const Color(0xFF1B2925) : Colors.white);
  return BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        base.withValues(alpha: strong ? 0.82 : 0.68),
        base.withValues(alpha: strong ? 0.58 : 0.42),
      ],
    ),
    borderRadius: borderRadius,
    border: Border.all(color: borderColor ?? AppColors.glassBorder),
    boxShadow: shadow ? AppShadows.glass : null,
  );
}

/// A single glass surface with real backdrop blur. Keep the blurred
/// area bounded (bars and hero cards), never whole scrolling lists.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    this.padding,
    this.borderRadius = AppRadii.cardBorderRadius,
    this.blur = 16,
    this.strong = false,
    this.tint,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadiusGeometry borderRadius;
  final double blur;
  final bool strong;
  final Color? tint;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius.resolve(Directionality.of(context));
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.glass,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: glassDecoration(
              borderRadius: radius,
              strong: strong,
              tint: tint,
              borderColor: borderColor,
              shadow: false,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Calm, elegant app background: a soft light gradient in the brand's
/// teal family with two faint glows, so glass surfaces have something
/// gentle to refract. Static and cheap (no blur, no animation).
class GlassBackground extends StatelessWidget {
  const GlassBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.glassBackgroundTop,
            AppColors.glassBackgroundMid,
            AppColors.background,
          ],
          stops: [0, 0.45, 1],
        ),
      ),
      child: Stack(
        children: [
          const PositionedDirectional(
            top: -140,
            start: -110,
            child: _Glow(color: AppColors.primary, alpha: 0.13, size: 340),
          ),
          const PositionedDirectional(
            bottom: -160,
            end: -120,
            child: _Glow(color: AppColors.accentOnDark, alpha: 0.11, size: 380),
          ),
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.alpha, required this.size});

  final Color color;
  final double alpha;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
