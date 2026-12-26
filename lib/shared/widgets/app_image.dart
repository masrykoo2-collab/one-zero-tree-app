import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../design_system/tokens/app_colors.dart';

class AppImage extends StatelessWidget {
  const AppImage({
    required this.imageUrl,
    this.aspectRatio = 1,
    this.fit = BoxFit.cover,
    this.icon = Icons.image_outlined,
    this.memCacheWidth = 800,
    super.key,
  });

  final String? imageUrl;
  final double aspectRatio;
  final BoxFit fit;
  final IconData icon;
  final int memCacheWidth;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: url == null || url.isEmpty
            ? _ImagePlaceholder(icon: icon)
            : CachedNetworkImage(
                imageUrl: url,
                fit: fit,
                memCacheWidth: memCacheWidth,
                placeholder: (context, url) => const _ImagePlaceholder(
                  icon: Icons.image_outlined,
                  loading: true,
                ),
                errorWidget: (context, url, error) =>
                    _ImagePlaceholder(icon: icon),
              ),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({required this.icon, this.loading = false});

  final IconData icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 88 || constraints.maxWidth < 80;
        return ColoredBox(
          color: AppColors.background,
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : compact
                ? Icon(icon, size: 22, color: AppColors.secondaryText)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 32, color: AppColors.secondaryText),
                      const SizedBox(height: 6),
                      Text(
                        strings.isArabic
                            ? 'الصورة لاحقًا'
                            : 'Image coming later',
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: AppColors.secondaryText),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
