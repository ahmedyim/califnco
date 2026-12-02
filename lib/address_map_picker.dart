import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart'; // ✅ Added Geolocator

class PickedAddress {
  const PickedAddress({
    required this.formattedAddress,
    required this.lat,
    required this.lng,
  });

  final String formattedAddress;
  final double lat;
  final double lng;

  Map<String, dynamic> toMap() => {
    'address': formattedAddress,
    'lat': lat,
    'lng': lng,
  };
}

class AddressMapPicker extends StatefulWidget {
  const AddressMapPicker({
    super.key,
    required this.geoapifyApiKey,
    this.initialCenter = const LatLng(28.6139, 77.2090),
    this.initialAddress = '',
  });

  final String geoapifyApiKey;
  final LatLng initialCenter;
  final String initialAddress;

  @override
  State<AddressMapPicker> createState() => _AddressMapPickerState();
}

class _AddressMapPickerState extends State<AddressMapPicker> {
  final MapController _mapController = MapController();
  late final TextEditingController _addressController;
  late LatLng _selectedPoint;

  List<_AddressSuggestion> _suggestions = [];
  bool _isSearching = false;
  bool _isLocating = false; // Tracks if we are currently fetching GPS

  @override
  void initState() {
    super.initState();
    _selectedPoint = widget.initialCenter;
    _addressController = TextEditingController(text: widget.initialAddress);

    // Automatically try to get current location when the screen opens
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  // ✅ NEW: Method to get the user's current GPS location
  Future<void> _getCurrentLocation() async {
    setState(() => _isLocating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied.');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied.');
      }

      // Get the position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final currentLatLng = LatLng(position.latitude, position.longitude);

      if (mounted) {
        setState(() {
          _selectedPoint = currentLatLng;
        });
        // Move map to current location
        _mapController.move(currentLatLng, 15);
        // Fetch the address name for this location
        await _reverseGeocode(currentLatLng);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
  }

  Future<void> _searchAddresses(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 3 || widget.geoapifyApiKey.isEmpty) {
      setState(() => _suggestions = []);
      return;
    }

    setState(() => _isSearching = true);
    try {
      final uri = Uri.https('api.geoapify.com', '/v1/geocode/autocomplete', {
        'text': trimmed,
        'limit': '5',
        'filter': 'countrycode:in',
        'bias': 'countrycode:in',
        'apiKey': widget.geoapifyApiKey,
      });
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final features = (body['features'] as List<dynamic>? ?? []);
        setState(() {
          _suggestions = features.map((item) {
            final props = item['properties'] as Map<String, dynamic>? ?? {};
            final lat =
                (props['lat'] as num?)?.toDouble() ?? _selectedPoint.latitude;
            final lon =
                (props['lon'] as num?)?.toDouble() ?? _selectedPoint.longitude;
            final label =
                (props['formatted'] as String?) ??
                (props['address_line1'] as String?) ??
                trimmed;
            return _AddressSuggestion(label: label, point: LatLng(lat, lon));
          }).toList();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _reverseGeocode(LatLng point) async {
    if (widget.geoapifyApiKey.isEmpty) return;
    final uri = Uri.https('api.geoapify.com', '/v1/geocode/reverse', {
      'lat': point.latitude.toString(),
      'lon': point.longitude.toString(),
      'apiKey': widget.geoapifyApiKey,
    });
    final res = await http.get(uri);
    if (res.statusCode == 200 && mounted) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final features = (body['features'] as List<dynamic>? ?? []);
      if (features.isNotEmpty) {
        final props =
            features.first['properties'] as Map<String, dynamic>? ?? {};
        final formatted = props['formatted'] as String?;
        if (formatted != null && formatted.isNotEmpty) {
          _addressController.text = formatted;
        }
      }
    }
  }

  void _selectSuggestion(_AddressSuggestion suggestion) {
    setState(() {
      _selectedPoint = suggestion.point;
      _addressController.text = suggestion.label;
      _suggestions = [];
    });
    _mapController.move(suggestion.point, 15);
  }

  void _confirmAddress() {
    final text = _addressController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter or pick a delivery address.'),
        ),
      );
      return;
    }
    // ✅ This pops the screen and sends the data back to the Profile Page or Dealer Home
    Navigator.of(context).pop(
      PickedAddress(
        formattedAddress: text,
        lat: _selectedPoint.latitude,
        lng: _selectedPoint.longitude,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Location'),
        actions: [
          TextButton(onPressed: _confirmAddress, child: const Text('Save')),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _addressController,
                  onChanged: _searchAddresses,
                  decoration: InputDecoration(
                    labelText: 'Delivery or service address',
                    hintText: 'Start typing street, locality, or city',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _isSearching
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : (_addressController.text.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _addressController.clear();
                                    setState(() => _suggestions = []);
                                  },
                                )),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              if (_suggestions.isNotEmpty)
                Container(
                  constraints: const BoxConstraints(maxHeight: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border.all(color: Colors.black12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _suggestions.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final s = _suggestions[i];
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.location_on_outlined),
                        title: Text(
                          s.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _selectSuggestion(s),
                      );
                    },
                  ),
                ),
              Expanded(
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _selectedPoint,
                    initialZoom: 13,
                    onTap: (_, point) async {
                      setState(() => _selectedPoint = point);
                      await _reverseGeocode(point);
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.califnco.water_app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _selectedPoint,
                          width: 48,
                          height: 48,
                          child: const Icon(
                            Icons.location_pin,
                            size: 44,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _confirmAddress,
                      icon: const Icon(Icons.check),
                      label: const Text('Confirm Location'),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // ✅ NEW: Floating action button to re-center to current location
          Positioned(
            bottom: 90,
            right: 16,
            child: FloatingActionButton(
              onPressed: _isLocating ? null : _getCurrentLocation,
              backgroundColor: Theme.of(context).colorScheme.surface,
              child: _isLocating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.my_location,
                      color: Theme.of(context).colorScheme.primary,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddressSuggestion {
  const _AddressSuggestion({required this.label, required this.point});

  final String label;
  final LatLng point;
}
