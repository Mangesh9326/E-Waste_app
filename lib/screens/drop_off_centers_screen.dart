import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http; // For Route API
import '../theme/app_theme.dart';

class DropOffCentersScreen extends StatefulWidget {
  const DropOffCentersScreen({super.key});

  @override
  State<DropOffCentersScreen> createState() => _DropOffCentersScreenState();
}

class _DropOffCentersScreenState extends State<DropOffCentersScreen> {
  final MapController _mapController = MapController();

  // State Variables
  LatLng _userLocation = const LatLng(19.0760, 72.8777);
  List<WasteCenter> _centers = [];
  List<LatLng> _routePoints = []; // Stores the path coordinates
  bool _isLoading = true;
  bool _isRouteActive = false; // Is a route currently drawn?
  WasteCenter? _selectedCenter; // Which center is selected?

  @override
  void initState() {
    super.initState();
    _initData();
  }

  // --- 🚀 INITIALIZATION ---
  Future<void> _initData() async {
    try {
      Position pos = await _determinePosition();
      setState(() {
        _userLocation = LatLng(pos.latitude, pos.longitude);
      });
      _mapController.move(_userLocation, 14.0);
    } catch (e) {
      debugPrint("Location Error: $e");
    }

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance.collection('centers').get();
      List<WasteCenter> fetchedCenters = snapshot.docs.map((doc) => WasteCenter.fromFirestore(doc)).toList();

      for (var center in fetchedCenters) {
        double distInMeters = Geolocator.distanceBetween(
          _userLocation.latitude, _userLocation.longitude,
          center.lat, center.lng,
        );
        center.distance = distInMeters / 1000;
      }

      fetchedCenters.sort((a, b) => a.distance!.compareTo(b.distance!));

      setState(() {
        _centers = fetchedCenters;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // --- 📍 GET PERMISSION ---
  Future<Position> _determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return Future.error('Location services disabled');

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return Future.error('Permission denied');
    }
    return await Geolocator.getCurrentPosition();
  }

  // --- 🛣️ FETCH ROUTE (OSRM API) ---
  Future<void> _getRoute(LatLng destination) async {
    final start = _userLocation;
    // OSRM Public API URL (Free)
    final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${destination.longitude},${destination.latitude}?overview=full&geometries=geojson'
    );

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final geometry = data['routes'][0]['geometry']['coordinates'] as List;

        // Convert GeoJSON to LatLng List
        List<LatLng> points = geometry.map((e) => LatLng(e[1], e[0])).toList();

        setState(() {
          _routePoints = points;
          _isRouteActive = true;
        });

        // Fit map bounds to show full route
        _fitBounds(start, destination);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Could not fetch route path")));
    }
  }

  void _fitBounds(LatLng p1, LatLng p2) {
    double minLat = p1.latitude < p2.latitude ? p1.latitude : p2.latitude;
    double maxLat = p1.latitude > p2.latitude ? p1.latitude : p2.latitude;
    double minLng = p1.longitude < p2.longitude ? p1.longitude : p2.longitude;
    double maxLng = p1.longitude > p2.longitude ? p1.longitude : p2.longitude;

    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds(LatLng(minLat, minLng), LatLng(maxLat, maxLng)),
        padding: const EdgeInsets.all(50),
      ),
    );
  }

  // --- 🗺️ OPEN EXTERNAL MAPS ---
  Future<void> _launchMaps(double lat, double lng) async {
    final Uri googleMapsUrl = Uri.parse("google.navigation:q=$lat,$lng&mode=d");
    if (await canLaunchUrl(googleMapsUrl)) {
      await launchUrl(googleMapsUrl);
    } else {
      // Fallback for iOS or if app missing
      final Uri browserUrl = Uri.parse("https://www.google.com/maps/dir/?api=1&destination=$lat,$lng");
      await launchUrl(browserUrl, mode: LaunchMode.externalApplication);
    }
  }

  void _resetMap() {
    setState(() {
      _isRouteActive = false;
      _routePoints = [];
      _selectedCenter = null;
    });
    _mapController.move(_userLocation, 14.0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
        children: [
          // --- MAP LAYER ---
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _userLocation,
              initialZoom: 13.0,
              onTap: (_, __) {
                if (_isRouteActive) _resetMap(); // Tap empty space to clear route
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.ewaste_app',
              ),
              // 🛣️ ROUTE LINE (Blue)
              if (_isRouteActive)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 5.0,
                      color: Colors.blueAccent,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // User Location
                  Marker(
                    point: _userLocation,
                    width: 60, height: 60,
                    child: const Icon(Icons.my_location, color: Colors.blue, size: 30),
                  ),
                  // Center Markers
                  ..._centers.map((center) => Marker(
                    point: LatLng(center.lat, center.lng),
                    width: 50, height: 50,
                    child: GestureDetector(
                      onTap: () => _showCenterDetails(context, center),
                      child: Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 45
                      ),
                    ),
                  )),
                ],
              ),
            ],
          ),

          // --- TOP BAR (Back Button) ---
          Positioned(
            top: 50, left: 20,
            child: CircleAvatar(
              backgroundColor: Colors.white,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),

          // --- BOTTOM FLOATING CARD (When Route is Active) ---
          if (_isRouteActive && _selectedCenter != null)
            Positioned(
              bottom: 30, left: 20, right: 20,
              child: Card(
                elevation: 10,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Navigating to:", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                                Text(_selectedCenter!.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                Text("${_selectedCenter!.distance?.toStringAsFixed(1)} km away", style: const TextStyle(color: AppTheme.primaryBlue, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: _resetMap,
                          )
                        ],
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.navigation),
                          label: const Text("Start Google Maps"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => _launchMaps(_selectedCenter!.lat, _selectedCenter!.lng),
                        ),
                      )
                    ],
                  ),
                ),
              ),
            )

          // --- DEFAULT BOTTOM SHEET (List of Centers) ---
          else
            DraggableScrollableSheet(
              initialChildSize: 0.4,
              minChildSize: 0.15,
              maxChildSize: 0.85,
              builder: (context, scrollController) {
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text("Nearby Centers (${_centers.length})", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: _centers.length,
                          separatorBuilder: (c, i) => const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final center = _centers[index];
                            return CenterListCard(
                              center: center,
                              onTap: () {
                                _mapController.move(LatLng(center.lat, center.lng), 15.0);
                                _showCenterDetails(context, center);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // --- 📄 DETAILS MODAL ---
  void _showCenterDetails(BuildContext context, WasteCenter center) {
    setState(() => _selectedCenter = center); // Highlight marker

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.4,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)))),
            const SizedBox(height: 20),
            Text(center.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Text(center.address, style: const TextStyle(color: Colors.grey)),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context); // Close sheet
                      _getRoute(LatLng(center.lat, center.lng)); // Draw Path
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: AppTheme.primaryBlue),
                    ),
                    child: const Text("Show Route on Map", style: TextStyle(color: AppTheme.primaryBlue)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _launchMaps(center.lat, center.lng), // Google Maps
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text("Start Navigation"),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}

// --- 🧩 REUSABLE CARD WIDGET ---
class CenterListCard extends StatelessWidget {
  final WasteCenter center;
  final VoidCallback onTap;
  const CenterListCard({super.key, required this.center, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 5, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppTheme.secondaryGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.recycling, color: AppTheme.secondaryGreen),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(center.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text("${center.distance?.toStringAsFixed(1)} km away", style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

// --- DATA MODEL ---
class WasteCenter {
  final String id;
  final String name;
  final String address;
  final double lat;
  final double lng;
  double? distance;

  WasteCenter({required this.id, required this.name, required this.address, required this.lat, required this.lng, this.distance});

  factory WasteCenter.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return WasteCenter(
      id: doc.id,
      name: data['name'] ?? '',
      address: data['address'] ?? '',
      lat: (data['lat'] ?? 0.0).toDouble(),
      lng: (data['lng'] ?? 0.0).toDouble(),
    );
  }
}