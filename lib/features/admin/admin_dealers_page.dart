import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'admin_common.dart';

class AdminDealersPage extends StatefulWidget {
  const AdminDealersPage({super.key});

  @override
  State<AdminDealersPage> createState() => _AdminDealersPageState();
}

class _AdminDealersPageState extends State<AdminDealersPage> {
  final _search = TextEditingController();
  String _query = '';
  String _filter = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'dealer')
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

        final all = snapshot.data!.docs;
        int countOf(String status) =>
            all.where((d) => d.data()['status'] == status).length;

        final q = _query.toLowerCase();
        final docs = all.where((d) {
          final data = d.data();
          final status = data['status'] as String? ?? 'pending';
          if (_filter != 'all' && status != _filter) return false;
          if (q.isEmpty) return true;
          return (data['name'] as String? ?? '').toLowerCase().contains(q) ||
              (data['email'] as String? ?? '').toLowerCase().contains(q);
        }).toList()..sort((a, b) => _rank(a).compareTo(_rank(b)));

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
                    Row(
                      children: [
                        Expanded(
                          child: AdminStatCard(
                            label: 'Pending',
                            value: '${countOf('pending')}',
                            icon: Icons.hourglass_top,
                            color: AppColors.warning,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AdminStatCard(
                            label: 'Approved',
                            value: '${countOf('approved')}',
                            icon: Icons.verified,
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AdminStatCard(
                            label: 'Rejected',
                            value: '${countOf('rejected')}',
                            icon: Icons.block,
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AdminSearchField(
                      controller: _search,
                      hint: 'Search dealers by name or email',
                      onChanged: (v) => setState(() => _query = v.trim()),
                    ),
                    const SizedBox(height: 12),
                    FilterChipsRow(
                      options: const ['all', 'pending', 'approved', 'rejected'],
                      selected: _filter,
                      onSelected: (v) => setState(() => _filter = v),
                    ),
                    const SizedBox(height: 16),
                    if (docs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No dealers found',
                            style: TextStyle(color: AppColors.body),
                          ),
                        ),
                      )
                    else
                      _DealersGrid(docs: docs),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Pending first, then approved, then rejected.
  static int _rank(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    switch (d.data()['status']) {
      case 'pending':
        return 0;
      case 'approved':
        return 1;
      default:
        return 2;
    }
  }
}

/// Lays out dealer cards in 1, 2 or 3 columns depending on available width.
class _DealersGrid extends StatelessWidget {
  const _DealersGrid({required this.docs});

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
                child: _DealerCard(doc: d),
              ),
          ],
        );
      },
    );
  }
}

class _DealerCard extends StatelessWidget {
  const _DealerCard({required this.doc});

  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final name = data['name'] as String? ?? 'Dealer';
    final email = data['email'] as String? ?? '-';
    final status = data['status'] as String? ?? 'pending';

    Future<void> setStatus(String value) => runAdminAction(
      context,
      () => doc.reference.update({'status': value}),
      '$name ${value == 'approved' ? 'approved' : 'rejected'}',
    );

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
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primarySoft,
                child: Text(
                  name.isEmpty ? '?' : name[0].toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.body,
                      ),
                    ),
                  ],
                ),
              ),
              StatusChip(status: status),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (status != 'approved')
                Expanded(
                  child: FilledButton(
                    onPressed: () => setStatus('approved'),
                    child: const Text('Approve'),
                  ),
                ),
              if (status != 'approved' && status != 'rejected')
                const SizedBox(width: 8),
              if (status != 'rejected')
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setStatus('rejected'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    child: const Text('Reject'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
