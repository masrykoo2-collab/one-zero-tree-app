import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/components/glass_surface.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/cart/presentation/add_to_cart.dart';
import '../../../../features/notifications/notification_service.dart';
import '../../../../features/products/application/catalog_providers.dart';
import '../../../../features/products/domain/entities/product.dart';
import '../../../../features/products/domain/entities/product_content.dart';
import '../../../../shared/widgets/responsive_content.dart';
import '../widgets/home_empty_state.dart';
import '../widgets/home_product_card.dart';
import '../widgets/home_section_header.dart';

/// Home screen matching the One Zero Three website (mobile):
/// header with logo/search/language, hero slider, brand statement,
/// category grid, partners, seasonal banner, exclusive offers, footer.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _notifications = NotificationService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _askNotificationsOnFirstOpen();
    });
  }

  Future<void> _askNotificationsOnFirstOpen() async {
    if (!await _notifications.shouldAskOnFirstOpen() || !mounted) return;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final enable = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.notifications_active_outlined),
        title: Text(isArabic ? 'فعّل الإشعارات' : 'Enable notifications'),
        content: Text(
          isArabic
              ? 'هنبعتلك العروض وحالة طلبك أول بأول. تقدر تقفلها في أي وقت من إعدادات الموبايل.'
              : 'Get offers and order updates. You can turn them off anytime in phone settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(isArabic ? 'مش دلوقتي' : 'Not now'),
          ),
          FilledButton(
            key: const ValueKey<String>('enable-notifications'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(isArabic ? 'تفعيل الإشعارات' : 'Enable'),
          ),
        ],
      ),
    );
    if (enable != true) {
      await _notifications.markAsked();
      return;
    }
    final result = await _notifications.requestAndRegister();
    if (!mounted) return;
    final message = switch (result.status) {
      NotificationSetupStatus.grantedAndRegistered =>
        isArabic ? 'الإشعارات اتفعّلت والجهاز اتسجل' : 'Notifications enabled',
      NotificationSetupStatus.grantedLocalOnly =>
        isArabic
            ? 'الإشعارات اتفعّلت، وتسجيل الجهاز هيكمل قريب'
            : 'Notifications enabled; device registration will finish soon',
      NotificationSetupStatus.denied =>
        isArabic
            ? 'الإشعارات مقفولة من إعدادات الموبايل'
            : 'Notifications are off',
      _ =>
        isArabic
            ? 'الإشعارات لسه بتتجهز، هنفعّلها في تحديث قريب'
            : 'Notifications are being prepared',
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final categories = ref.watch(categoriesProvider);
    final products = ref.watch(productsProvider);
    final catalogLoading = ref.watch(catalogLoadingProvider);
    final homeLists = ref.watch(homeProductListsProvider);
    // ريلات الهوم: اختيار الداشبورد اليدوي بترتيبه لو موجود،
    // وإلا الترتيب التلقائي الحالي لكل ريل.
    final newArrivals = resolveHomeRailProducts(
      products: products,
      manualSlugs: homeLists.newArrivals,
      automatic: automaticNewArrivals(products),
    );
    final bestSellers = resolveHomeRailProducts(
      products: products,
      manualSlugs: homeLists.bestSellers,
      automatic: automaticBestSellers(products),
    );
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return ResponsiveContent(
        maxWidth: 960,
        padding: EdgeInsets.zero,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.small),
                child: _HeroSlider(),
              ),
              const SizedBox(height: AppSpacing.medium),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.medium),
                child: _BrandStatement(),
              ),
              const SizedBox(height: AppSpacing.large),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.categoriesTitle,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isArabic
                          ? 'كل فئات الموبايل وصناعة المحتوى'
                          : 'All mobile & content-creation categories',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              if (categories.isEmpty && catalogLoading)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.large),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (categories.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.medium),
                  child: HomeEmptyState(
                    title: strings.homeCategoriesEmptyTitle,
                    message: strings.homeCategoriesEmptyBody,
                    icon: Icons.category_outlined,
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                  ),
                  child: _CategoryGrid(isArabic: isArabic),
                ),
              const SizedBox(height: AppSpacing.xLarge),
              _Partners(isArabic: isArabic),
              const SizedBox(height: AppSpacing.large),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                child: ClipRRect(
                  borderRadius: AppRadii.cardBorderRadius,
                  child: _NetImage(
                    'https://wan-zero-three.vercel.app/images/homepage/WhiteFriday.webp',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xLarge),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? 'عروض مختارة' : 'Selected offers',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isArabic ? 'تشكيلة العروض الحصرية' : 'Exclusive offers',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                child: _OffersGrid(isArabic: isArabic),
              ),
              const SizedBox(height: AppSpacing.xLarge),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                child: HomeSectionHeader(
                  title: strings.newArrivals,
                  onAction: () => context.go('/categories'),
                  actionKey: const ValueKey<String>('home-products-view-all'),
                ),
              ),
              if (products.isEmpty && catalogLoading)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.large),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (products.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.medium),
                  child: HomeEmptyState(
                    title: strings.homeProductsEmptyTitle,
                    message: strings.homeProductsEmptyBody,
                    icon: Icons.inventory_2_outlined,
                  ),
                )
              else
                _ProductRail(
                  key: const ValueKey<String>('home-new-arrivals-rail'),
                  products: newArrivals,
                ),
              // ريل الأكثر مبيعًا تحت وصل حديثًا في آخر الهوم،
              // وبيختفي لو مفيش منتجات له (لا اختيار يدوي ولا
              // منتجات معلّمة الأكثر مبيعًا).
              if (bestSellers.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xLarge),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                  ),
                  child: HomeSectionHeader(
                    title: strings.sortBestSeller,
                    onAction: () => context.go('/categories'),
                    actionKey: const ValueKey<String>(
                      'home-best-sellers-view-all',
                    ),
                  ),
                ),
                _ProductRail(
                  key: const ValueKey<String>('home-best-sellers-rail'),
                  products: bestSellers,
                ),
              ],
              const SizedBox(height: AppSpacing.large),
              _Footer(isArabic: isArabic),
            ],
          ),
        ),
    );
  }
}

