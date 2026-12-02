import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/utils/money.dart';
import '../orders/orders_page.dart';

/// Gradient summary card with an eye toggle, order counts, and a link to Orders.
/// Customers see "Total spent". Dealers see "Total purchases".
/// Amounts start hidden each time the card is created.
class AccountSummaryCard extends StatefulWidget {
  const AccountSummaryCard({
    super.key,
    required this.uid,
    this.isDealer = false,
  });

  final String uid;
  final bool isDealer;

  @override
  State<AccountSummaryCard> createState() => _AccountSummaryCardState();
}

class _AccountSummaryCardState extends State<AccountSummaryCard> {
  // Amounts stay hidden until the user taps the eye icon.
  bool _hidden = true;

  String get _maskedId {
    final id = widget.uid;
    final tail = id.length >= 4 ? id.substring(id.length - 4) : id;
    return '•••• •••• •••• ${tail.toUpperCase()}';
  }

  void _openOrders() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Your orders')),
          body: OrdersPage(uid: widget.uid),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('userId', isEqualTo: widget.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _CardShell(
            child: Text(
              'Could not load your summary.',
              style: TextStyle(color: scheme.onPrimary),
            ),
          );
        }
        if (!snapshot.hasData) {
          return _CardShell(
            child: SizedBox(
              height: 120,
              child: Center(
                child: CircularProgressIndicator(color: scheme.onPrimary),
              ),
            ),
          );
        }

        final docs = snapshot.data!.docs;
        final count = docs.length;
        final total = docs.fold<int>(
          0,
          (sum, d) => sum + asInt(d.data()['total']),
        );
        final pending = docs
            .where(
              (d) => (d.data()['status'] as String? ?? 'placed') != 'delivered',
            )
            .length;

        final totalLabel = widget.isDealer ? 'Total purchases' : 'Total spent';
        final accountLabel = widget.isDealer
            ? 'Dealer account'
            : 'Your account';

        return _CardShell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      accountLabel,
                      style: TextStyle(
                        color: scheme.onPrimary.withValues(
                          alpha: 0.8,
                        ), // ✅ Dynamic subtitle
                        fontSize: 13,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _hidden ? 'Show amounts' : 'Hide amounts',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _hidden = !_hidden),
                    icon: Icon(
                      _hidden
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: scheme.onPrimary, // ✅ Dynamic icon color
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                totalLabel,
                style: TextStyle(
                  color: scheme.onPrimary.withValues(alpha: 0.8), // ✅ Dynamic
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _hidden ? '₹ ••••••' : rupees(total),
                style: TextStyle(
                  color: scheme.onPrimary, // ✅ Dynamic primary text
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _maskedId,
                style: TextStyle(
                  color: scheme.onPrimary.withValues(alpha: 0.8), // ✅ Dynamic
                  fontSize: 13,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                height: 1,
                color: scheme.onPrimary.withValues(alpha: 0.25),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _Stat(label: 'Orders', value: '$count'),
                  const SizedBox(width: 24),
                  _Stat(label: 'Pending', value: '$pending'),
                  const Spacer(),
                  FilledButton.tonal(
                    onPressed: _openOrders,
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.onPrimary.withValues(alpha: 0.2),
                      foregroundColor: scheme.onPrimary,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('View orders'),
                        SizedBox(width: 4),
                        Icon(Icons.chevron_right, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.tertiary], // ✅ Dynamic gradient
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: scheme.onPrimary.withValues(alpha: 0.8),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: scheme.onPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
