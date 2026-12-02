import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../core/utils/money.dart';
import '../../address_map_picker.dart';
import 'order_detail_page.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Text(
              'Your orders',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .where('userId', isEqualTo: uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('Could not load orders: ${snapshot.error}'),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs.toList()..sort(_newestFirst);

                if (docs.isEmpty) {
                  return Center(
                    child: Text(
                      'No orders yet',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 16,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: docs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _OrderCard(doc: docs[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static int _newestFirst(
    QueryDocumentSnapshot<Map<String, dynamic>> a,
    QueryDocumentSnapshot<Map<String, dynamic>> b,
  ) {
    final ta = (a.data()['createdAt'] as Timestamp?)?.toDate();
    final tb = (b.data()['createdAt'] as Timestamp?)?.toDate();
    if (ta == null && tb == null) return 0;
    if (ta == null) return -1;
    if (tb == null) return 1;
    return tb.compareTo(ta);
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.doc});

  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  // ✅ Map interaction for delivery location
  Future<void> _changeDeliveryLocation(BuildContext context) async {
    final data = doc.data();
    final currentLat = (data['lat'] as num?)?.toDouble() ?? 28.6139;
    final currentLng = (data['lng'] as num?)?.toDouble() ?? 77.2090;
    final currentAddress = data['deliveryAddress'] as String? ?? '';

    final picked = await Navigator.push<PickedAddress>(
      context,
      MaterialPageRoute(
        builder: (_) => AddressMapPicker(
          geoapifyApiKey: 'YOUR_GEOAPIFY_API_KEY', // Replace with your key
          initialCenter: LatLng(currentLat, currentLng),
          initialAddress: currentAddress,
        ),
      ),
    );

    if (picked != null) {
      await FirebaseFirestore.instance.collection('orders').doc(doc.id).update({
        'deliveryAddress': picked.formattedAddress,
        'lat': picked.lat,
        'lng': picked.lng,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final data = doc.data();
    final items = (data['items'] as List<dynamic>?) ?? [];
    final total = asInt(data['total']);
    final status = data['status'] as String? ?? 'placed';
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    final dateText = createdAt == null
        ? 'Just now'
        : '${createdAt.day}/${createdAt.month}/${createdAt.year}';

    // ✅ Fetch location data
    final deliveryAddress =
        data['deliveryAddress'] as String? ?? 'No location set';
    final lat = (data['lat'] as num?)?.toDouble();
    final lng = (data['lng'] as num?)?.toDouble();

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => OrderDetailPage(orderId: doc.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order #${doc.id.substring(0, 6).toUpperCase()}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  _StatusChip(status: status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '$dateText · ${items.length} item(s)',
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 6),

              // ✅ Delivery Location Section
              if (lat != null && lng != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme
                        .surfaceContainerHighest, // ✅ Dynamic grey background
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.location_on, size: 16, color: scheme.primary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          deliveryAddress,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(
                        onPressed: () => _changeDeliveryLocation(context),
                        child: const Text('Change'),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      rupees(total),
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Text(
                    'Track',
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(Icons.chevron_right, color: scheme.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = status.isEmpty
        ? 'Placed'
        : status[0].toUpperCase() + status.substring(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.primaryContainer, // ✅ Dynamic container color
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: scheme.onPrimaryContainer, // ✅ Dynamic text color
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
