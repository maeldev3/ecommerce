import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import 'auth_service.dart';

final orderServiceProvider = Provider<OrderService>((ref) {
  return OrderService(ref.read(supabaseProvider));
});

final ordersProvider = FutureProvider<List<Order>>((ref) async {
  return ref.read(orderServiceProvider).getOrders();
});

final orderProvider = FutureProvider.family<Order?, String>((ref, id) async {
  return ref.read(orderServiceProvider).getOrder(id);
});

class OrderService {
  final SupabaseClient _client;
  OrderService(this._client);

  Future<Order> createOrder({
    required List<CartItem> cartItems,
    required Address shippingAddress,
    required String paymentMethod,
    String? paymentIntentId,
    String? couponCode,
    double discountAmount = 0,
    double shippingCost = 0,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final subtotal = cartItems.fold(0.0, (sum, item) => sum + item.totalPrice);
    final total = subtotal - discountAmount + shippingCost;

    // Create order
    final orderResponse = await _client.from('orders').insert({
      'user_id': user.id,
      'status': 'pending',
      'payment_status': 'pending',
      'payment_method': paymentMethod,
      'payment_intent_id': paymentIntentId,
      'subtotal': subtotal,
      'discount_amount': discountAmount,
      'shipping_cost': shippingCost,
      'tax_amount': 0,
      'total': total,
      'shipping_address': shippingAddress.toJson(),
      'coupon_code': couponCode,
    }).select().single();

    final orderId = orderResponse['id'];

    // Create order items
    final orderItems = cartItems.map((item) => {
      'order_id': orderId,
      'product_id': item.productId,
      'variant_id': item.variantId,
      'product_name': item.product?.name ?? '',
      'product_image': item.product?.thumbnailUrl,
      'quantity': item.quantity,
      'unit_price': item.product?.price ?? 0,
      'total_price': item.totalPrice,
    }).toList();

    await _client.from('order_items').insert(orderItems);

    // Add initial tracking
    await _client.from('order_tracking').insert({
      'order_id': orderId,
      'status': 'pending',
      'message': 'Commande passée avec succès',
    });

    return Order.fromJson(orderResponse);
  }

  Future<List<Order>> getOrders() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final response = await _client
        .from('orders')
        .select('*, order_items(*), order_tracking(*)')
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return (response as List).map((e) => Order.fromJson(e)).toList();
  }

  Future<Order?> getOrder(String orderId) async {
    final response = await _client
        .from('orders')
        .select('*, order_items(*), order_tracking(*)')
        .eq('id', orderId)
        .maybeSingle();

    if (response == null) return null;
    return Order.fromJson(response);
  }

  // Subscribe to order updates (realtime)
  Stream<Order?> watchOrder(String orderId) {
    return _client
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('id', orderId)
        .map((data) {
          if (data.isEmpty) return null;
          return Order.fromJson(data.first);
        });
  }

  Future<void> cancelOrder(String orderId) async {
    await _client.from('orders').update({
      'status': 'cancelled',
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', orderId);

    await _client.from('order_tracking').insert({
      'order_id': orderId,
      'status': 'cancelled',
      'message': 'Commande annulée par le client',
    });
  }
}
