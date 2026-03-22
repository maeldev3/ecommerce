// =============================================
// PRODUCT MODEL
// =============================================
class Product {
  final String id;
  final String name;
  final String slug;
  final String? description;
  final String? shortDescription;
  final double price;
  final double? comparePrice;
  final String? categoryId;
  final String? thumbnailUrl;
  final List<String> images;
  final int stockQuantity;
  final bool isFeatured;
  final double ratingAvg;
  final int ratingCount;
  final int soldCount;
  final List<String> tags;
  final DateTime createdAt;

  const Product({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.shortDescription,
    required this.price,
    this.comparePrice,
    this.categoryId,
    this.thumbnailUrl,
    this.images = const [],
    this.stockQuantity = 0,
    this.isFeatured = false,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.soldCount = 0,
    this.tags = const [],
    required this.createdAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'],
        name: json['name'],
        slug: json['slug'],
        description: json['description'],
        shortDescription: json['short_description'],
        price: (json['price'] as num).toDouble(),
        comparePrice: json['compare_price'] != null ? (json['compare_price'] as num).toDouble() : null,
        categoryId: json['category_id'],
        thumbnailUrl: json['thumbnail_url'],
        images: List<String>.from(json['images'] ?? []),
        stockQuantity: json['stock_quantity'] ?? 0,
        isFeatured: json['is_featured'] ?? false,
        ratingAvg: (json['rating_avg'] as num?)?.toDouble() ?? 0,
        ratingCount: json['rating_count'] ?? 0,
        soldCount: json['sold_count'] ?? 0,
        tags: List<String>.from(json['tags'] ?? []),
        createdAt: DateTime.parse(json['created_at']),
      );

  bool get isOnSale => comparePrice != null && comparePrice! > price;
  bool get inStock => stockQuantity > 0;
  int get discountPercent => isOnSale ? ((1 - price / comparePrice!) * 100).round() : 0;
}

// =============================================
// CATEGORY MODEL
// =============================================
class Category {
  final String id;
  final String name;
  final String slug;
  final String? description;
  final String? imageUrl;
  final String? icon;
  final String? parentId;
  final int sortOrder;

  const Category({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.imageUrl,
    this.icon,
    this.parentId,
    this.sortOrder = 0,
  });

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: json['id'],
        name: json['name'],
        slug: json['slug'],
        description: json['description'],
        imageUrl: json['image_url'],
        icon: json['icon'],
        parentId: json['parent_id'],
        sortOrder: json['sort_order'] ?? 0,
      );
}

// =============================================
// CART ITEM MODEL
// =============================================
class CartItem {
  final String id;
  final String userId;
  final String productId;
  final String? variantId;
  final int quantity;
  final Product? product;

  const CartItem({
    required this.id,
    required this.userId,
    required this.productId,
    this.variantId,
    required this.quantity,
    this.product,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        id: json['id'],
        userId: json['user_id'],
        productId: json['product_id'],
        variantId: json['variant_id'],
        quantity: json['quantity'],
        product: json['products'] != null ? Product.fromJson(json['products']) : null,
      );

  double get totalPrice => (product?.price ?? 0) * quantity;
}

// =============================================
// ORDER MODEL
// =============================================
enum OrderStatus {
  pending, confirmed, processing, shipped, outForDelivery, delivered, cancelled, refunded;

  static OrderStatus fromString(String s) {
    switch (s) {
      case 'confirmed': return OrderStatus.confirmed;
      case 'processing': return OrderStatus.processing;
      case 'shipped': return OrderStatus.shipped;
      case 'out_for_delivery': return OrderStatus.outForDelivery;
      case 'delivered': return OrderStatus.delivered;
      case 'cancelled': return OrderStatus.cancelled;
      case 'refunded': return OrderStatus.refunded;
      default: return OrderStatus.pending;
    }
  }

  String get label {
    switch (this) {
      case OrderStatus.pending: return 'En attente';
      case OrderStatus.confirmed: return 'Confirmé';
      case OrderStatus.processing: return 'En traitement';
      case OrderStatus.shipped: return 'Expédié';
      case OrderStatus.outForDelivery: return 'En livraison';
      case OrderStatus.delivered: return 'Livré';
      case OrderStatus.cancelled: return 'Annulé';
      case OrderStatus.refunded: return 'Remboursé';
    }
  }
}

class Order {
  final String id;
  final String orderNumber;
  final String? userId;
  final OrderStatus status;
  final double subtotal;
  final double discountAmount;
  final double shippingCost;
  final double total;
  final Map<String, dynamic> shippingAddress;
  final String? trackingNumber;
  final String? carrier;
  final DateTime? estimatedDelivery;
  final List<OrderItem> items;
  final List<OrderTracking> tracking;
  final DateTime createdAt;

