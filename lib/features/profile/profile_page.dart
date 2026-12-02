import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/theme_controller.dart';
import '../../services/auth_service.dart';
import '../../services/cart_service.dart';
import '../../address_map_picker.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.uid, this.geoapifyApiKey = ''});

  final String uid;
  final String geoapifyApiKey;

  Future<void> _pickAndSaveLocation(
    BuildContext context, {
    required LatLng initialCenter,
    required String initialAddress,
  }) async {
    final picked = await Navigator.of(context).push<PickedAddress>(
      MaterialPageRoute(
        builder: (_) => AddressMapPicker(
          geoapifyApiKey: geoapifyApiKey,
          initialCenter: initialCenter,
          initialAddress: initialAddress,
        ),
      ),
    );

    if (picked == null) return;

    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'address': picked.formattedAddress,
      'lat': picked.lat,
      'lng': picked.lng,
    }, SetOptions(merge: true));

    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Saved location updated')));
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Your cart will be cleared on this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    CartService.instance.clear();
    await AuthService().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? {};
          final name = data['name'] as String? ?? '-';
          final email = data['email'] as String? ?? '-';
          final role = data['role'] as String? ?? '-';
          final status = data['status'] as String? ?? '-';
          final address = data['address'] as String? ?? '';
          final lat = (data['lat'] as num?)?.toDouble();
          final lng = (data['lng'] as num?)?.toDouble();
          final hasCoords = lat != null && lng != null;
          final mapCenter = hasCoords
              ? LatLng(lat, lng)
              : const LatLng(28.6139, 77.2090);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Profile',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: snapshot.connectionState == ConnectionState.waiting
                    ? const Center(child: CircularProgressIndicator())
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoRow(label: 'Name', value: name),
                          _InfoRow(label: 'Email', value: email),
                          _InfoRow(label: 'Account', value: role),
                          _InfoRow(label: 'Status', value: status),
                        ],
                      ),
              ),
              const SizedBox(height: 16),
              _SavedLocationCard(
                address: address,
                point: mapCenter,
                hasCoords: hasCoords,
                onSaveLocation: () => _pickAndSaveLocation(
                  context,
                  initialCenter: mapCenter,
                  initialAddress: address,
                ),
              ),
              const SizedBox(height: 16),
              ListenableBuilder(
                listenable: ThemeController.instance,
                builder: (context, _) => Material(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                    title: Text(
                      'Dark mode',
                      style: TextStyle(color: scheme.onSurface),
                    ),
                    secondary: Icon(
                      Icons.dark_mode_outlined,
                      color: scheme.onSurface,
                    ),
                    value: ThemeController.instance.isDark,
                    onChanged: (v) => ThemeController.instance.toggle(v),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () {},
                icon: Icon(Icons.refresh, color: scheme.onSurface),
                label: Text(
                  'Auto-updating',
                  style: TextStyle(color: scheme.onSurface),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: scheme.outlineVariant),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => _signOut(context),
                icon: const Icon(Icons.logout),
                label: const Text('Sign out'),
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error, // ✅ Uses dynamic error color
                  foregroundColor: scheme.onError,
                ),
              ),
              if (snapshot.hasError) ...[
                const SizedBox(height: 12),
                Text(
                  'Could not refresh: ${snapshot.error}',
                  style: TextStyle(color: scheme.error),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SavedLocationCard extends StatelessWidget {
  const _SavedLocationCard({
    required this.address,
    required this.point,
    required this.hasCoords,
    required this.onSaveLocation,
  });

  final String address;
  final LatLng point;
  final bool hasCoords;
  final VoidCallback onSaveLocation;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on_outlined, color: scheme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Saved location',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onSaveLocation,
                icon: const Icon(Icons.edit_location_alt_outlined, size: 16),
                label: Text(hasCoords ? 'Update' : 'Choose on map'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 155,
              width: double.infinity,
              child: IgnorePointer(
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: point,
                    initialZoom: hasCoords ? 14 : 11,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.califnco.water_app',
                    ),
                    if (hasCoords)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: point,
                            width: 44,
                            height: 44,
                            child: const Icon(
                              Icons.location_pin,
                              size: 40,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            address.isNotEmpty ? address : 'No location saved yet. Tap "Choose on map" to set your address.',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
