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

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'Overview',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.7,
                      children: [
                        AdminStatCard(
                          label: 'Total orders',
                          value: '${orders.length}',
                          icon: Icons.receipt_long,
                        ),
                        AdminStatCard(
                          label: 'Revenue',
                          value: rupees(revenue),
                          icon: Icons.currency_rupee,
                          color: AppColors.accent,
                        ),
                        AdminStatCard(
                          label: 'Open orders',
                          value: '$openOrders',
                          icon: Icons.local_shipping_outlined,
                          color: AppColors.warning,
                        ),
                        AdminStatCard(
                          label: 'Pending dealers',
                          value: '$pendingDealers',
                          icon: Icons.hourglass_top,
                          color: AppColors.warning,
                        ),
                        AdminStatCard(
                          label: 'Approved dealers',
                          value: '$approvedDealers',
                          icon: Icons.verified,
                          color: AppColors.accent,
                        ),
                        AdminStatCard(
                          label: 'Open service tickets',
                          value: '$openTickets',
                          icon: Icons.build_outlined,
                        ),
                      ],
                    ),
                  ],
                );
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

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}
