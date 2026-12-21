import 'package:flutter_riverpod/flutter_riverpod.dart';

final favoritesProvider = NotifierProvider<FavoritesController, Set<String>>(
  FavoritesController.new,
);

class FavoritesController extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  bool contains(String productId) => state.contains(productId);

  void toggle(String productId) {
    final updated = Set<String>.of(state);
    if (!updated.add(productId)) {
      updated.remove(productId);
    }
    state = Set.unmodifiable(updated);
  }
}
