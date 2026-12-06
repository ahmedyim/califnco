import 'dart:async';

import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/money.dart';

enum PaymentMode { simulated, razorpay }

class PaymentResult {
  const PaymentResult.success(this.paymentId, {this.simulated = false})
    : ok = true,
      message = null;

  const PaymentResult.failure(this.message)
    : ok = false,
      paymentId = null,
      simulated = false;

  final bool ok;
  final String? paymentId;
  final String? message;
  final bool simulated;
}

class PaymentService {
  /// Use PaymentMode.simulated if you need the offline checkout sheet.
  static const mode = PaymentMode.razorpay;

  /// Test Key ID (public). Passed at build time, never hardcoded:
  ///   flutter run --dart-define=RAZORPAY_KEY_ID=rzp_test_xxxx
  /// The Key Secret must never be placed in the app.
  static const _razorpayKeyId = String.fromEnvironment(
    'RAZORPAY_KEY_ID',
    defaultValue: '',
  );

  Future<PaymentResult> pay(
    BuildContext context, {
    required int amountRupees,
    required String email,
  }) {
    if (mode == PaymentMode.razorpay) {
      return _payWithRazorpay(amountRupees: amountRupees, email: email);
    }
    return _paySimulated(context, amountRupees: amountRupees);
  }

  // ---------- Simulated test-mode checkout ----------

  Future<PaymentResult> _paySimulated(
    BuildContext context, {
    required int amountRupees,
  }) async {
    final result = await showModalBottomSheet<PaymentResult>(
      context: context,
      isDismissible: false,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SimulatedCheckout(amountRupees: amountRupees),
    );
    return result ?? const PaymentResult.failure('Payment cancelled.');
  }

  // ---------- Real Razorpay test-mode checkout ----------

  Future<PaymentResult> _payWithRazorpay({
    required int amountRupees,
    required String email,
  }) {
    if (_razorpayKeyId.isEmpty) {
      return Future.value(
        const PaymentResult.failure(
          'Razorpay key missing. Build with --dart-define=RAZORPAY_KEY_ID=rzp_test_...',
        ),
      );
    }

    final completer = Completer<PaymentResult>();
    final razorpay = Razorpay();

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) {
      if (!completer.isCompleted) {
        completer.complete(PaymentResult.success(r.paymentId));
      }
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      if (!completer.isCompleted) {
        // Covers failed payments and the user closing the checkout.
        completer.complete(
          PaymentResult.failure(r.message ?? 'Payment was not completed.'),
        );
      }
    });

    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse r) {});

    try {
      razorpay.open({
        'key': _razorpayKeyId,
        'amount': amountRupees * 100, // paise
        'currency': 'INR',
        'name': 'Califnco',
        'description': 'Water purifier order',
        'prefill': {'email': email},
        'theme': {'color': '#0B6BCB'},
      });
    } catch (e) {
      if (!completer.isCompleted) {
        completer.complete(PaymentResult.failure('Could not open payment: $e'));
      }
    }

    return completer.future.whenComplete(razorpay.clear);
  }
}

class _SimulatedCheckout extends StatefulWidget {
  const _SimulatedCheckout({required this.amountRupees});

  final int amountRupees;

  @override
  State<_SimulatedCheckout> createState() => _SimulatedCheckoutState();
}

class _SimulatedCheckoutState extends State<_SimulatedCheckout> {
  static const _methods = ['Card', 'UPI', 'Net banking'];

  String _method = 'UPI';
  bool _processing = false;

  Future<void> _pay({required bool succeed}) async {
    setState(() => _processing = true);
    // Simulates the network round trip to a payment gateway.
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

    Navigator.pop(
      context,
      succeed
          ? PaymentResult.success(
              'sim_${DateTime.now().millisecondsSinceEpoch}',
              simulated: true,
            )
          : const PaymentResult.failure('Payment failed (test simulation).'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lock_outline, color: AppColors.accent),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Secure checkout · Test mode',
                    style: TextStyle(fontSize: 12, color: AppColors.body),
                  ),
                ),
                if (!_processing)
                  IconButton(
                    tooltip: 'Cancel',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(
                      context,
                      const PaymentResult.failure('Payment cancelled.'),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Pay ${rupees(widget.amountRupees)}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Payment method',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final m in _methods)
                  ChoiceChip(
                    label: Text(m),
                    selected: _method == m,
                    onSelected: _processing
                        ? null
                        : (_) => setState(() => _method = m),
                    selectedColor: AppColors.primarySoft,
                    labelStyle: TextStyle(
                      color: _method == m ? AppColors.primary : AppColors.body,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (_processing)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text(
                        'Processing payment…',
                        style: TextStyle(color: AppColors.body),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: () => _pay(succeed: true),
                  child: Text('Pay ${rupees(widget.amountRupees)}'),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => _pay(succeed: false),
                  child: const Text('Simulate a failed payment'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
