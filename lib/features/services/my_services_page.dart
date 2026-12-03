import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'service_booking_page.dart';

class MyServicesPage extends StatelessWidget {
  const MyServicesPage({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My services')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => ServiceBookingPage(uid: uid))),
        icon: const Icon(Icons.add),
        label: const Text('Book service'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        // Filters by the customer's own uid, which matches the Firestore rule.
        stream: FirebaseFirestore.instance
            .collection('serviceTickets')
            .where('userId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load your services: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs.toList()
            ..sort((a, b) => _createdMillis(b).compareTo(_createdMillis(a)));

          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No service requests yet.\nTap "Book service" to request one.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.body),
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _ServiceCard(doc: docs[i]),
          );
        },
      ),
    );
  }

  /// Pending server timestamps are null, so treat them as "just now".
  static int _createdMillis(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final ts = d.data()['createdAt'];
    if (ts is Timestamp) return ts.millisecondsSinceEpoch;
    return DateTime.now().millisecondsSinceEpoch;
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.doc});

  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  static const _steps = ['new', 'in_progress', 'done'];
  static const _labels = ['Received', 'In progress', 'Completed'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final data = doc.data();
    final title = data['title'] as String? ?? 'Service';
    final status = data['status'] as String? ?? 'new';
    final address = data['address'] as String? ?? '-';
    final description = data['description'] as String? ?? '';
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    final date = createdAt == null
        ? 'Just now'
        : '${createdAt.day}/${createdAt.month}/${createdAt.year}';

    final current = _steps.indexOf(status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Text(
                date,
                style: const TextStyle(fontSize: 12, color: AppColors.body),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            address,
            style: const TextStyle(fontSize: 12, color: AppColors.body),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(fontSize: 13, color: scheme.onSurface),
            ),
          ],
          const SizedBox(height: 12),
          // Status timeline: New -> In progress -> Done
          Row(
            children: [
              for (var i = 0; i < _steps.length; i++) ...[
                _Step(
                  label: _labels[i],
                  done: current >= i,
                  active: current == i,
                ),
                if (i < _steps.length - 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      color: current > i ? AppColors.accent : AppColors.border,
                    ),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.done, required this.active});

  final String label;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = done ? AppColors.accent : AppColors.border;
    return Column(
      children: [
        Icon(
          done ? Icons.check_circle : Icons.radio_button_unchecked,
          color: color,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: active ? FontWeight.w700 : FontWeight.w400,
            color: AppColors.body,
          ),
        ),
      ],
    );
  }
}
