import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/account/presentation/pages/account_screen.dart';
import '../../features/account/presentation/pages/favorites_screen.dart';
import '../../features/cart/presentation/pages/cart_screen.dart';
import '../../features/categories/presentation/pages/categories_screen.dart';
import '../../features/categories/presentation/pages/category_products_screen.dart';
import '../../features/checkout/domain/entities/order_receipt.dart';
import '../../features/checkout/presentation/pages/checkout_screen.dart';
import '../../features/checkout/presentation/pages/order_success_screen.dart';
import '../../features/home/presentation/pages/home_screen.dart';
import '../../features/home/presentation/pages/splash_screen.dart';
import '../../features/onboarding/application/onboarding_providers.dart';
import '../../features/onboarding/presentation/pages/onboarding_screen.dart';
import '../../features/orders/presentation/pages/order_tracking_screen.dart';
import '../../features/products/presentation/pages/product_details_screen.dart';
import '../../features/search/presentation/pages/search_screen.dart';
import '../app_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: SplashScreen.route,
    routes: [
      GoRoute(
        path: SplashScreen.route,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: OnboardingScreen.route,
        redirect: (context, state) async {
          final isCompleted = await ref
              .read(onboardingPreferencesRepositoryProvider)
              .hasCompletedOnboarding();
          return isCompleted ? '/home' : null;
        },
        builder: (context, state) => const OnboardingScreen(),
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
          CategoryProductsScreen(
            categoryId: state.pathParameters['categoryId']!,
          ),
        ),
      ),
      GoRoute(
        path: '/products/:productId',
        pageBuilder: (context, state) => _animatedPage(
          state,
          ProductDetailsScreen(productId: state.pathParameters['productId']!),
        ),
      ),
      GoRoute(
        path: '/search',
        pageBuilder: (context, state) =>
            _animatedPage(state, const SearchScreen()),
      ),
      GoRoute(
        path: '/checkout',
        pageBuilder: (context, state) =>
            _animatedPage(state, const CheckoutScreen()),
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
        pageBuilder: (context, state) =>
            _animatedPage(state, const OrderTrackingScreen()),
      ),
      GoRoute(
        path: '/favorites',
        pageBuilder: (context, state) =>
            _animatedPage(state, const FavoritesScreen()),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

CustomTransitionPage<void> _animatedPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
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
