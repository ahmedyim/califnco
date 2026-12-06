import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'notifications_page.dart';
import '../../core/utils/app_badge.dart';
/// Header bell. Shows a red badge with the number of unread notifications.
/// The badge is hidden when everything is read.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final unreadStream = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .where('read', isEqualTo: false)
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: unreadStream,
      builder: (context, snap) {
        // If the query fails (for example a rule is missing), keep the bell
        // visible without a badge instead of breaking the header.
        final unread = snap.hasError ? 0 : (snap.data?.docs.length ?? 0);
        final hasUnread = unread > 0;

        return IconButton(
          tooltip: hasUnread ? '$unread unread notifications' : 'Notifications',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => NotificationsPage(uid: uid)),
          ),
          icon: Badge(
            isLabelVisible: hasUnread,
            label: Text(unread > 9 ? '9+' : '$unread'),
            backgroundColor: AppColors.danger,
            textColor: Colors.white,
            child: Icon(
              hasUnread ? Icons.notifications : Icons.notifications_none,
              color: scheme.onSurface,
            ),
          ),
        );
      },
    );
  }
}
