import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import 'auth_service.dart';

final cartServiceProvider = Provider<CartService>((ref) {
  return CartService(ref.read(supabaseProvider));
});

final cartProvider = StateNotifierProvider<CartNotifier, AsyncValue<List<CartItem>>>((ref) {
  return CartNotifier(ref.read(supabaseProvider));
});

final cartCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider).maybeWhen(
        data: (items) => items.fold(0, (sum, item) => sum + item.quantity),
        orElse: () => 0,
      );
});

final cartTotalProvider = Provider<double>((ref) {
  return ref.watch(cartProvider).maybeWhen(
        data: (items) => items.fold(0.0, (sum, item) => sum + item.totalPrice),
        orElse: () => 0.0,
      );
});

class CartNotifier extends StateNotifier<AsyncValue<List<CartItem>>> {
  final SupabaseClient _client;

  CartNotifier(this._client) : super(const AsyncValue.loading()) {
    _loadCart();
    _subscribeToCart();
  }

  void _subscribeToCart() {
    _client
        .from('cart_items')
        .stream(primaryKey: ['id'])
        .eq('user_id', _client.auth.currentUser?.id ?? '')
        .listen((_) => _loadCart());
  }

  Future<void> _loadCart() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      state = const AsyncValue.data([]);
      return;
    }
    try {
      final response = await _client
          .from('cart_items')
          .select('*, products(*)')
          .eq('user_id', user.id)
          .order('created_at');

      final items = (response as List).map((e) => CartItem.fromJson(e)).toList();
      state = AsyncValue.data(items);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addToCart(String productId, {String? variantId, int quantity = 1}) async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    try {
      await _client.from('cart_items').upsert(
        {
          'user_id': user.id,
          'product_id': productId,
          'variant_id': variantId,
          'quantity': quantity,
          'updated_at': DateTime.now().toIso8601String(),
        },
        onConflict: 'user_id,product_id,variant_id',
      );
      await _loadCart();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateQuantity(String cartItemId, int quantity) async {
    if (quantity <= 0) {
      await removeItem(cartItemId);
      return;
    }
    await _client.from('cart_items').update({'quantity': quantity}).eq('id', cartItemId);
    await _loadCart();
  }

  Future<void> removeItem(String cartItemId) async {
    await _client.from('cart_items').delete().eq('id', cartItemId);
    await _loadCart();
  }

  Future<void> clearCart() async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from('cart_items').delete().eq('user_id', user.id);
    state = const AsyncValue.data([]);
  }
}

class CartService {
  final SupabaseClient _client;
  CartService(this._client);
}
