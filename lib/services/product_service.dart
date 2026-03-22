import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import 'auth_service.dart';

final productServiceProvider = Provider<ProductService>((ref) {
  return ProductService(ref.read(supabaseProvider));
});

// Products list provider with filters
final productsProvider = FutureProvider.family<List<Product>, ProductFilter>((ref, filter) async {
  return ref.read(productServiceProvider).getProducts(filter);
});

// Featured products
final featuredProductsProvider = FutureProvider<List<Product>>((ref) async {
  return ref.read(productServiceProvider).getFeaturedProducts();
});

// Single product
final productProvider = FutureProvider.family<Product?, String>((ref, id) async {
  return ref.read(productServiceProvider).getProduct(id);
});

// Categories
final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  return ref.read(productServiceProvider).getCategories();
});

// Wishlist
final wishlistProvider = StateNotifierProvider<WishlistNotifier, Set<String>>((ref) {
  return WishlistNotifier(ref.read(supabaseProvider));
});

class ProductFilter {
  final String? categoryId;
  final String? searchQuery;
  final double? minPrice;
  final double? maxPrice;
  final String sortBy;
  final bool? inStock;
  final int limit;
  final int offset;

  const ProductFilter({
    this.categoryId,
    this.searchQuery,
    this.minPrice,
    this.maxPrice,
    this.sortBy = 'created_at',
    this.inStock,
    this.limit = 20,
    this.offset = 0,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductFilter &&
          categoryId == other.categoryId &&
          searchQuery == other.searchQuery &&
          minPrice == other.minPrice &&
          maxPrice == other.maxPrice &&
          sortBy == other.sortBy &&
          limit == other.limit &&
          offset == other.offset;

  @override
  int get hashCode => Object.hash(categoryId, searchQuery, minPrice, maxPrice, sortBy, limit, offset);
}

class ProductService {
  final SupabaseClient _client;

  ProductService(this._client);

  Future<List<Product>> getProducts(ProductFilter filter) async {
    var query = _client.from('products').select('*').eq('is_active', true);

    if (filter.categoryId != null) {
      query = query.eq('category_id', filter.categoryId!);
    }

    if (filter.minPrice != null) {
      query = query.gte('price', filter.minPrice!);
    }

    if (filter.maxPrice != null) {
      query = query.lte('price', filter.maxPrice!);
    }

    if (filter.inStock == true) {
      query = query.gt('stock_quantity', 0);
    }

    final response = await query
        .order(filter.sortBy, ascending: filter.sortBy == 'price')
        .range(filter.offset, filter.offset + filter.limit - 1);

    var products = (response as List).map((e) => Product.fromJson(e)).toList();

    // Client-side search filter
    if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
      final q = filter.searchQuery!.toLowerCase();
      products = products.where((p) {
        return p.name.toLowerCase().contains(q) ||
            (p.description?.toLowerCase().contains(q) ?? false) ||
            p.tags.any((t) => t.toLowerCase().contains(q));
      }).toList();
    }

    return products;
  }

  Future<List<Product>> getFeaturedProducts() async {
    final response = await _client
        .from('products')
        .select('*')
        .eq('is_active', true)
        .eq('is_featured', true)
        .order('sold_count', ascending: false)
        .limit(10);

    return (response as List).map((e) => Product.fromJson(e)).toList();
  }

  Future<Product?> getProduct(String id) async {
    final response = await _client.from('products').select('*').eq('id', id).maybeSingle();
    if (response == null) return null;
    return Product.fromJson(response);
  }

  Future<List<Category>> getCategories() async {
    final response = await _client
        .from('categories')
        .select('*')
        .eq('is_active', true)
        .order('sort_order');

    return (response as List).map((e) => Category.fromJson(e)).toList();
  }

  Future<List<Product>> getRelatedProducts(String productId, String? categoryId) async {
    if (categoryId == null) return [];
    final response = await _client
        .from('products')
        .select('*')
        .eq('is_active', true)
        .eq('category_id', categoryId)
        .neq('id', productId)
        .limit(6);

    return (response as List).map((e) => Product.fromJson(e)).toList();
  }
}

// Wishlist notifier
class WishlistNotifier extends StateNotifier<Set<String>> {
  final SupabaseClient _client;

  WishlistNotifier(this._client) : super({}) {
    _loadWishlist();
  }

  Future<void> _loadWishlist() async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    try {
      final response = await _client.from('wishlist').select('product_id').eq('user_id', user.id);
      state = Set<String>.from((response as List).map((e) => e['product_id'] as String));
    } catch (_) {}
  }

  Future<void> toggle(String productId) async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    if (state.contains(productId)) {
      await _client.from('wishlist').delete().eq('user_id', user.id).eq('product_id', productId);
      state = {...state}..remove(productId);
    } else {
      await _client.from('wishlist').insert({'user_id': user.id, 'product_id': productId});
      state = {...state, productId};
    }
  }

  bool isWishlisted(String productId) => state.contains(productId);
}
