import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'admin_common.dart';

const _ticketStates = ['new', 'in_progress', 'done'];

class AdminServicePage extends StatefulWidget {
  const AdminServicePage({super.key});

  @override
  State<AdminServicePage> createState() => _AdminServicePageState();
}

class _AdminServicePageState extends State<AdminServicePage> {
  final _search = TextEditingController();
  String _query = '';
  String _filter = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    final status = data['status'] as String? ?? 'new';
    if (_filter != 'all' && status != _filter) return false;

    final q = _query.toLowerCase();
    if (q.isEmpty) return true;

    return (data['title'] as String? ?? '').toLowerCase().contains(q) ||
        (data['customerName'] as String? ?? '').toLowerCase().contains(q) ||
        (data['phone'] as String? ?? '').toLowerCase().contains(q) ||
        (data['address'] as String? ?? '').toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('serviceTickets')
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

        final all = snapshot.data!.docs;
        int countOf(String state) => all
            .where((d) => (d.data()['status'] as String? ?? 'new') == state)
            .length;
        final docs = all.where(_matches).toList();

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
                        for (final state in _ticketStates) ...[
                          Expanded(
                            child: AdminStatCard(
                              label: labelOf(state),
                              value: '${countOf(state)}',
                              icon: Icons.build_outlined,
                              color: statusColor(state),
                            ),
                          ),
                          if (state != _ticketStates.last)
                            const SizedBox(width: 10),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    AdminSearchField(
                      controller: _search,
                      hint: 'Search by title, customer, phone or address',
                      onChanged: (v) => setState(() => _query = v.trim()),
                    ),
                    const SizedBox(height: 12),
                    FilterChipsRow(
                      options: const ['all', ..._ticketStates],
                      selected: _filter,
                      onSelected: (v) => setState(() => _filter = v),
                    ),
                    const SizedBox(height: 16),
                    if (docs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No service tickets found.\nCustomers create tickets from Home → Service.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.body),
                          ),
                        ),
                      )
                    else
                      _TicketsGrid(docs: docs),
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

/// Lays out ticket cards in 1, 2 or 3 columns depending on available width.
class _TicketsGrid extends StatelessWidget {
  const _TicketsGrid({required this.docs});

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
                child: _TicketCard(doc: d),
              ),
          ],
        );
      },
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.doc});

  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final title = data['title'] as String? ?? 'Service request';
    final customer = data['customerName'] as String? ?? '-';
    final phone = data['phone'] as String? ?? '-';
    final address = data['address'] as String? ?? '-';
    final description = data['description'] as String? ?? '';
    final status = data['status'] as String? ?? 'new';

    final i = _ticketStates.indexOf(status);
    final next = (i >= 0 && i < _ticketStates.length - 1)
        ? _ticketStates[i + 1]
        : null;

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
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              StatusChip(status: status),
            ],
          ),
          const SizedBox(height: 6),
          Text('Customer: $customer', style: const TextStyle(fontSize: 13)),
          Text('Phone: $phone', style: const TextStyle(fontSize: 13)),
          Text(
            'Address: $address',
            style: const TextStyle(fontSize: 13, color: AppColors.body),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              description,
              style: const TextStyle(fontSize: 13, color: AppColors.body),
            ),
          ],
          if (next != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => runAdminAction(
                  context,
                  () => doc.reference.update({'status': next}),
                  'Ticket moved to ${labelOf(next)}',
                ),
                child: Text('Move to ${labelOf(next)}'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
