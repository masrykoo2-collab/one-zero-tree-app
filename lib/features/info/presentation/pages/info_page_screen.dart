import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../shared/widgets/flow_button.dart';
import '../../data/info_pages.dart';

const _storeLocationUrl = 'https://share.google/ivPTpwgs3GdcCU1I7';

const _socialLinks = <(IconData, String, String, String, String)>[
  (
    Icons.chat_bubble_outline,
    'واتساب',
    'WhatsApp',
    'تواصل مباشر',
    'https://wa.me/message/OQYJTNUZRIOOB1',
  ),
  (
    Icons.facebook_outlined,
    'فيسبوك',
    'Facebook',
    'الصفحة الرسمية',
    'https://web.facebook.com/oneoth3/',
  ),
  (
    Icons.camera_alt_outlined,
    'إنستجرام',
    'Instagram',
    '@oneoth3',
    'https://www.instagram.com/oneoth3',
  ),
  (
    Icons.music_note_outlined,
    'تيك توك',
    'TikTok',
    '@oneoth3',
    'https://www.tiktok.com/@oneoth3?is_from_webapp=1&sender_device=pc',
  ),
  (
    Icons.play_circle_outline,
    'يوتيوب',
    'YouTube',
    '@oneoth',
    'https://www.youtube.com/@oneoth',
  ),
  (
    Icons.location_on_outlined,
    'موقع الفرع',
    'Branch Location',
    'خرائط جوجل',
    _storeLocationUrl,
  ),
];

/// Same content as the website info pages: static INFO_PAGES text, with
/// the DB store_policies body overriding returns/shipping when non-empty
/// (exactly like the website's getDbPolicy fallback).
class InfoPageScreen extends StatefulWidget {
  const InfoPageScreen({required this.slug, super.key});

  final String slug;

  @override
  State<InfoPageScreen> createState() => _InfoPageScreenState();
}

class _InfoPageScreenState extends State<InfoPageScreen> {
  List<String>? _policyParagraphs;

  @override
  void initState() {
    super.initState();
    _loadDbPolicy();
  }

  Future<void> _loadDbPolicy() async {
    if (widget.slug != 'returns' && widget.slug != 'shipping') return;
    try {
      final isAr = Localizations.localeOf(context).languageCode == 'ar';
      final data = await Supabase.instance.client
          .from('store_policies')
          .select('body_ar,body_en')
          .eq('key', widget.slug)
          .eq('is_published', true)
          .maybeSingle();
      final rawBody = data == null ? null : data[isAr ? 'body_ar' : 'body_en'];
      final body = (rawBody as String?)?.trim();
      if (!mounted || body == null || body.isEmpty) return;
      setState(
        () => _policyParagraphs = body
            .split(RegExp(r'\n\s*\n'))
            .where((p) => p.trim().isNotEmpty)
            .toList(),
      );
    } catch (_) {
      // Static website text stays, same fallback as the website.
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final content = infoPages[widget.slug];
    if (content == null) {
      return Center(child: Text(isAr ? 'غير متاح حالياً' : 'Not available'));
    }
    final details = isAr ? content.detailsAr : content.detailsEn;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.medium,
        AppSpacing.medium,
        AppSpacing.xLarge,
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isAr ? 'معلومات المتجر' : 'Store information',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                isAr ? content.titleAr : content.titleEn,
                style: Theme.of(
                  context,
                ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.medium),
              if (_policyParagraphs != null)
                for (final paragraph in _policyParagraphs!) ...[
                  Text(
                    paragraph,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.secondaryText,
                      height: 1.7,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.small),
                ]
              else
                Text(
                  isAr ? content.introAr : content.introEn,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.secondaryText,
                    height: 1.7,
                  ),
                ),
              if (widget.slug == 'contact') ...[
                const SizedBox(height: AppSpacing.large),
                for (final link in _socialLinks) ...[
                  OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse(link.$5),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: Icon(link.$1),
                    label: Text(
                      '${isAr ? link.$2 : link.$3} · ${link.$4}',
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 52),
                      alignment: AlignmentDirectional.centerStart,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.small),
                ],
              ],
              if (widget.slug == 'location') ...[
                const SizedBox(height: AppSpacing.large),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(_storeLocationUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.map_outlined),
                  label: Text(
                    isAr
                        ? 'اضغط هنا لفتح الموقع والاتجاهات على خرائط جوجل'
                        : 'Click here to open directions in Google Maps',
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 52),
                  ),
                ),
              ],
              if (_policyParagraphs == null && details.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.large),
                for (final detail in details) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.medium),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Text(
                      detail,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.secondaryText,
                        height: 1.7,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.small),
                ],
              ],
              const SizedBox(height: AppSpacing.medium),
              FlowButton(
                label: isAr ? 'العودة للرئيسية' : 'Back to home',
                expand: false,
                onPressed: () => context.go('/home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
