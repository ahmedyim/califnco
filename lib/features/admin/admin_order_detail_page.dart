import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../core/utils/profile.dart';
import 'admin_common.dart';

class AdminOrderDetailPage extends StatelessWidget {
  const AdminOrderDetailPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance.collection('orders').doc(orderId);

    return Scaffold(
      appBar: AppBar(
        title: Text('Order #${orderId.substring(0, 6).toUpperCase()}'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: ref.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final doc = snapshot.data!;
          if (!doc.exists) {
            return const Center(child: Text('This order no longer exists.'));
          }
          final data = doc.data()!;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _StatusCard(ref: ref, data: data),
                  const SizedBox(height: 12),
                  _CustomerCard(data: data),
                  const SizedBox(height: 12),
                  _ItemsCard(data: data),
                  const SizedBox(height: 12),
                  _PaymentCard(data: data),
                  const SizedBox(height: 12),
                  _TimelineCard(data: data),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Shared card look, theme-aware.
class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppColors.body,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.body),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Current status, with a dropdown to change it.
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.ref, required this.data});

  final DocumentReference<Map<String, dynamic>> ref;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final status = data['status'] as String? ?? 'placed';

    return _Card(
      title: 'STATUS',
      child: Row(
        children: [
          StatusChip(status: status),
          const Spacer(),
          DropdownButton<String>(
            value: kOrderStatuses.contains(status) ? status : 'placed',
            underline: const SizedBox.shrink(),
            items: [
              for (final s in kOrderStatuses)
                DropdownMenuItem(value: s, child: Text(labelOf(s))),
            ],
            onChanged: (value) {
              if (value == null || value == status) return;
              runAdminAction(
                context,
                () => ref.update({
                  'status': value,
                  'statusHistory': FieldValue.arrayUnion([
                    {'status': value, 'at': Timestamp.now()},
                  ]),
                }),
                'Order moved to ${labelOf(value)}',
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final userId = data['userId'] as String? ?? '';
    final savedName = data['customerName'] as String?;
    final role = data['customerRole'] as String? ?? 'customer';

    return _Card(
      title: 'CUSTOMER',
      child: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        // Loads the live profile for email and phone. Skipped if no user id.
        future: userId.isEmpty
            ? null
            : FirebaseFirestore.instance.collection('users').doc(userId).get(),
        builder: (context, snap) {
          final profile = snap.data?.data();
          final name = (savedName != null && savedName.isNotEmpty)
              ? savedName
              : profileName(profile);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Row('Name', name),
              _Row('Account', role == 'dealer' ? 'Dealer' : 'Customer'),
              _Row('Email', profile?['email'] as String? ?? '-'),
              _Row(
                'Phone',
                profilePhone(profile).isEmpty ? '-' : profilePhone(profile),
              ),
              _Row('User ID', userId.isEmpty ? '-' : userId),
            ],
          );
        },
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final items = (data['items'] as List<dynamic>?) ?? [];

    return _Card(
      title: 'ITEMS',
      child: Column(
        children: [
          for (final raw in items)
            Builder(
              builder: (_) {
                final item = raw as Map<String, dynamic>;
                final qty = asInt(item['quantity'] ?? 1);
                final unit = asInt(item['unitPrice'] ?? item['price']);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item['name'] ?? '-'}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text('× $qty'),
                      const SizedBox(width: 16),
                      Text(rupees(unit * qty)),
                    ],
                  ),
                );
              },
            ),
          const Divider(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                rupees(asInt(data['total'])),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'PAYMENT',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Row('Status', '${data['paymentStatus'] ?? '-'}'),
          _Row('Payment ID', '${data['paymentId'] ?? '-'}'),
          _Row('Amount', rupees(asInt(data['total']))),
          _Row('Currency', 'INR'),
        ],
      ),
    );
  }
}

/// Every status change with its time, from statusHistory.
class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final created = (data['createdAt'] as Timestamp?)?.toDate();
    final history = (data['statusHistory'] as List<dynamic>?) ?? [];

    final entries = <_TimelineEntry>[
      if (created != null) _TimelineEntry(label: 'Placed', at: created),
      for (final h in history)
        if (h is Map && h['status'] != null)
          _TimelineEntry(
            label: labelOf('${h['status']}'),
            at: (h['at'] as Timestamp?)?.toDate(),
          ),
    ];

    return _Card(
      title: 'TIMELINE',
      child: entries.isEmpty
          ? const Text(
              'No history yet.',
              style: TextStyle(color: AppColors.body),
            )
          : Column(
              children: [
                for (final e in entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.circle,
                          size: 10,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(e.label)),
                        Text(
                          e.at == null ? '-' : _formatTime(e.at!),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.body,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  static String _formatTime(DateTime t) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '${t.day}/${t.month}/${t.year} $hh:$mm';
  }
}

class _TimelineEntry {
  const _TimelineEntry({required this.label, required this.at});

  final String label;
  final DateTime? at;
}
