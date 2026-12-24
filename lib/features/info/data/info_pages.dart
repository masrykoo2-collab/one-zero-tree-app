// Exact copy of the website INFO_PAGES (info-pages.ts). DB store_policies
// body overrides returns/shipping when non-empty, same as the website.

class InfoPageContent {
  const InfoPageContent({
    required this.titleAr,
    required this.titleEn,
    required this.introAr,
    required this.introEn,
    required this.detailsAr,
    required this.detailsEn,
  });
  final String titleAr;
  final String titleEn;
  final String introAr;
  final String introEn;
  final List<String> detailsAr;
  final List<String> detailsEn;
}

const infoPages = <String, InfoPageContent>{
  "returns": InfoPageContent(
    titleAr: "شروط الاستبدال والاسترجاع",
    titleEn: "Returns & Exchanges",
    introAr: "سياسة واضحة وعادلة تضمن حقك في الحصول على منتج سليم وتجربة شراء مريحة.",
    introEn: "A clear, fair policy that guarantees a working product and a worry-free shopping experience.",
    detailsAr: [
      "في حالة وجود عيب صناعة: يتم استبدال المنتج بآخر جديد مع شحن مجاني بالكامل دون أي تكلفة إضافية.",
      "في حالة الاسترجاع بدون وجود عيب في المنتج: يتم خصم مصاريف شحن المرتجع فقط على العميل.",
      "يتم تحويل مبلغ المرتجع للعميل فور استلام المنتج وفحصه والتأكد من حالته.",
    ],
    detailsEn: [
      "Manufacturing defects: Free product replacement with 100% free shipping at no extra cost.",
      "Non-defective returns: Only the return shipping fee is deducted from the customer.",
      "Refunds are transferred promptly once the returned item is received and inspected.",
    ],
  ),
  "shipping": InfoPageContent(
    titleAr: "شروط الشحن",
    titleEn: "Shipping Terms",
    introAr:
        "نوفر خدمة شحن سريعة وموثوقة تغطي جميع محافظات جمهورية مصر العربية.",
    introEn: "Fast, reliable delivery covering all governorates across Egypt.",
    detailsAr: [
      "مصاريف الشحن حسب المحافظة والمنطقة، وتظهر في إتمام الطلب عند اختيار المحافظة والمنطقة قبل تأكيد الطلب، مع مدة التسليم لو متاحة.",
      "مدة التسليم المتوقعة من 48 ساعة إلى 4 أيام حسب المحافظة والمنطقة، وبتظهر مع السعر في إتمام الطلب.",
      "الشحن مجاني بالكامل في حالة وجود عيب صناعة في المنتج عند الاستبدال.",
    ],
    detailsEn: [
      "Shipping fees depend on the governorate and area, are shown at checkout when you choose your governorate and area before confirming the order, with the delivery time when available.",
      "Expected delivery ranges from 48 hours to 4 days depending on the governorate and area, and is shown with the fee at checkout.",
      "Shipping is completely free when replacing a product with a manufacturing defect.",
    ],
  ),
  "after-sales": InfoPageContent(
    titleAr: "خدمة ما بعد البيع",
    titleEn: "After-Sales Service",
    introAr: "لو دي أول مرة تتعامل معانا اسأل علينا — راحتك وثقتك بعد الشراء هي أولويتنا الأساسية في One Zero Three.",
    introEn: "If this is your first time shopping with us, ask around — your satisfaction after purchase is our top priority at One Zero Three.",
    detailsAr: [
      "متابعة مستمرة بعد البيع والرد السريع على كل استفسارات العملاء بكل صبر ووضوح، مع مراعاة تبسيط الشرح للعملاء غير المتخصصين في التكنولوجيا.",
      "يتم فحص وتجربة كل منتج بدقة قبل الشحن للتأكد من عمله بكفاءة بنسبة 99% قبل وصوله إليك.",
      "أغلب منتجاتنا مشمولة بضمان حقيقي يتيح لك تجربة المنتج براحة بال وثقة كاملة.",
    ],
    detailsEn: [
      "Dedicated post-purchase follow-up and clear, patient answers to every question — tailored even for non-technical shoppers.",
      "Every product is thoroughly tested before shipping so we are 99% confident it works flawlessly on arrival.",
      "Most of our products include a real warranty so you can test and use your gear with complete peace of mind.",
    ],
  ),
  "contact": InfoPageContent(
    titleAr: "تواصل معنا",
    titleEn: "Contact Us",
    introAr: "تواصل معنا عبر منصاتنا الرسمية أو قم بزيارة موقع الفرع — فريق One Zero Three جاهز لخدمتك في طلبات القطاعي والجملة.",
    introEn: "Reach us on our official channels or visit our branch location — the One Zero Three team is ready for retail and wholesale inquiries.",
    detailsAr: [],
    detailsEn: [],
  ),
  "about": InfoPageContent(
    titleAr: "إحنا مين",
    titleEn: "About Us",
    introAr: "نحن براند One Zero Three المتخصص في بيع إكسسوارات الموبايل ومعدات صُنّاع المحتوى، نستورد منتجاتنا مباشرة من الصين والإمارات لنقدم لك أعلى قيمة.",
    introEn: "We are One Zero Three — a mobile accessories and creator gear brand importing directly from China and the UAE.",
    detailsAr: [
      "نوفر إكسسوارات الموبايل الأصلية والهاي كوبي المختارة بعناية لتناسب مختلف الاحتياجات والميزانيات.",
      "نخدم عملاء القطاعي ونوفر أيضاً مبيعات الجملة للتجار وأصحاب المحلات بأسعار تنافسية.",
      "نعمل حالياً أونلاين بالكامل لحين الانتهاء من أعمال تجديد الفرع وتجهيزه لاستقبالكم قريباً.",
    ],
    detailsEn: [
      "We offer carefully selected original and high-copy mobile accessories to suit every need and budget.",
      "We serve both retail customers and wholesale partners with competitive pricing.",
      "We currently operate online while our physical branch is undergoing renovation to serve you even better.",
    ],
  ),
  "location": InfoPageContent(
    titleAr: "اللوكيشن",
    titleEn: "Store Location",
    introAr: "يمكنك الوصول إلى موقع فرع One Zero Three بسهولة عبر خرائط جوجل — اضغط على الخريطة بالأسفل لفتح الاتجاهات مباشرة.",
    introEn: "Find the One Zero Three branch easily on Google Maps — click the map below to open directions.",
    detailsAr: [
      "الفرع قيد التجديد حالياً، والطلبات متاحة أونلاين مع التوصيل لجميع محافظات مصر.",
    ],
    detailsEn: [
      "The branch is currently being renovated, and orders are available online with nationwide delivery.",
    ],
  ),
  "privacy": InfoPageContent(
    titleAr: "سياسة الخصوصية",
    titleEn: "Privacy Policy",
    introAr: "آخر تحديث: 23 ديسمبر 2026. توضح هذه السياسة البيانات التي يجمعها متجر One Zero Three عند استخدامك الموقع أو التطبيق، وكيف نستخدمها ونحميها.",
    introEn: "Last updated: December 23, 2026. This policy explains what data One Zero Three collects when you use our website or app, and how we use and protect it.",
    detailsAr: [
      "البيانات التي نجمعها: الاسم، رقم الموبايل، البريد الإلكتروني، المحافظة والمنطقة وعنوان التوصيل، وتفاصيل طلباتك. وعند تسجيل الدخول بحساب Google أو Facebook نستلم فقط الاسم والبريد الإلكتروني وصورة الملف الشخصي إن توفرت، ولا نستلم كلمة السر الخاصة بك أبدًا.",
      "كيف نستخدم البيانات: إنشاء حسابك وتسجيل دخولك، تنفيذ طلباتك وتوصيلها، التواصل معك بخصوص الطلب عبر واتساب أو الهاتف، وتحسين خدمات المتجر. لا نبيع بياناتك ولا نؤجرها لأي طرف ثالث.",
      "مشاركة البيانات: نشارك فقط البيانات اللازمة للتوصيل (الاسم ورقم الموبايل والعنوان) مع شركة الشحن المسؤولة عن توصيل طلبك، ونستخدم مزودي خدمات موثوقين لاستضافة الموقع وقاعدة البيانات وتسجيل الدخول.",
      "ملفات تعريف الارتباط: نستخدم ملفات تعريف ارتباط ضرورية للحفاظ على تسجيل دخولك وسلة التسوق، ولا نستخدمها لبيع بياناتك أو تتبعك خارج المتجر.",
      "الاحتفاظ بالبيانات وحقوقك: نحتفظ ببياناتك طالما حسابك نشط أو حسب ما تتطلبه الطلبات والقوانين المعمول بها. يحق لك في أي وقت طلب الاطلاع على بياناتك أو تصحيحها أو حذف حسابك وبياناتك بالكامل من صفحة حذف البيانات.",
      "التواصل بخصوص الخصوصية: لأي سؤال عن هذه السياسة أو بياناتك، تواصل معنا على واتساب ‎+201094885643‎.",
    ],
    detailsEn: [
      "Data we collect: your name, mobile number, email address, governorate, area and delivery address, and your order details. When you sign in with Google or Facebook we receive only your name, email address and profile picture if available — never your password.",
      "How we use it: to create your account and sign you in, process and deliver your orders, contact you about your order via WhatsApp or phone, and improve our store. We never sell or rent your data to third parties.",
      "Sharing: we share only the data needed for delivery (name, mobile number and address) with the shipping company delivering your order, and we use trusted providers for website hosting, database and sign-in.",
      "Cookies: we use essential cookies to keep you signed in and remember your cart. We do not use them to sell your data or track you outside the store.",
      "Retention and your rights: we keep your data while your account is active or as required for orders and applicable law. You may at any time request access to, correction of, or full deletion of your account and data via our data deletion page.",
      "Privacy contact: for any question about this policy or your data, contact us on WhatsApp at +201094885643.",
    ],
  ),
  "data-deletion": InfoPageContent(
    titleAr: "حذف البيانات",
    titleEn: "Data Deletion",
    introAr: "يمكنك طلب حذف حسابك في One Zero Three وكل بياناتك الشخصية المرتبطة به في أي وقت، مجانًا.",
    introEn: "You can request deletion of your One Zero Three account and all associated personal data at any time, free of charge.",
    detailsAr: [
      "خطوات طلب الحذف: أرسل رسالة واتساب إلى ‎+201094885643‎ من رقم الموبايل المسجل في حسابك، واكتب فيها: «أطلب حذف حسابي وبياناتي»، مع ذكر البريد الإلكتروني المستخدم في التسجيل إن وجد.",
      "ماذا يُحذف: حسابك وبيانات ملفك الشخصي (الاسم والموبايل والبريد الإلكتروني والمحافظة والمنطقة والعناوين) وبيانات تسجيل الدخول عبر Google أو Facebook المرتبطة بالحساب.",
      "مدة التنفيذ: نؤكد استلام طلبك، ويتم الحذف خلال 30 يومًا كحد أقصى. قد نحتفظ بسجلات الطلبات السابقة فقط بالقدر الذي تتطلبه القوانين المعمول بها، دون استخدامها لأي غرض آخر.",
      "بعد الحذف لن تتمكن من تسجيل الدخول إلى حسابك أو متابعة طلباتك السابقة من خلاله، ويمكنك إنشاء حساب جديد في أي وقت.",
    ],
    detailsEn: [
      "How to request deletion: send a WhatsApp message to +201094885643 from the mobile number registered on your account saying \"I request deletion of my account and data\", including the email address you registered with if any.",
      "What is deleted: your account, profile data (name, mobile, email, governorate, area and addresses) and the Google or Facebook sign-in data linked to the account.",
      "Timeline: we confirm receipt of your request and complete deletion within 30 days at most. Past order records may be kept only as required by applicable law, and are not used for any other purpose.",
      "After deletion you will no longer be able to sign in to your account or track past orders through it. You may create a new account at any time.",
    ],
  ),
};
