class HomeBannerContent {
  const HomeBannerContent({
    required this.titleAr,
    required this.titleEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.categoryId,
  });

  final String titleAr;
  final String titleEn;
  final String descriptionAr;
  final String descriptionEn;
  final String categoryId;
}

const homeBanners = <HomeBannerContent>[
  HomeBannerContent(
    titleAr: 'أدواتك، بطريقتك',
    titleEn: 'Your gear, your way',
    descriptionAr: 'اكتشف أساسيات الهاتف وصناعة المحتوى.',
    descriptionEn: 'Discover mobile and creator essentials.',
    categoryId: 'mobile',
  ),
  HomeBannerContent(
    titleAr: 'صوت أوضح لمحتواك',
    titleEn: 'Clearer sound for your content',
    descriptionAr: 'استعرض معدات الصوت والتسجيل.',
    descriptionEn: 'Explore audio and recording gear.',
    categoryId: 'audio',
  ),
  HomeBannerContent(
    titleAr: 'جهّز مساحة الإبداع',
    titleEn: 'Set up your creative space',
    descriptionAr: 'إضاءة وحوامل ضمن كتالوج المعاينة.',
    descriptionEn: 'Lighting and stands in the demo catalog.',
    categoryId: 'creator',
  ),
];
