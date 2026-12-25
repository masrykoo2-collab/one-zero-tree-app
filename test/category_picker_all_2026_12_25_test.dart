import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:one_zero_three_app/features/categories/presentation/widgets/category_picker_sheet.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';
import 'catalog_fixture.dart';
Future<void> _loadFonts() async { final a=FontLoader('IBM Plex Sans Arabic'); for(final f in ['Regular','Medium','SemiBold','Bold']) a.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-$f.ttf')); await a.load(); final iconsFile=File('${Platform.environment['HOME']}/workspace/tools/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'); if(iconsFile.existsSync()){final b=iconsFile.readAsBytesSync(); final i=FontLoader('MaterialIcons'); i.addFont(Future.value(ByteData.view(b.buffer))); await i.load();}}
void main(){testWidgets('picker shows all 13 categories with icons',(tester)async{ await _loadFonts();
 tester.view.physicalSize=const Size(1080,2400);tester.view.devicePixelRatio=3;addTearDown(tester.view.reset);
 final c=ProviderContainer(overrides:[catalogDataProvider.overrideWithValue(loadCatalogFixture())]);addTearDown(c.dispose);
 await tester.pumpWidget(UncontrolledProviderScope(container:c,child:MaterialApp(locale:const Locale('ar'),supportedLocales:const [Locale('ar')],localizationsDelegates:GlobalMaterialLocalizations.delegates,theme:AppTheme.lightTheme(languageCode:'ar'),home:Builder(builder:(context)=>Scaffold(body:Center(child:ElevatedButton(onPressed:()=>showCategoryPickerSheet(context),child:const Text('open'))))))));
 await tester.tap(find.text('open'));await tester.pump(const Duration(milliseconds:500));await tester.pump(const Duration(milliseconds:500));
 const ids=['computer','speakers','chargers','cables','smart-watches','power-bank','airpods-earbuds','headphones','lighting-photography','holders','phone-cases','gaming','other'];
 for(final id in ids){expect(find.byKey(ValueKey<String>('category-picker-$id')),findsOneWidget,reason:id);}
 await expectLater(find.byType(MaterialApp),matchesGoldenFile('../../your_files/one-zero-three-app-screenshots/app-categories-all-13-icons-2026-12-25.png'));
 expect(tester.takeException(),isNull);
});}
