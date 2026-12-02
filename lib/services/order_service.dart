import 'package:cloud_firestore/cloud_firestore.dart';

import 'cart_service.dart';

class OrderService {
  /// Saves the order to Firestore and returns its document ID.
  /// paymentStatus is 'paid' for real Razorpay payments and 'simulated' for test checkout.
  /// Admin and Orders screens read this same collection, so they update live.
  static Future<String> placeOrder({
    required String uid,
    required List<CartItem> items,
    required int total,
    required String paymentId,
    required String paymentStatus,
    // ✅ Added Location Parameters
    required String deliveryAddress,
    required double lat,
    required double lng,
  }) async {
    final ref = FirebaseFirestore.instance.collection('orders').doc();

    await ref.set({
      'orderId': ref.id,
      'userId': uid,
      'items': items
          .map(
            (i) => {
              'productId': i.product.id,
              'name': i.product.name,
              'price': i.unitPrice,
              'quantity': i.quantity,
            },
          )
          .toList(),
      'total': total,
      'status': 'placed',
      'paymentId': paymentId,
      'paymentStatus': paymentStatus,
      'createdAt': FieldValue.serverTimestamp(),

      // Saving Location to Firestore Database
      'deliveryAddress': deliveryAddress,
      'lat': lat,
      'lng': lng,
    });

    return ref.id;
  }
}
