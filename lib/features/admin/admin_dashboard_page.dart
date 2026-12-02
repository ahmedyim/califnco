import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import 'admin_common.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('orders').snapshots(),
      builder: (context, orderSnap) {
        if (orderSnap.hasError) return _error(orderSnap.error);
        if (!orderSnap.hasData) return const _Loading();

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db
              .collection('users')
              .where('role', isEqualTo: 'dealer')
              .snapshots(),
          builder: (context, dealerSnap) {
            if (dealerSnap.hasError) return _error(dealerSnap.error);
            if (!dealerSnap.hasData) return const _Loading();

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db.collection('serviceTickets').snapshots(),
              builder: (context, ticketSnap) {
                if (ticketSnap.hasError) return _error(ticketSnap.error);
                if (!ticketSnap.hasData) return const _Loading();

                final orders = orderSnap.data!.docs;
                final dealers = dealerSnap.data!.docs;
                final tickets = ticketSnap.data!.docs;

                final revenue = orders.fold<int>(
                  0,
                  (sum, d) => sum + asInt(d.data()['total']),
                );
                final openOrders = orders
                    .where(
                      (d) =>
                          (d.data()['status'] as String? ?? 'placed') !=
                          'delivered',
                    )
                    .length;
                final pendingDealers = dealers
                    .where((d) => d.data()['status'] == 'pending')
                    .length;
                final approvedDealers = dealers
                    .where((d) => d.data()['status'] == 'approved')
                    .length;
                final openTickets = tickets
                    .where(
                      (d) => (d.data()['status'] as String? ?? 'new') != 'done',
                    )
                    .length;

                final stats = [
                  _StatData(
                    'Total orders',
                    '${orders.length}',
                    Icons.receipt_long,
                  ),
                  _StatData(
                    'Revenue',
                    rupees(revenue),
                    Icons.currency_rupee,
                    color: AppColors.accent,
                  ),
                  _StatData(
                    'Open orders',
                    '$openOrders',
                    Icons.local_shipping_outlined,
                    color: AppColors.warning,
                  ),
                  _StatData(
                    'Pending dealers',
                    '$pendingDealers',
                    Icons.hourglass_top,
                    color: AppColors.warning,
                  ),
                  _StatData(
                    'Approved dealers',
                    '$approvedDealers',
                    Icons.verified,
                    color: AppColors.accent,
                  ),
                  _StatData(
                    'Open service tickets',
                    '$openTickets',
                    Icons.build_outlined,
                  ),
                ];

                return _Content(stats: stats);
              },
            );
          },
        );
      },
    );
  }

  Widget _error(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Error: $error', textAlign: TextAlign.center),
      ),
    );
  }
}

class _StatData {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatData(
    this.label,
    this.value,
    this.icon, {
    this.color = AppColors.primary,
  });
}

class _Content extends StatelessWidget {
  const _Content({required this.stats});

  final List<_StatData> stats;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        // Columns grow with the available width.
        final columns = width >= 1400
            ? 4
            : width >= 1000
            ? 3
            : width >= 600
            ? 2
            : 1;

        // Keep content readable on very wide screens.
        const maxContentWidth = 1200.0;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxContentWidth),
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: width >= 900 ? 32 : 16,
                vertical: 24,
              ),
              children: [
                Text(
                  'Overview',
                  style: TextStyle(
                    fontSize: width >= 900 ? 28 : 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: columns,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  // Shorter cards on wide screens, taller on phones.
                  childAspectRatio: columns >= 3 ? 2.2 : 1.7,
                  children: [
                    for (final s in stats)
                      AdminStatCard(
                        label: s.label,
                        value: s.value,
                        icon: s.icon,
                        color: s.color,
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}
