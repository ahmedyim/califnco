import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../address_map_picker.dart';
import '../../core/utils/money.dart';
import '../../services/cart_service.dart';
import '../../services/order_service.dart';
import '../../services/payment_service.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key, required this.uid});

  final String uid;

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  bool _placing = false;

  // ✅ Location state variables
  String _deliveryAddress = '';
  double? _lat;
  double? _lng;
  bool _isLoadingLocation = true;

  @override
  void initState() {
    super.initState();
    _loadDefaultAddress();
  }

  // ✅ Fetch the saved address from the user's profile
  Future<void> _loadDefaultAddress() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _deliveryAddress = data['address'] as String? ?? '';
          _lat = (data['lat'] as num?)?.toDouble();
          _lng = (data['lng'] as num?)?.toDouble();
        });
      }
    } catch (_) {
      // Ignore errors, just leave location empty
    } finally {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  // ✅ Open the map picker to select/change location
  Future<void> _pickLocation() async {
    final initialCenter = (_lat != null && _lng != null)
        ? LatLng(_lat!, _lng!)
        : const LatLng(28.6139, 77.2090); // Default New Delhi

    final picked = await Navigator.push<PickedAddress>(
      context,
      MaterialPageRoute(
        builder: (_) => AddressMapPicker(
          geoapifyApiKey:
              'YOUR_GEOAPIFY_API_KEY', // 👈 Put your Geoapify key here
          initialCenter: initialCenter,
          initialAddress: _deliveryAddress,
        ),
      ),
    );

    if (picked != null) {
      setState(() {
        _deliveryAddress = picked.formattedAddress;
        _lat = picked.lat;
        _lng = picked.lng;
      });
    }
  }

  Future<void> _checkout(CartService cart) async {
    // ✅ Check if location is selected before proceeding
    if (_lat == null || _lng == null || _deliveryAddress.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a delivery location first.'),
        ),
      );
      await _pickLocation();
      return; // Stop checkout until location is set
    }

    setState(() => _placing = true);
    try {
      // 1. Take payment first. No order is saved unless it succeeds.
      final payment = await PaymentService().pay(
        context,
        amountRupees: cart.total,
        email: FirebaseAuth.instance.currentUser?.email ?? '',
      );

      if (!payment.ok) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(payment.message ?? 'Payment failed')),
        );
        return;
      }

      // 2. Payment succeeded, save the order with location details.
      final orderId = await OrderService.placeOrder(
        uid: widget.uid,
        items: cart.items,
        total: cart.total,
        paymentId: payment.paymentId!,
        paymentStatus: payment.simulated ? 'simulated' : 'paid',
        deliveryAddress: _deliveryAddress,
        lat: _lat!,
        lng: _lng!,
      );

      cart.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Payment successful. Order #${orderId.substring(0, 6).toUpperCase()} placed.',
          ),
        ),
      );

      // Reset location state for next order
      setState(() {
        _deliveryAddress = '';
        _lat = null;
        _lng = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not place order: $e')));
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: ListenableBuilder(
        listenable: CartService.instance,
        builder: (context, _) {
          final cart = CartService.instance;

          if (cart.items.isEmpty) {
            return Center(
              child: Text(
                'Your cart is empty',
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 16),
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Text(
                  'Your cart',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),

              // ✅ Delivery Location Banner
              if (!_isLoadingLocation)
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (_lat != null)
                          ? scheme.outlineVariant.withValues(alpha: 0.3)
                          : scheme.error.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        color: (_lat != null) ? scheme.primary : scheme.error,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _deliveryAddress.isEmpty
                              ? 'No delivery location selected'
                              : _deliveryAddress,
                          style: TextStyle(
                            fontSize: 13,
                            color: (_lat != null)
                                ? scheme.onSurfaceVariant
                                : scheme.error,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(
                        onPressed: _pickLocation,
                        child: Text(_lat != null ? 'Change' : 'Select'),
                      ),
                    ],
                  ),
                ),

              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: cart.items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _CartRow(item: cart.items[i]),
                ),
              ),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  boxShadow: [
                    BoxShadow(
                      color: scheme.shadow.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          rupees(cart.total),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: _placing ? null : () => _checkout(cart),
                        child: _placing
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: scheme.onPrimary,
                                ),
                              )
                            : const Text(
                                'Place order',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cart = CartService.instance;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.product.icon, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  rupees(item.lineTotal),
                  style: TextStyle(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          _QtyButton(
            icon: Icons.remove,
            onTap: () => cart.setQuantity(item.product.id, item.quantity - 1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '${item.quantity}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          _QtyButton(
            icon: Icons.add,
            onTap: () => cart.setQuantity(item.product.id, item.quantity + 1),
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: scheme.onPrimaryContainer),
      ),
    );
  }
}
