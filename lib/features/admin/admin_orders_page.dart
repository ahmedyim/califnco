import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import 'admin_common.dart';

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  final _search = TextEditingController();
  String _query = '';
  String _status = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    final status = data['status'] as String? ?? 'placed';
    if (_status != 'all' && status != _status) return false;

    final q = _query.toLowerCase();
    if (q.isEmpty) return true;

    final items = ((data['items'] as List<dynamic>?) ?? [])
        .map((e) => '${(e as Map)['name'] ?? ''}')
        .join(' ')
        .toLowerCase();

    return d.id.toLowerCase().contains(q) ||
        (data['userId'] as String? ?? '').toLowerCase().contains(q) ||
        (data['paymentId'] as String? ?? '').toLowerCase().contains(q) ||
        items.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Error: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs.where(_matches).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Centers the content and caps its width on large screens.
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AdminSearchField(
                      controller: _search,
                      hint: 'Search by order ID, user, item or payment ID',
                      onChanged: (v) => setState(() => _query = v.trim()),
                    ),
                    const SizedBox(height: 12),
                    FilterChipsRow(
                      options: const ['all', ...kOrderStatuses],
                      selected: _status,
                      onSelected: (v) => setState(() => _status = v),
                    ),
                    const SizedBox(height: 16),
                    if (docs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No orders found',
                            style: TextStyle(color: AppColors.body),
                          ),
                        ),
                      )
                    else
                      _OrdersGrid(docs: docs),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Lays out order cards in 1, 2 or 3 columns depending on available width.
class _OrdersGrid extends StatelessWidget {
  const _OrdersGrid({required this.docs});

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;

  static const double _gap = 12;

  int _columnsFor(double width) {
    if (width >= 1000) return 3; // large screens / desktop
    if (width >= 640) return 2; // tablets
    return 1; // phones
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = _columnsFor(constraints.maxWidth);
        final cardWidth =
            (constraints.maxWidth - _gap * (columns - 1)) / columns;

        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final d in docs)
              SizedBox(
                width: cardWidth,
                child: _OrderCard(doc: d),
              ),
          ],
        );
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.doc});

  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final status = data['status'] as String? ?? 'placed';
    final total = asInt(data['total']);
    final items = (data['items'] as List<dynamic>?) ?? [];
    final paid = data['paymentStatus'] as String? ?? '-';
    final userId = data['userId'] as String? ?? '-';
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    final date = createdAt == null
        ? 'Just now'
        : '${createdAt.day}/${createdAt.month}/${createdAt.year}';
    final itemNames = items
        .map((e) => '${(e as Map)['name'] ?? ''} × ${(e)['quantity'] ?? 1}')
        .join(', ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Order #${doc.id.substring(0, 6).toUpperCase()}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              StatusChip(status: status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$date · payment: $paid',
            style: const TextStyle(fontSize: 12, color: AppColors.body),
          ),
          Text(
            'User: ${userId.length > 8 ? userId.substring(0, 8) : userId}',
            style: const TextStyle(fontSize: 12, color: AppColors.body),
          ),
          if (itemNames.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              itemNames,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  rupees(total),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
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
                    () => doc.reference.update({'status': value}),
                    'Order moved to ${labelOf(value)}',
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