/// ريل منتجات أفقي في الهوم (وصل حديثًا/الأكثر مبيعًا) بنفس
/// كارت ومقاسات الريل الأصلي.
class _ProductRail extends ConsumerWidget {
  const _ProductRail({required this.products, super.key});

  final List<Product> products;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 398,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.xSmall,
        ),
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacing.small),
        itemBuilder: (context, index) {
          final product = products[index];
          return SizedBox(
            width: 214,
            child: HomeProductCard(
              product: product,
              onTap: () => context.push('/products/${product.id}'),
              onAdd: () => addProductToCart(context, ref, product),
            ),
          );
        },
      ),
    );
  }
}

/// صورة شبكة بـfallback مصمم (ملاحظة أشرف 2026-12-24): الهيرو كان
/// بيظهر فاضي بأيقونة مكانية في السكرينشوت لأن بيئة الاختبار ما
/// بتحمّلش صور الشبكة. الصورة الحقيقية هي الأساس، ولو ما اتحملتش
/// (تحميل أو خطأ) بيظهر سطح زجاجي بتدرّج ألوان البراند وعنوان
/// القسم وكلام توضيحي صغير — مش فراغ ولا أيقونة لوحدها.
class _NetImage extends StatelessWidget {
  const _NetImage(this.url, {this.fit, this.fallbackTitle});
  final String url;
  final BoxFit? fit;

  /// عنوان يظهر في الـfallback (اسم قسم السلايد مثلًا).
  final String? fallbackTitle;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: fit,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) return child;
        return _NetImageFallback(title: fallbackTitle, loading: true);
      },
      errorBuilder: (context, error, stackTrace) =>
          _NetImageFallback(title: fallbackTitle, loading: false),
    );
  }
}

