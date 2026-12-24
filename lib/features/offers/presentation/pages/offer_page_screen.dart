import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/cart/presentation/add_to_cart.dart';
import '../../../../features/products/application/catalog_providers.dart';
import '../../../../features/products/domain/entities/product.dart';
import '../../../../shared/widgets/product_card.dart';
import '../../used_iphones.dart';

/// The 4 home promo banners, same slugs as the website /offers pages.
const promoBannerTitles = <String, (String, String)>{
  'earbuds': ('AirPods', 'AirPods'),
  'smart-watches': ('ساعات ذكية', 'Smart watches'),
  'creator-gear': ('منتجات صناعة المحتوى', 'Creator gear'),
  'phone-cases': ('عروض الآيفونات كسر زيرو', 'Used iPhone offers'),
};

/// Dedicated page per promo banner. Its products are chosen per banner in
/// the database table `promo_banner_products` (banner_slug + product_slug
/// + sort_order), so Ahmed can change them from the dashboard/DB with no
/// code change. Empty (or table not applied yet) shows «قريبًا».
class OfferPageScreen extends ConsumerStatefulWidget {
  const OfferPageScreen({required this.slug, super.key});

  final String slug;

  @override
  ConsumerState<OfferPageScreen> createState() => _OfferPageScreenState();
}

enum _TaxFilter { all, taxed, exempt }

class _OfferPageScreenState extends ConsumerState<OfferPageScreen> {
  List<String> _productSlugs = const [];
  bool _loaded = false;
  _TaxFilter _taxFilter = _TaxFilter.all;

  bool _matchesTaxFilter(Product product) {
    if (_taxFilter == _TaxFilter.all) return true;
    String? tax;
    for (final spec in product.specifications) {
      if (spec.labelAr.trim() == 'الضريبة') tax = spec.valueAr.trim();
    }
    final hasTax = tax != null && tax.startsWith('عليه ضريبة');
    return _taxFilter == _TaxFilter.taxed ? hasTax : !hasTax;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await Supabase.instance.client
          .from('promo_banner_products')
          .select('product_slug')
          .eq('banner_slug', widget.slug)
          .eq('is_active', true)
          .order('sort_order');
      if (!mounted) return;
      setState(() {
        _productSlugs = [for (final row in rows) row['product_slug'] as String];
        _loaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final title = promoBannerTitles[widget.slug];
    final byId = {for (final p in ref.watch(productsProvider)) p.id: p};
    final usedIds = {for (final p in usedIphoneProducts) p.id};
    final products = widget.slug == 'phone-cases'
        ? usedIphoneProducts.where(_matchesTaxFilter).toList(growable: false)
        : <Product>[
            for (final slug in _productSlugs)
              // الآيفونات المستعملة لصفحتها بس، حتى لو اتسجلت
              // بالغلط تحت بانر تاني في قاعدة البيانات.
              if (!usedIds.contains(slug) && byId[slug] != null) byId[slug]!,
          ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.medium,
        AppSpacing.medium,
        AppSpacing.xLarge,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title == null ? widget.slug : (isAr ? title.$1 : title.$2),
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (widget.slug == 'phone-cases') ...[
            const SizedBox(height: AppSpacing.medium),
            Wrap(
              spacing: AppSpacing.xSmall,
              runSpacing: AppSpacing.xSmall,
              children: [
                for (final (filter, labelAr, labelEn) in const [
                  (_TaxFilter.all, 'الكل', 'All'),
                  (_TaxFilter.taxed, 'عليها ضريبة', 'With tax'),
                  (_TaxFilter.exempt, 'بدون ضريبة', 'Without tax'),
                ])
                  ChoiceChip(
                    label: Text(isAr ? labelAr : labelEn),
                    selected: _taxFilter == filter,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _taxFilter = filter),
                    selectedColor: AppColors.primary.withValues(alpha: 0.14),
                    side: BorderSide(
                      color: _taxFilter == filter
                          ? AppColors.primary
                          : AppColors.cardBorder,
                    ),
                    labelStyle: TextStyle(
                      color: _taxFilter == filter
                          ? AppColors.primary
                          : AppColors.primaryText,
                      fontWeight: _taxFilter == filter
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.large),
          if (!_loaded && widget.slug != 'phone-cases')
            const Center(child: CircularProgressIndicator())
          else if (products.isEmpty && widget.slug != 'phone-cases')
            Padding(
              padding: const EdgeInsets.only(top: 80),
              child: Column(
                children: [
                  const Icon(
                    Icons.hourglass_empty,
                    size: 56,
                    color: AppColors.secondaryText,
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  Text(
                    isAr ? 'قريبًا' : 'Coming soon',
                    key: const ValueKey<String>('offer-coming-soon'),
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: AppSpacing.small,
                crossAxisSpacing: AppSpacing.small,
                childAspectRatio: 0.47,
              ),
              itemBuilder: (context, index) {
                final product = products[index];
                return ProductCard(
                  product: product,
                  onTap: () => context.push('/products/${product.id}'),
                  onAdd: () => addProductToCart(context, ref, product),
                );
              },
            ),
        ],
      ),
    );
  }
}
