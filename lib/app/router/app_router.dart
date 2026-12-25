import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/account/presentation/pages/account_screen.dart';
import '../../features/account/presentation/pages/auth_callback_screen.dart';
import '../../features/account/presentation/pages/favorites_screen.dart';
import '../../features/cart/presentation/pages/cart_screen.dart';
import '../../features/categories/presentation/pages/categories_screen.dart';
import '../../features/categories/presentation/pages/category_products_screen.dart';
import '../../features/checkout/domain/entities/order_receipt.dart';
import '../../features/checkout/presentation/pages/checkout_screen.dart';
import '../../features/checkout/presentation/pages/order_success_screen.dart';
import '../../features/home/presentation/pages/home_screen.dart';
import '../../features/info/presentation/pages/info_page_screen.dart';
import '../../features/offers/presentation/pages/offer_page_screen.dart';
import '../../features/home/presentation/pages/splash_screen.dart';
import '../../features/onboarding/application/onboarding_providers.dart';
import '../../features/onboarding/presentation/pages/onboarding_screen.dart';
import '../../features/orders/presentation/pages/order_tracking_screen.dart';
import '../../features/wallet/presentation/wallet_widgets.dart';
import '../../features/products/presentation/pages/product_details_screen.dart';
import '../../features/search/presentation/pages/search_screen.dart';
import '../../shared/widgets/browse_scaffold.dart';
import '../../shared/widgets/double_back_exit.dart';
import '../app_shell.dart';
import 'auth_callback.dart';

export 'auth_callback.dart';


final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: SplashScreen.route,
    redirect: (context, state) => authCallbackRedirect(state.uri),
    // الرجوع الحقيقي من المتصفح (deep link) بييجي كـlocation كامل
    // بالمخطط، فبيفشل قبل ما الـredirect يشتغل وبيطلع Page Not Found.
    // هنا بنمسكه ونحوّله لصفحة الرجوع بالكود.
    onException: (context, state, router) {
      final target = authCallbackRedirect(state.uri);
      router.go(target ?? '/home');
    },
    routes: [
      GoRoute(
        path: '/login-callback',
        builder: (context, state) =>
            AuthCallbackScreen(code: state.uri.queryParameters['code']),
      ),
      GoRoute(
        path: SplashScreen.route,
        builder: (context, state) =>
            const DoubleBackExit(exitApp: true, child: SplashScreen()),
      ),
      GoRoute(
        path: OnboardingScreen.route,
        redirect: (context, state) async {
          final isCompleted = await ref
              .read(onboardingPreferencesRepositoryProvider)
              .hasCompletedOnboarding();
          return isCompleted ? '/home' : null;
        },
        builder: (context, state) =>
            const DoubleBackExit(exitApp: true, child: OnboardingScreen()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/categories',
                builder: (context, state) => const CategoriesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/cart',
                builder: (context, state) => const CartScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/account',
                builder: (context, state) => const AccountScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/categories/:categoryId/products',
        pageBuilder: (context, state) => _animatedPage(
          state,
          BrowseScaffold(
            selectedIndex: 1,
            child: CategoryProductsScreen(
              categoryId: state.pathParameters['categoryId']!,
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/products/:productId',
        pageBuilder: (context, state) => _animatedPage(
          state,
          BrowseScaffold(
            showBottomBar: false,
            child: ProductDetailsScreen(
              productId: state.pathParameters['productId']!,
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/search',
        pageBuilder: (context, state) =>
            _animatedPage(state, const BrowseScaffold(child: SearchScreen())),
      ),
      GoRoute(
        path: '/checkout',
        pageBuilder: (context, state) => _animatedPage(
          state,
          const BrowseScaffold(showBottomBar: false, child: CheckoutScreen()),
        ),
      ),
      GoRoute(
        path: '/order-success',
        redirect: (context, state) =>
            state.extra is OrderReceiptData ? null : '/account',
        pageBuilder: (context, state) => _animatedPage(
          state,
          BrowseScaffold(
            showBottomBar: false,
            child: OrderSuccessScreen(
              receipt: state.extra! as OrderReceiptData,
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/order-success',
        redirect: (context, state) =>
            state.extra is OrderReceiptData ? null : '/account',
        pageBuilder: (context, state) => _animatedPage(
          state,
          OrderSuccessScreen(receipt: state.extra! as OrderReceiptData),
        ),
      ),
      GoRoute(
        path: '/tracking',
        pageBuilder: (context, state) => _animatedPage(
          state,
          BrowseScaffold(
            showBottomBar: false,
            // extra = رقم الطلب المرجعي لما الضغط على طلب في «طلباتي»
            // يفتح تتبعه المباشر على طول.
            child: OrderTrackingScreen(
              initialReference: state.extra is String
                  ? state.extra! as String
                  : null,
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/info/:slug',
        pageBuilder: (context, state) => _animatedPage(
          state,
          BrowseScaffold(
            showBottomBar: false,
            child: InfoPageScreen(slug: state.pathParameters['slug']!),
          ),
        ),
      ),
      GoRoute(
        path: '/offers/:slug',
        pageBuilder: (context, state) => _animatedPage(
          state,
          BrowseScaffold(
            child: OfferPageScreen(slug: state.pathParameters['slug']!),
          ),
        ),
      ),
      GoRoute(
        path: '/account/settings',
        pageBuilder: (context, state) => _animatedPage(
          state,
          const BrowseScaffold(
            showBottomBar: false,
            child: AccountSettingsScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/wallet',
        pageBuilder: (context, state) => _animatedPage(
          state,
          const BrowseScaffold(showBottomBar: false, child: WalletScreen()),
        ),
      ),
      GoRoute(
        path: '/favorites',
        pageBuilder: (context, state) => _animatedPage(
          state,
          const BrowseScaffold(child: FavoritesScreen()),
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

CustomTransitionPage<void> _animatedPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: DoubleBackExit(child: child),
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curvedAnimation = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curvedAnimation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: child,
        ),
      );
    },
  );
}
