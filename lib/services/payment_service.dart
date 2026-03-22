import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';

final paymentServiceProvider = Provider<PaymentService>((ref) => PaymentService());

class PaymentResult {
  final bool success;
  final String? paymentIntentId;
  final String? error;

  const PaymentResult({required this.success, this.paymentIntentId, this.error});
}

class PaymentService {
  // Configure Stripe publishable key
  static const stripePublishableKey = 'pk_test_51RUSGERev1SsqUYyn4F3YkrFfxQp0v34el8Rkj2q4tEpaauTdg3DS2QyPrfbO42nkTVfGwMXqFQfDu0lfTwvEkxV00g4VrXe2B';

  static Future<void> init() async {
    Stripe.publishableKey = stripePublishableKey;
    await Stripe.instance.applySettings();
  }

  // Create payment intent via your backend/Supabase Edge Function
  Future<PaymentResult> processStripePayment({
    required BuildContext context,
    required double amount,
    required String currency,
    required String customerEmail,
  }) async {
    try {
      // Create PaymentIntent - call your Supabase Edge Function
      final response = await _createPaymentIntent(amount, currency, customerEmail);
      final clientSecret = response['client_secret'];

      // Initialize payment sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'ShopApp',
          googlePay: const PaymentSheetGooglePay(
            merchantCountryCode: 'FR',
            currencyCode: 'EUR',
            testEnv: true,
          ),
          applePay: const PaymentSheetApplePay(merchantCountryCode: 'FR'),
          style: ThemeMode.system,
        ),
      );

      // Present payment sheet
      await Stripe.instance.presentPaymentSheet();

      return PaymentResult(
        success: true,
        paymentIntentId: response['id'],
      );
    } on StripeException catch (e) {
      return PaymentResult(
        success: false,
        error: e.error.message,
      );
    } catch (e) {
      return PaymentResult(success: false, error: e.toString());
    }
  }

  Future<Map<String, dynamic>> _createPaymentIntent(
    double amount,
    String currency,
    String email,
  ) async {
    // Call your Supabase Edge Function to create payment intent
    // Deploy this edge function in your Supabase project
    final response = await http.post(
      Uri.parse('https://vbycpgtpddsjzaqxftvi.supabase.co/functions/v1/create-payment-intent'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZieWNwZ3RwZGRzanphcXhmdHZpIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzMxMzkxOTgsImV4cCI6MjA4ODcxNTE5OH0.gX72WUkqNa8laoGODGbGsk_mRxnpwmB681y5ZsDsWu8',
      },
      body: json.encode({
        'amount': (amount * 100).round(), // Stripe uses cents
        'currency': currency,
        'email': email,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to create payment intent');
    }

    return json.decode(response.body);
  }
}
