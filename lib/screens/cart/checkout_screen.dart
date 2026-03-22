import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/cart_service.dart';
import '../../services/order_service.dart';
import '../../services/payment_service.dart';
import '../../models/models.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _postalController = TextEditingController();
  final _phoneController = TextEditingController();
  String _paymentMethod = 'stripe';
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill user email
    final user = Supabase.instance.client.auth.currentUser;
    if (user?.email != null) {
      _nameController.text = user?.userMetadata?['full_name'] ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _postalController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isProcessing = true);

    final cartItems = ref.read(cartProvider).asData?.value ?? [];
    final cartTotal = ref.read(cartTotalProvider);
    final shipping = cartTotal >= 50 ? 0.0 : 4.99;
    final total = cartTotal + shipping;

    final address = Address(
      id: 'temp',
      userId: Supabase.instance.client.auth.currentUser?.id ?? '',
      fullName: _nameController.text,
      phone: _phoneController.text,
      addressLine1: _addressController.text,
      city: _cityController.text,
      postalCode: _postalController.text,
    );

    try {
      String? paymentIntentId;

      if (_paymentMethod == 'stripe') {
        final result = await ref.read(paymentServiceProvider).processStripePayment(
              context: context,
              amount: total,
              currency: 'eur',
              customerEmail: Supabase.instance.client.auth.currentUser?.email ?? '',
            );

        if (!result.success) {
          _showError(result.error ?? 'Paiement échoué');
          setState(() => _isProcessing = false);
          return;
        }
        paymentIntentId = result.paymentIntentId;
      }

      // Create order in Supabase
      final order = await ref.read(orderServiceProvider).createOrder(
            cartItems: cartItems,
            shippingAddress: address,
            paymentMethod: _paymentMethod,
            paymentIntentId: paymentIntentId,
            shippingCost: shipping,
          );

      // Clear cart
      await ref.read(cartProvider.notifier).clearCart();

      if (mounted) {
        context.pushReplacement('/order/${order.id}');
      }
    } catch (e) {
      if (mounted) _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = ref.watch(cartProvider).asData?.value ?? [];
    final cartTotal = ref.watch(cartTotalProvider);
    final shipping = cartTotal >= 50 ? 0.0 : 4.99;
    final total = cartTotal + shipping;

    return Scaffold(
      appBar: AppBar(title: const Text('Paiement')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section: Delivery
              _SectionTitle(title: '📦 Adresse de livraison'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nom complet', prefixIcon: Icon(Icons.person_outline)),
                validator: (v) => (v == null || v.isEmpty) ? 'Requis' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Téléphone', prefixIcon: Icon(Icons.phone_outlined)),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Adresse', prefixIcon: Icon(Icons.home_outlined)),
                validator: (v) => (v == null || v.isEmpty) ? 'Requis' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _cityController,
                      decoration: const InputDecoration(labelText: 'Ville'),
                      validator: (v) => (v == null || v.isEmpty) ? 'Requis' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _postalController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Code postal'),
                      validator: (v) => (v == null || v.isEmpty) ? 'Requis' : null,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),
              _SectionTitle(title: '💳 Mode de paiement'),
              const SizedBox(height: 12),

              // Payment methods
              _PaymentMethodTile(
                value: 'stripe',
                groupValue: _paymentMethod,
                label: 'Carte bancaire',
                subtitle: 'Visa, Mastercard, Amex',
                icon: Icons.credit_card,
                onChanged: (v) => setState(() => _paymentMethod = v!),
              ),
              const SizedBox(height: 8),
              _PaymentMethodTile(
                value: 'paypal',
                groupValue: _paymentMethod,
                label: 'PayPal',
                subtitle: 'Paiement PayPal sécurisé',
                icon: Icons.account_balance_wallet,
                onChanged: (v) => setState(() => _paymentMethod = v!),
              ),

              const SizedBox(height: 24),
              _SectionTitle(title: '📋 Récapitulatif'),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    ...cartItems.map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Text('${item.product?.name ?? ''} x${item.quantity}', style: const TextStyle(fontSize: 14)),
                              const Spacer(),
                              Text('${item.totalPrice.toStringAsFixed(2)} €'),
                            ],
                          ),
                        )),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Livraison'),
                        Text(shipping == 0 ? 'Gratuite' : '${shipping.toStringAsFixed(2)} €'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(
                          '${total.toStringAsFixed(2)} €',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF6C63FF)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _placeOrder,
                  child: _isProcessing
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                            SizedBox(width: 12),
                            Text('Traitement en cours...'),
                          ],
                        )
                      : Text('Payer ${total.toStringAsFixed(2)} €'),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_outline, size: 14, color: Colors.grey),
                    SizedBox(width: 4),
                    Text('Paiement sécurisé SSL', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold));
  }
}

class _PaymentMethodTile extends StatelessWidget {
  final String value;
  final String groupValue;
  final String label;
  final String subtitle;
  final IconData icon;
  final Function(String?) onChanged;

  const _PaymentMethodTile({
    required this.value,
    required this.groupValue,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF6C63FF) : Colors.grey[200]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF6C63FF).withOpacity(0.1) : Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: isSelected ? const Color(0xFF6C63FF) : Colors.grey),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: isSelected ? const Color(0xFF6C63FF) : Colors.black)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            Radio<String>(
              value: value,
              groupValue: groupValue,
              activeColor: const Color(0xFF6C63FF),
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
