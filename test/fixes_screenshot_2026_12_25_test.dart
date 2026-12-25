import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:one_zero_three_app/features/home/presentation/widgets/home_product_card.dart';
import 'package:one_zero_three_app/features/products/domain/entities/product.dart';
import 'package:one_zero_three_app/features/wallet/presentation/wallet_widgets.dart';
import 'package:one_zero_three_app/shared/widgets/product_card.dart';
void main(){
 setUpAll(() async {
  final a=FontLoader('IBM Plex Sans Arabic');
  for(final w in ['Regular','Medium','SemiBold','Bold']) a.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-$w.ttf'));
  await a.load();
  final f=File('${Platform.environment['HOME']}/workspace/tools/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if(f.existsSync()){final i=FontLoader('MaterialIcons'); i.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer))); await i.load();}
 });
 testWidgets('fixes composite screenshot',(tester) async {
  tester.view.physicalSize=const Size(780,1700); tester.view.devicePixelRatio=2; addTearDown(tester.view.reset);
  const used=Product(id:'used-01',categoryId:'phone-cases',nameAr:'iPhone 17 Pro Max 256GB — بطارية 96%',nameEn:'iPhone 17 Pro Max',brandAr:'Apple',brandEn:'Apple',descriptionAr:'',descriptionEn:'',price:82000,inStock:true);
  const out=Product(id:'case-1',categoryId:'phone-cases',nameAr:'جراب VIPZ بملمس جلد وMagSafe لآيفون',nameEn:'VIPZ case',brandAr:'VIPZ',brandEn:'VIPZ',descriptionAr:'',descriptionEn:'',price:220,inStock:false);
  await tester.pumpWidget(MaterialApp(theme:AppTheme.lightTheme(languageCode:'ar'),locale:const Locale('ar'),supportedLocales:const [Locale('ar'),Locale('en')],localizationsDelegates:GlobalMaterialLocalizations.delegates,
   home:Scaffold(body:SingleChildScrollView(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('إصلاحات One Zero Three — التطبيق',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
    const SizedBox(height:12),
    WalletCheckoutCard(isSignedIn:true,balanceEgp:50,grandTotalEgp:82095,useWallet:false,onChanged:(_){}),
    WalletCheckoutCard(isSignedIn:true,balanceEgp:50,grandTotalEgp:82095,useWallet:true,onChanged:(_){}),
    const SizedBox(height:16),
    const Text('كروت الرئيسية والتصنيفات والمشابهة والمفضلة',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    const SizedBox(height:8),
    Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Expanded(child:SizedBox(height:360,child:HomeProductCard(product:used,onTap:(){},onAdd:(){}))),
      const SizedBox(width:12),
      Expanded(child:SizedBox(height:360,child:ProductCard(product:out,onTap:(){},onAdd:(){}))),
    ]),
   ]))))));
  await tester.pumpAndSettle();
  expect(find.text('iPhone 17 Pro Max'),findsOneWidget);
  expect(find.text('نفد'),findsOneWidget);
  await expectLater(find.byType(Scaffold),matchesGoldenFile('screenshots/fixes-2026-12-25-app.png'));
 });
}
