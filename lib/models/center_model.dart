import 'package:cloud_firestore/cloud_firestore.dart';

class WasteCenter {
  final String id;
  final String name;
  final String address;
  final double lat;
  final double lng;
  final String phone;
  final String hours;
  double? distance; // We will calculate this locally

  WasteCenter({
    required this.id,
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
    required this.phone,
    required this.hours,
    this.distance,
  });

  factory WasteCenter.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return WasteCenter(
      id: doc.id,
      name: data['name'] ?? '',
      address: data['address'] ?? '',
      lat: (data['lat'] ?? 0.0).toDouble(),
      lng: (data['lng'] ?? 0.0).toDouble(),
      phone: data['phone'] ?? '',
      hours: data['hours'] ?? '',
    );
  }
}