class _NetImageFallback extends StatelessWidget {
  const _NetImageFallback({required this.title, required this.loading});
  final String? title;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final textTheme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        // أماكن صغيرة (لوجوهات الشركاء): تدرّج وأيقونة بس، من غير
        // كلام يزحم أو يفيض.
        final compact =
            constraints.maxWidth < 170 ||
            (constraints.hasBoundedHeight && constraints.maxHeight < 150);
        final content = Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFFD9EFEC), Color(0xFFF6FAF9)],
                ),
              ),
            ),
            PositionedDirectional(
              top: -36,
              end: -36,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.10),
                ),
              ),
            ),
            PositionedDirectional(
              bottom: -48,
              start: -24,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accentOnDark.withValues(alpha: 0.14),
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: EdgeInsets.all(
                  compact ? AppSpacing.xSmall : AppSpacing.medium,
                ),
                // FittedBox: الـfallback ما يفيضش أبدًا في أماكن ضيقة.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: compact ? 40 : 56,
                        height: compact ? 40 : 56,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.glassBorder),
                        ),
                        child: loading
                            ? const Padding(
                                padding: EdgeInsets.all(14),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.primary,
                                ),
                              )
                            : Icon(
                                Icons.storefront_outlined,
                                color: AppColors.primary,
                                size: compact ? 20 : 28,
                              ),
                      ),
                      if (!compact) ...[
                        const SizedBox(height: AppSpacing.small),
                        Text(
                          title ?? 'One Zero Three',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryHover,
                          ),
                        ),
                        const SizedBox(height: 2),
                        // الكلام التوضيحي بخط صغير (طلب أحمد 2026-12-24).
                        Text(
                          loading
                              ? (isArabic
                                    ? 'الصورة بتتحمّل…'
                                    : 'Loading image…')
                              : (isArabic
                                    ? 'الصورة مش متاحة دلوقتي، دوس للتصفح'
                                    : 'Image unavailable, tap to browse'),
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
        // بانر من غير ارتفاع محدد (WhiteFriday): ارتفاع ثابت للـfallback
        // عشان ما ينهارش لصفر لو الصورة وقعت.
        return constraints.hasBoundedHeight
            ? content
            : SizedBox(height: 150, child: content);
      },
    );
  }
}

class _HeroSlider extends StatefulWidget {
  const _HeroSlider();
  @override
  State<_HeroSlider> createState() => _HeroSliderState();
}

