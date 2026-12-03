import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/profile.dart';
import 'admin_common.dart';

class AdminCustomersPage extends StatefulWidget {
  const AdminCustomersPage({super.key});

  @override
  State<AdminCustomersPage> createState() => _AdminCustomersPageState();
}

class _AdminCustomersPageState extends State<AdminCustomersPage> {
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
    final status = data['status'] as String? ?? 'active';
    if (_filter != 'all' && status != _filter) return false;

    final q = _query.toLowerCase();
    if (q.isEmpty) return true;
    return profileName(data).toLowerCase().contains(q) ||
        (data['email'] as String? ?? '').toLowerCase().contains(q) ||
        profilePhone(data).contains(q);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'customer')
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
        final docs = all.where(_matches).toList()
          ..sort(
            (a, b) => profileName(a.data()).compareTo(profileName(b.data())),
          );

        int countOf(String s) =>
            all.where((d) => (d.data()['status'] ?? 'active') == s).length;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: AdminStatCard(
                    label: 'Customers',
                    value: '${all.length}',
                    icon: Icons.people_outline,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AdminStatCard(
                    label: 'Active',
                    value: '${countOf('active')}',
                    icon: Icons.check_circle_outline,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AdminStatCard(
                    label: 'Suspended',
                    value: '${countOf('suspended')}',
                    icon: Icons.block,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AdminSearchField(
              controller: _search,
              hint: 'Search by name, email or phone',
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
            const SizedBox(height: 12),
            FilterChipsRow(
              options: const ['all', 'active', 'suspended'],
              selected: _filter,
              onSelected: (v) => setState(() => _filter = v),
            ),
            const SizedBox(height: 16),
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No customers found',
                    style: TextStyle(color: AppColors.body),
                  ),
                ),
              ),
            for (final d in docs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CustomerCard(doc: d),
              ),
          ],
        );
      },
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.doc});

  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final name = profileName(data);
    final status = data['status'] as String? ?? 'active';

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => _CustomerDetailDialog(doc: doc),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primarySoft,
                child: Text(
                  name.isEmpty ? '?' : name[0].toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      data['email'] as String? ?? '-',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.body,
                      ),
                    ),
                    Text(
                      profilePhone(data).isEmpty
                          ? 'No phone'
                          : profilePhone(data),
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
        ),
      ),
    );
  }
}

class _CustomerDetailDialog extends StatefulWidget {
  const _CustomerDetailDialog({required this.doc});

  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  @override
  State<_CustomerDetailDialog> createState() => _CustomerDetailDialogState();
}

class _CustomerDetailDialogState extends State<_CustomerDetailDialog> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final data = widget.doc.data();
    _name = TextEditingController(text: profileName(data));
    _phone = TextEditingController(text: profilePhone(data));
    _email = TextEditingController(text: data['email'] as String? ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.doc.reference.update({
        'name': _name.text.trim(),
        'fullName': _name.text.trim(),
        'phone': _phone.text.trim(),
        'email': _email.text.trim(),
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Save failed: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setStatus(String status) async {
    await widget.doc.reference.update({'status': status});
    if (mounted) Navigator.pop(context);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Account marked $status')));
    }
  }

  Future<void> _confirmSuspend(bool suspend) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          suspend ? 'Suspend this account?' : 'Reactivate this account?',
        ),
        content: Text(
          suspend
              ? 'The customer will be blocked from placing orders and booking services.'
              : 'The customer will be able to use the app again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(suspend ? 'Suspend' : 'Reactivate'),
          ),
        ],
      ),
    );
    if (ok == true) await _setStatus(suspend ? 'suspended' : 'active');
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.doc.data();
    final status = data['status'] as String? ?? 'active';
    final suspended = status == 'suspended';
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();

    return AlertDialog(
      title: const Text('Customer details'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Text('Account status: '),
                  StatusChip(status: status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Joined: ${createdAt == null ? '-' : '${createdAt.day}/${createdAt.month}/${createdAt.year}'}',
                style: const TextStyle(fontSize: 12, color: AppColors.body),
              ),
              Text(
                'User ID: ${widget.doc.id}',
                style: const TextStyle(fontSize: 12, color: AppColors.body),
              ),
              const Divider(height: 24),
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Full name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _confirmSuspend(!suspended),
                icon: Icon(suspended ? Icons.lock_open : Icons.block),
                label: Text(
                  suspended ? 'Reactivate account' : 'Suspend account',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: suspended
                      ? AppColors.accent
                      : AppColors.danger,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save changes'),
        ),
      ],
    );
  }
}
