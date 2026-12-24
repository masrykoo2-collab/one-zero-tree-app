import 'package:material_ui/material_ui.dart';

class AppStrings {
  const AppStrings._(this.isArabic);

  factory AppStrings.of(BuildContext context) {
    return AppStrings._(Localizations.localeOf(context).languageCode == 'ar');
  }

  final bool isArabic;

  String _text(String arabic, String english) => isArabic ? arabic : english;

  String get appName => _text('وان زيرو ثري', 'One Zero Three');
  String get tagline => _text(
    'إكسسوارات الهاتف ومعدات صناعة المحتوى',
    'Mobile accessories & creator gear',
  );
  String get home => _text('الرئيسية', 'Home');
  String get categories => _text('الفئات', 'Categories');
  String get whatsapp => 'WhatsApp';
  String get cart => _text('السلة', 'Cart');
  String get account => _text('حسابي', 'Account');
  String get search => _text('بحث', 'Search');
  String get searchHint => _text('ابحث عن المنتجات...', 'Search products...');
  String get searchPopular => _text('عمليات بحث شائعة', 'Popular searches');
  String get newArrivals => _text('وصل حديثًا', 'New arrivals');
  String get viewAll => _text('عرض الكل', 'View all');
  String get creators => _text('اختيارات صنّاع المحتوى', 'Creator essentials');
  String get partners => _text('شركاؤنا', 'Our partners');
  String get categoriesTitle => _text('تسوّق حسب الفئة', 'Shop by category');
  String get browseCategories => _text('تصفح الفئات', 'Browse categories');
  String get allCategories => _text('جميع الفئات', 'All categories');
  String get homeCategoriesEmptyTitle =>
      _text('لا توجد فئات متاحة حاليًا', 'No categories available yet');
  String get homeCategoriesEmptyBody => _text(
    'ستظهر الفئات هنا عند توفير بيانات المتجر.',
    'Categories will appear here when store data is available.',
  );
  String get homeProductsEmptyTitle =>
      _text('لا توجد منتجات للعرض حاليًا', 'No products to show yet');
  String get homeProductsEmptyBody => _text(
    'ستظهر المنتجات بعد ربط كتالوج المتجر.',
    'Products will appear when the store catalog is connected.',
  );
  String get partnerAssetsPending => _text(
    'ستظهر شعارات الشركاء بعد توفير الأصول المعتمدة.',
    'Partner logos will appear when approved brand assets are available.',
  );
  String get exploreCategory => _text('استكشف الفئة', 'Explore category');
  String homeSlideLabel(int number, int total) =>
      _text('الشريحة $number من $total', 'Slide $number of $total');
  String get products => _text('المنتجات', 'Products');
  String get details => _text('تفاصيل المنتج', 'Product details');
  String get description => _text('الوصف', 'Description');
  String get specifications => _text('المواصفات', 'Specifications');
  String get videoReview => _text('مراجعة فيديو', 'Video review');
  String get inStock => _text('متوفر', 'In stock');
  String get outOfStock => _text('نفد المخزون', 'Out of stock');
  String get quantityLimit =>
      _text('الحد الأقصى للكمية 99.', 'The maximum quantity is 99.');
  String get addToCart => _text('أضف إلى السلة', 'Add to cart');
  String get addedToCart => _text('تمت الإضافة إلى السلة', 'Added to cart');
  String get chooseBrand => _text('العلامة التجارية', 'Brand');
  String get allBrands => _text('الكل', 'All');
  String get price => _text('ج.م', 'EGP');
  String get demoNotice => _text(
    'بيانات المنتجات والأسعار والمخزون تجريبية',
    'Demo products, stock, and prices',
  );
  String get emptyCartTitle => _text('سلتك فارغة', 'Your cart is empty');
  String get emptyCartBody => _text(
    'اكتشف المنتجات وأضف ما يناسبك.',
    'Browse the catalog to add items.',
  );
  String get browseProducts => _text('استكشف المنتجات', 'Browse products');
  String get quantity => _text('الكمية', 'Quantity');
  String get subtotal => _text('المجموع الفرعي', 'Subtotal');
  String get delivery => _text('الشحن', 'Shipping');
  String get signOut => _text('تسجيل الخروج', 'Sign out');
  String get similarProducts => _text('منتجات مشابهة', 'Similar products');
  String get askWhatsapp => _text('استفسر على واتساب', 'Ask on WhatsApp');
  String get sortAll => _text('الكل', 'All');
  String get sortBestSeller => _text('الأكثر مبيعًا', 'Best sellers');
  String get sortUnder500 => _text('تحت 500 ج', 'Under 500 EGP');
  String get sortLowest => _text('الأقل سعرًا', 'Lowest price');
  String get calculatedLater => _text('يحدد لاحقًا', 'Calculated later');
  String get total => _text('الإجمالي', 'Total');
  String get remove => _text('حذف', 'Remove');
  String get checkout => _text('متابعة الطلب', 'Continue to checkout');
  String get checkoutTitle => _text('إتمام الطلب', 'Checkout');
  String get contactDetails => _text('بيانات التواصل', 'Contact details');
  String get fullName => _text('الاسم بالكامل', 'Full name');
  String get phoneNumber => _text('رقم الهاتف', 'Phone number');
  String get governorate => _text('المحافظة', 'Governorate');
  String get area => _text('المنطقة', 'Area');
  String get chooseGovernorate => _text('اختار المحافظة', 'Choose governorate');
  String get chooseArea => _text('اختار المنطقة', 'Choose area');
  String get address => _text('العنوان', 'Address');
  String get detailedAddress => _text('العنوان بالتفصيل', 'Detailed address');
  String get detailedAddressHint =>
      _text('شارع، عمارة، شقة، دور', 'Street, building, flat, floor');
  String get notes =>
      _text('ملحوظة للمندوب (اختياري)', 'Courier note (optional)');
  String get courierNoteHint => _text(
    'مثال: كلمني قبل ما توصل، أو رقم تاني للتواصل',
    'Example: call before arriving, or another contact number',
  );
  String get saveAsDefaultAddress =>
      _text('حفظ العنوان ده كعنوان افتراضي', 'Save this as my default address');
  String get sendOrder =>
      _text('إرسال الطلب عبر واتساب', 'Send order on WhatsApp');
  String get requiredField =>
      _text('هذا الحقل مطلوب', 'This field is required');
  String get invalidPhone =>
      _text('أدخل رقم هاتف صحيحًا', 'Enter a valid phone number');
  String get whatsappNotConfigured => _text(
    'رقم واتساب المتجر غير مهيأ في هذا الإصدار.',
    'Store WhatsApp is not configured in this build.',
  );
  String get draftSaved => _text('حُفظ طلبك.', 'Your order was saved.');
  String get searchResults => _text('نتائج البحث', 'Search results');
  String get noResults => _text('لا توجد نتائج مطابقة', 'No matching results');
  String get tryAnotherSearch =>
      _text('جرّب كلمة بحث أخرى.', 'Try a different search term.');
  String get categoryCountDemo => _text('منتج', 'products');
  String get soon => _text('قريبًا', 'Coming soon');
  String get productUnavailable =>
      _text('المنتج غير متاح', 'Product unavailable');
  String get creatorsDescription => _text(
    'معدات عملية تساعدك على صناعة محتوى أفضل.',
    'Tools to help you create with confidence.',
  );
  String get creatorAudio => _text('صوت', 'Audio');
  String get creatorStands => _text('حوامل', 'Stands');
  String get creatorLighting => _text('إضاءة', 'Lighting');
  String get searchTermMic => _text('ميكروفون', 'Microphone');
  String get searchTermAudio => _text('صوت', 'Audio');
  String get searchTermTripod => _text('حامل', 'Tripod');
  String get searchTermLight => _text('إضاءة', 'Lighting');
  String get trackOrder => _text('تتبع الطلب', 'Track order');
  String get orderNumber => _text('رقم الطلب', 'Order number');
  String get track => _text('تتبع', 'Track');
  String get trackingNotConfigured => _text(
    'خدمة تتبع الطلبات غير مربوطة بعد.',
    'Order tracking is not connected yet.',
  );
  String get orderReceived => _text('تم استلام الطلب', 'Order received');
  String get orderConfirmed => _text('تم التأكيد', 'Confirmed');
  String get orderPreparing => _text('جاري التجهيز', 'Preparing');
  String get orderWithCarrier =>
      _text('في شركة الشحن', 'With the shipping company');
  String get orderOutForDelivery => _text('في الطريق إليك', 'Out for delivery');
  String get orderDelivered => _text('تم التوصيل', 'Delivered');
  String get guestTitle => _text('مرحبًا بك', 'Welcome');
  String get guestDescription => _text(
    'تابع طلباتك واحفظ منتجاتك المفضلة.',
    'Track orders and save favorites.',
  );
  String get continueAsGuest => _text('المتابعة كضيف', 'Continue as guest');
  String get googleSignInUnavailable =>
      _text('الدخول بحساب Google', 'Sign in with Google');
  String get myOrders => _text('طلباتي', 'My orders');
  String get walletTitle => _text('محفظتي', 'My wallet');
  String get walletBalance => _text('رصيد المحفظة', 'Wallet balance');
  String get walletAddBalance => _text('إضافة رصيد', 'Add balance');
  String get walletCodeLabel => _text('كود إضافة الرصيد', 'Balance code');
  String get walletCodeHint =>
      _text('اكتب الكود (6 خانات)', 'Enter the code (6 characters)');
  String get walletTransactions => _text('آخر الحركات', 'Recent activity');
  String get walletNoTransactions =>
      _text('لسه مفيش حركات في محفظتك.', 'No wallet activity yet.');
  String get walletUnavailable =>
      _text('المحفظة لسه مش متاحة دلوقتي.', 'The wallet is not available yet.');
  String get walletUseBalance =>
      _text('استخدام رصيد المحفظة', 'Use wallet balance');
  String get walletDiscount => _text('خصم المحفظة', 'Wallet discount');
  String get walletTotalAfterDiscount =>
      _text('الإجمالي بعد خصم المحفظة', 'Total after wallet discount');
  String get favorites => _text('المفضلة', 'Favorites');
  String get language => _text('اللغة', 'Language');
  String get arabic => _text('العربية', 'Arabic');
  String get english => _text('English', 'English');
  String get contactUs => _text('تواصل معنا', 'Contact us');
  String get noFavorites => _text('لا توجد منتجات مفضلة', 'No favorites yet');
  String get accountGuest => _text('تتصفح كضيف', 'Browsing as guest');
  String get heroTitle => _text('أدواتك، بطريقتك', 'Your gear, your way');
  String get heroDescription => _text(
    'اكتشف أساسيات الهاتف وصناعة المحتوى.',
    'Discover mobile and creator essentials.',
  );
  String get heroCreatorTitle =>
      _text('صوت أوضح لمحتواك', 'Clearer sound for your content');
  String get heroCreatorDescription => _text(
    'استعرض معدات الصوت والتسجيل.',
    'Explore audio and recording gear.',
  );
  String get heroStudioTitle =>
      _text('جهّز مساحة الإبداع', 'Set up your creative space');
  String get heroStudioDescription => _text(
    'إضاءة وحوامل لصناعة المحتوى.',
    'Lighting and stands for creators.',
  );
  String get demoBrand => _text('One Zero Three', 'One Zero Three');
  String get favorite => _text('إضافة إلى المفضلة', 'Add to favorites');
  String get removeFavorite =>
      _text('إزالة من المفضلة', 'Remove from favorites');
  String get errorTitle => _text('حدث خطأ', 'Something went wrong');
  String get retry => _text('إعادة المحاولة', 'Retry');
  String get loading => _text('جارٍ التحميل', 'Loading');
  String get close => _text('إغلاق', 'Close');
  String get onboardingSkip => _text('تخطي', 'Skip');
  String get onboardingContinue => _text('متابعة', 'Continue');
  String get onboardingFinish => _text('ابدأ التصفح', 'Start browsing');
  String get onboardingFirstTitle =>
      _text('اكتشف ما يناسبك', 'Explore what fits you');
  String get onboardingFirstDescription => _text(
    'تصفّح الفئات والمنتجات في مكان واحد.',
    'Browse categories and products in one place.',
  );
  String get onboardingSecondTitle =>
      _text('تعرّف على التفاصيل', 'Get to know the details');
  String get onboardingSecondDescription => _text(
    'راجع صور المنتج ومواصفاته قبل الاختيار.',
    'Review product images and specifications before choosing.',
  );
  String get onboardingThirdTitle =>
      _text('نظّم اختياراتك', 'Keep your choices organized');
  String get onboardingThirdDescription => _text(
    'أضف ما يعجبك إلى السلة وراجع اختياراتك بسهولة.',
    'Add items to your cart and review your choices with ease.',
  );
  String onboardingPageStatus(int page, int total) =>
      _text('الصفحة $page من $total', 'Page $page of $total');
  String get onboardingSaveFailed => _text(
    'تعذر حفظ الإعداد. حاول مرة أخرى.',
    'Could not save your preference. Please try again.',
  );
}