class _HeroSliderState extends State<_HeroSlider> {
  // Start deep in a virtual list so swiping loops endlessly both ways.
  static const _initialPage = 3000;
  final _controller = PageController(
    viewportFraction: 0.72,
    initialPage: _initialPage,
  );
  int _page = 0;
  // (image, category slug, fallback title ar, fallback title en) —
  // tapping a slide opens its category directly.
  static const _slides = [
    (
      'https://wan-zero-three.vercel.app/images/homepage/Slider1.webp',
      'airpods-earbuds',
      'ايربودز وسماعات',
      'Earbuds & headphones',
    ),
    (
      'https://wan-zero-three.vercel.app/images/homepage/Slider2.png',
      'lighting-photography',
      'إضاءة وتصوير',
      'Lighting & photography',
    ),
    (
      'https://wan-zero-three.vercel.app/images/homepage/Slider3.png',
      'lighting-photography',
      'إضاءة وتصوير',
      'Lighting & photography',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1080 / 1242,
          child: PageView.builder(
            controller: _controller,
            onPageChanged: (i) => setState(() => _page = i % _slides.length),
            itemBuilder: (context, index) {
              final slide = _slides[index % _slides.length];
              return AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  var delta = 0.0;
                  if (_controller.position.hasContentDimensions) {
                    delta =
                        (_controller.page ?? _initialPage.toDouble()) - index;
                  }
                  final distance = delta.abs().clamp(0.0, 1.0);
                  // Coverflow: centre card straight and full size,
                  // neighbours tilt in 3D, shrink and fade.
                  final rotateY = delta.clamp(-1.0, 1.0) * 0.75;
                  final scale = 1 - distance * 0.14;
                  final opacity = 1 - distance * 0.35;
                  return Opacity(
                    opacity: opacity,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..rotateY(rotateY)
                        ..scaleByDouble(scale, scale, 1, 1),
                      child: child,
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: GestureDetector(
                    key: ValueKey<String>('hero-slide-${slide.$2}'),
                    onTap: () =>
                        context.push('/categories/${slide.$2}/products'),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: _NetImage(
                        slide.$1,
                        fit: BoxFit.cover,
                        fallbackTitle:
                            Localizations.localeOf(context).languageCode == 'ar'
                            ? slide.$3
                            : slide.$4,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _slides.length; i++)
              GestureDetector(
                onTap: () {
                  final current = _controller.page?.round() ?? _initialPage;
                  var target = current - (current % _slides.length) + i;
                  if ((target - current).abs() > 1) {
                    target += target > current
                        ? -_slides.length
                        : _slides.length;
                  }
                  _controller.animateToPage(
                    target,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: i == _page ? 22 : 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: i == _page
                        ? AppColors.primary
                        : AppColors.secondaryText.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _BrandStatement extends StatelessWidget {
  const _BrandStatement();
  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.all(AppSpacing.medium),
      decoration: glassDecoration(
        borderRadius: BorderRadius.circular(20),
        tint: const Color(0xFFD9EFEC),
        strong: true,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.verified, color: AppColors.primary, size: 22),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  isArabic
                      ? 'One Zero Three أفضل سعر في مصر'
                      : 'One Zero Three — best price in Egypt',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryHover,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // كلام توضيحي: درجة صغيرة من الثيم (bodySmall) تحت العنوان.
          Text(
            isArabic
                ? 'إكسسوارات الموبايلات من الصين والإمارات.'
                : 'Mobile accessories from China and the UAE.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.secondaryText),
          ),
        ],
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.isArabic});
  final bool isArabic;

  static const _items = <(IconData, String, String, String?)>[
    (Icons.computer_outlined, 'كمبيوتر', 'Computer', 'computer'),
    (Icons.speaker_outlined, 'سبيكر', 'Speakers', 'speakers'),
    (Icons.electrical_services_outlined, 'شواحن', 'Chargers', 'chargers'),
    (Icons.cable_outlined, 'كابلات', 'Cables', 'cables'),
    (Icons.watch_outlined, 'ساعات ذكية', 'Smart watches', 'smart-watches'),
    (
      Icons.battery_charging_full_outlined,
      'باور بنك',
      'Power bank',
      'power-bank',
    ),
    (Icons.earbuds_outlined, 'ايربودز', 'Earbuds', 'airpods-earbuds'),
    (Icons.headphones_outlined, 'هيدفون', 'Headphones', 'headphones'),
    (
      Icons.lightbulb_outlined,
      'إضاءة وتصوير',
      'Lighting',
      'lighting-photography',
    ),
    (Icons.phone_iphone_outlined, 'هولدر', 'Holders', 'holders'),
    (Icons.smartphone_outlined, 'آيفون كسر زيرو', 'Used iPhone', 'phone-cases'),
    (Icons.sports_esports_outlined, 'جيمنج', 'Gaming', 'gaming'),
    (Icons.grid_view_outlined, 'أخرى', 'Other', 'other'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.small,
        vertical: AppSpacing.medium,
      ),
      decoration: glassDecoration(borderRadius: BorderRadius.circular(24)),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: AppSpacing.medium,
          crossAxisSpacing: AppSpacing.xSmall,
          childAspectRatio: 0.74,
        ),
        itemBuilder: (context, index) {
          final (icon, ar, en, categoryId) = _items[index];
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => categoryId == null
                ? context.go('/categories')
                : categoryId == 'phone-cases'
                ? context.push('/offers/phone-cases')
                : context.push('/categories/$categoryId/products'),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  child: Icon(icon, color: AppColors.primaryText, size: 26),
                ),
                const SizedBox(height: 6),
                Text(
                  isArabic ? ar : en,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Partners extends StatelessWidget {
  const _Partners({required this.isArabic});
  final bool isArabic;
  static const _logos = [
    'https://wan-zero-three.vercel.app/images/partners/oraimo.png',
    'https://wan-zero-three.vercel.app/images/partners/xiaomi.png',
    'https://wan-zero-three.vercel.app/images/partners/general.png',
    'https://wan-zero-three.vercel.app/images/partners/samsung.png',
    'https://wan-zero-three.vercel.app/images/partners/apple.png',
    'https://wan-zero-three.vercel.app/images/partners/anker.png',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          isArabic ? 'شركاء النجاح' : 'Success partners',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          'Selected brands',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.secondaryText),
        ),
        const SizedBox(height: AppSpacing.small),
        SizedBox(
          height: 76,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            scrollDirection: Axis.horizontal,
            itemCount: _logos.length,
            separatorBuilder: (context, index) =>
                const SizedBox(width: AppSpacing.small),
            itemBuilder: (context, index) => Container(
              width: 132,
              padding: const EdgeInsets.all(AppSpacing.small),
              decoration: glassDecoration(
                borderRadius: BorderRadius.circular(16),
              ),
              child: _NetImage(_logos[index], fit: BoxFit.contain),
            ),
          ),
        ),
      ],
    );
  }
}

class _OffersGrid extends StatelessWidget {
  const _OffersGrid({required this.isArabic});
  final bool isArabic;
  // Same 4 promo banners as the website, each opens its own page.
  static const _offers = [
    (
      'creator-gear',
      'https://wan-zero-three.vercel.app/images/homepage/offer1.webp',
    ),
    (
      'earbuds',
      'https://wan-zero-three.vercel.app/images/homepage/offer2.webp',
    ),
    (
      'smart-watches',
      'https://wan-zero-three.vercel.app/images/homepage/offer4.webp',
    ),
    (
      'phone-cases',
      'https://wan-zero-three.vercel.app/images/homepage/offer3.webp',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _offers.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.small,
        crossAxisSpacing: AppSpacing.small,
        childAspectRatio: 0.78,
      ),
      itemBuilder: (context, index) => InkWell(
        key: ValueKey<String>('promo-banner-${_offers[index].$1}'),
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/offers/${_offers[index].$1}'),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _NetImage(_offers[index].$2, fit: BoxFit.cover),
              Positioned(
                left: AppSpacing.small,
                right: AppSpacing.small,
                bottom: AppSpacing.small,
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/offers/${_offers[index].$1}'),
                  icon: const Icon(Icons.arrow_back, size: 16),
                  label: Text(isArabic ? 'شوف العرض' : 'See offer'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.accentOnDark),
                    backgroundColor: Colors.black.withValues(alpha: 0.25),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.isArabic});
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.w800);
    final linkStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: AppColors.secondaryText);
    // Same link groups as the website footer (footer-links.ts).
    final groups = <(String, List<(String, String)>)>[
      (
        isArabic ? 'السياسات والخدمات' : 'Policies and services',
        [
          (
            'returns',
            isArabic ? 'شروط الاستبدال والاسترجاع' : 'Returns & Exchanges',
          ),
          ('shipping', isArabic ? 'شروط الشحن' : 'Shipping Terms'),
          (
            'after-sales',
            isArabic ? 'خدمة ما بعد البيع' : 'After-Sales Service',
          ),
          ('privacy', isArabic ? 'سياسة الخصوصية' : 'Privacy Policy'),
          ('data-deletion', isArabic ? 'حذف البيانات' : 'Data Deletion'),
        ],
      ),
      (
        isArabic ? 'عن المتجر' : 'About the store',
        [
          ('contact', isArabic ? 'تواصل معنا' : 'Contact Us'),
          ('about', isArabic ? 'إحنا مين' : 'About Us'),
          ('location', isArabic ? 'اللوكيشن' : 'Store Location'),
        ],
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final group in groups)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(group.$1, style: titleStyle),
                  const SizedBox(height: 6),
                  for (final link in group.$2)
                    InkWell(
                      key: ValueKey<String>('footer-info-${link.$1}'),
                      onTap: () => context.push('/info/${link.$1}'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(link.$2, style: linkStyle),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