  const Order({
    required this.id,
    required this.orderNumber,
    this.userId,
    required this.status,
    required this.subtotal,
    this.discountAmount = 0,
    this.shippingCost = 0,
    required this.total,
    required this.shippingAddress,
    this.trackingNumber,
    this.carrier,
    this.estimatedDelivery,
    this.items = const [],
    this.tracking = const [],
    required this.createdAt,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'],
        orderNumber: json['order_number'],
        userId: json['user_id'],
        status: OrderStatus.fromString(json['status'] ?? 'pending'),
        subtotal: (json['subtotal'] as num).toDouble(),
        discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0,
        shippingCost: (json['shipping_cost'] as num?)?.toDouble() ?? 0,
        total: (json['total'] as num).toDouble(),
        shippingAddress: Map<String, dynamic>.from(json['shipping_address'] ?? {}),
        trackingNumber: json['tracking_number'],
        carrier: json['carrier'],
        estimatedDelivery: json['estimated_delivery'] != null ? DateTime.parse(json['estimated_delivery']) : null,
        items: (json['order_items'] as List<dynamic>?)?.map((e) => OrderItem.fromJson(e)).toList() ?? [],
        tracking: (json['order_tracking'] as List<dynamic>?)?.map((e) => OrderTracking.fromJson(e)).toList() ?? [],
        createdAt: DateTime.parse(json['created_at']),
      );
}

class OrderItem {
  final String id;
  final String orderId;
  final String? productId;
  final String productName;
  final String? productImage;
  final String? variantName;
  final int quantity;
  final double unitPrice;
  final double totalPrice;

  const OrderItem({
    required this.id,
    required this.orderId,
    this.productId,
    required this.productName,
    this.productImage,
    this.variantName,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        id: json['id'],
        orderId: json['order_id'],
        productId: json['product_id'],
        productName: json['product_name'],
        productImage: json['product_image'],
        variantName: json['variant_name'],
        quantity: json['quantity'],
        unitPrice: (json['unit_price'] as num).toDouble(),
        totalPrice: (json['total_price'] as num).toDouble(),
      );
}

class OrderTracking {
  final String id;
  final OrderStatus status;
  final String? message;
  final String? location;
  final DateTime createdAt;

  const OrderTracking({
    required this.id,
    required this.status,
    this.message,
    this.location,
    required this.createdAt,
  });

  factory OrderTracking.fromJson(Map<String, dynamic> json) => OrderTracking(
        id: json['id'],
        status: OrderStatus.fromString(json['status']),
        message: json['message'],
        location: json['location'],
        createdAt: DateTime.parse(json['created_at']),
      );
}

// =============================================
// ADDRESS MODEL
// =============================================
class Address {
  final String id;
  final String userId;
  final String label;
  final String fullName;
  final String? phone;
  final String addressLine1;
  final String? addressLine2;
  final String city;
  final String? state;
  final String postalCode;
  final String country;
  final bool isDefault;

  const Address({
    required this.id,
    required this.userId,
    this.label = 'Home',
    required this.fullName,
    this.phone,
    required this.addressLine1,
    this.addressLine2,
    required this.city,
    this.state,
    required this.postalCode,
    this.country = 'FR',
    this.isDefault = false,
  });

  factory Address.fromJson(Map<String, dynamic> json) => Address(
        id: json['id'],
        userId: json['user_id'],
        label: json['label'] ?? 'Home',
        fullName: json['full_name'],
        phone: json['phone'],
        addressLine1: json['address_line1'],
        addressLine2: json['address_line2'],
        city: json['city'],
        state: json['state'],
        postalCode: json['postal_code'],
        country: json['country'] ?? 'FR',
        isDefault: json['is_default'] ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'label': label,
        'full_name': fullName,
        'phone': phone,
        'address_line1': addressLine1,
        'address_line2': addressLine2,
        'city': city,
        'state': state,
        'postal_code': postalCode,
        'country': country,
        'is_default': isDefault,
      };

  String get formatted => '$addressLine1${addressLine2 != null ? ', $addressLine2' : ''}, $postalCode $city, $country';
}

// =============================================
// PROFILE MODEL
// =============================================
class UserProfile {
  final String id;
  final String? email;
  final String? fullName;
  final String? avatarUrl;
  final String? phone;

  const UserProfile({
    required this.id,
    this.email,
    this.fullName,
    this.avatarUrl,
    this.phone,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'],
        email: json['email'],
        fullName: json['full_name'],
        avatarUrl: json['avatar_url'],
        phone: json['phone'],
      );
}

// =============================================
// NOTIFICATION MODEL
// =============================================
class AppNotification {
  final String id;
  final String title;
  final String body;
  final String type;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.type = 'general',
    this.data = const {},
    this.isRead = false,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json['id'],
        title: json['title'],
        body: json['body'],
        type: json['type'] ?? 'general',
        data: Map<String, dynamic>.from(json['data'] ?? {}),
        isRead: json['is_read'] ?? false,
        createdAt: DateTime.parse(json['created_at']),
      );
}
