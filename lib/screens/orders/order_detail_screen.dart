import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/order_service.dart';
import '../../models/models.dart';

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderProvider(orderId));

    return Scaffold(
      appBar: AppBar(title: const Text('Détail commande')),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur: $e')),
        data: (order) => order == null
            ? const Center(child: Text('Commande introuvable'))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Order Header
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF8B85FF)]),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  order.orderNumber,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                              ),
                              _StatusBadge(status: order.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('dd MMMM yyyy, HH:mm', 'fr').format(order.createdAt),
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Live Tracking Timeline
                    const Text('Suivi de commande', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _TrackingTimeline(tracking: order.tracking, currentStatus: order.status),

                    const SizedBox(height: 24),

                    // Delivery info
                    if (order.trackingNumber != null) ...[
                      _InfoCard(
                        title: 'Informations de livraison',
                        children: [
                          _InfoRow(label: 'Numéro de suivi', value: order.trackingNumber!),
                          if (order.carrier != null) _InfoRow(label: 'Transporteur', value: order.carrier!),
                          if (order.estimatedDelivery != null)
                            _InfoRow(
                              label: 'Livraison prévue',
                              value: DateFormat('dd/MM/yyyy').format(order.estimatedDelivery!),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Shipping Address
                    _InfoCard(
                      title: '📍 Adresse de livraison',
                      children: [
                        Text(
                          '${order.shippingAddress['full_name'] ?? ''}\n'
                          '${order.shippingAddress['address_line1'] ?? ''}\n'
                          '${order.shippingAddress['postal_code'] ?? ''} ${order.shippingAddress['city'] ?? ''}',
                          style: const TextStyle(height: 1.6),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Order Items
                    const Text('Articles commandés', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ...order.items.map((item) => _OrderItemTile(item: item)),

                    const SizedBox(height: 16),

                    // Price Summary
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          _PriceRow(label: 'Sous-total', value: '${order.subtotal.toStringAsFixed(2)} €'),
                          _PriceRow(label: 'Livraison', value: order.shippingCost == 0 ? 'Gratuite' : '${order.shippingCost.toStringAsFixed(2)} €'),
                          if (order.discountAmount > 0)
                            _PriceRow(label: 'Réduction', value: '-${order.discountAmount.toStringAsFixed(2)} €', valueColor: Colors.green),
                          const Divider(),
                          _PriceRow(label: 'Total', value: '${order.total.toStringAsFixed(2)} €', isBold: true),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Cancel button
                    if (order.status == OrderStatus.pending || order.status == OrderStatus.confirmed)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _showCancelDialog(context, ref, orderId),
                          icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                          label: const Text('Annuler la commande', style: TextStyle(color: Colors.red)),
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  void _showCancelDialog(BuildContext context, WidgetRef ref, String orderId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler la commande ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Non')),
          ElevatedButton(
            onPressed: () async {
              await ref.read(orderServiceProvider).cancelOrder(orderId);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ref.invalidate(orderProvider(orderId));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Oui, annuler'),
          ),
        ],
      ),
    );
  }
}

class _TrackingTimeline extends StatelessWidget {
  final List<OrderTracking> tracking;
  final OrderStatus currentStatus;

  const _TrackingTimeline({required this.tracking, required this.currentStatus});

  @override
  Widget build(BuildContext context) {
    final steps = [
      OrderStatus.pending,
      OrderStatus.confirmed,
      OrderStatus.processing,
      OrderStatus.shipped,
      OrderStatus.outForDelivery,
      OrderStatus.delivered,
    ];

    return Column(
      children: steps.asMap().entries.map((entry) {
        final i = entry.key;
        final step = entry.value;
        final isDone = steps.indexOf(currentStatus) >= i;
        final isCurrent = currentStatus == step;
        final trackingEntry = tracking.where((t) => t.status == step).firstOrNull;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isDone ? const Color(0xFF6C63FF) : Colors.grey[200],
                    shape: BoxShape.circle,
                    border: isCurrent ? Border.all(color: const Color(0xFF6C63FF), width: 3) : null,
                  ),
                  child: Icon(
                    _getStepIcon(step),
                    size: 16,
                    color: isDone ? Colors.white : Colors.grey,
                  ),
                ),
                if (i < steps.length - 1)
                  Container(
                    width: 2,
                    height: 48,
                    color: isDone && i < steps.indexOf(currentStatus) ? const Color(0xFF6C63FF) : Colors.grey[200],
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.label,
                      style: TextStyle(
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                        color: isDone ? Colors.black : Colors.grey,
                      ),
                    ),
                    if (trackingEntry != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        trackingEntry.message ?? '',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      Text(
                        DateFormat('dd/MM HH:mm').format(trackingEntry.createdAt),
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  IconData _getStepIcon(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending: return Icons.hourglass_empty;
      case OrderStatus.confirmed: return Icons.check;
      case OrderStatus.processing: return Icons.settings;
      case OrderStatus.shipped: return Icons.local_shipping;
      case OrderStatus.outForDelivery: return Icons.delivery_dining;
      case OrderStatus.delivered: return Icons.done_all;
      default: return Icons.circle;
    }
  }
}

class _StatusBadge extends StatelessWidget {
  final OrderStatus status;
  const _StatusBadge({required this.status});

  Color get color {
    switch (status) {
      case OrderStatus.delivered: return Colors.green;
      case OrderStatus.cancelled: return Colors.red;
      case OrderStatus.shipped: return Colors.blue;
      default: return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
      child: Text(status.label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _InfoCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(color: Colors.grey)),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}

class _OrderItemTile extends StatelessWidget {
  final OrderItem item;
  const _OrderItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 60,
              height: 60,
              child: item.productImage != null
                  ? CachedNetworkImage(imageUrl: item.productImage!, fit: BoxFit.cover)
                  : Container(color: Colors.grey[100], child: const Icon(Icons.shopping_bag, color: Colors.grey)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                if (item.variantName != null)
                  Text(item.variantName!, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                Text('Qté: ${item.quantity}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          Text('${item.totalPrice.toStringAsFixed(2)} €', style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _PriceRow({required this.label, required this.value, this.isBold = false, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: valueColor ?? (isBold ? const Color(0xFF6C63FF) : null),
              fontSize: isBold ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }
}
