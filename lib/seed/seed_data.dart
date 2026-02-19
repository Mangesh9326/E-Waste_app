import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> seedCenters(BuildContext context) async {
  // Collection Reference
  CollectionReference collection = FirebaseFirestore.instance.collection('centers');

  // Master List of 21 Centers (Mumbai & Navi Mumbai)
  final List<Map<String, dynamic>> centers = [
    // --- SOUTH MUMBAI ---
    {
      "name": "Colaba Green Zone",
      "address": "SBS Road, Near Colaba Causeway, Mumbai",
      "hours": "10:00 AM - 06:00 PM",
      "phone": "+91 22 2281 1234",
      "lat": 18.9067,
      "lng": 72.8147,
    },
    {
      "name": "Worli E-Waste Collection",
      "address": "Dr. Annie Besant Road, Worli Naka",
      "hours": "09:00 AM - 05:00 PM",
      "phone": "+91 22 2430 5678",
      "lat": 19.0176,
      "lng": 72.8173,
    },

    // --- CENTRAL MUMBAI ---
    {
      "name": "Dadar E-Waste Hub",
      "address": "Gokhale Road, Near Dadar Station (W)",
      "hours": "09:00 AM - 08:00 PM",
      "phone": "+91 98200 12345",
      "lat": 19.0178,
      "lng": 72.8478,
    },
    {
      "name": "Kurla Recycle Depot",
      "address": "LBS Marg, Near Phoenix Market City, Kurla (W)",
      "hours": "10:00 AM - 07:00 PM",
      "phone": "+91 99670 99887",
      "lat": 19.0860,
      "lng": 72.8880,
    },

    // --- WESTERN SUBURBS ---
    {
      "name": "Bandra Eco Link",
      "address": "Hill Road, Bandra West, Mumbai",
      "hours": "11:00 AM - 08:00 PM",
      "phone": "+91 22 2642 1122",
      "lat": 19.0596,
      "lng": 72.8295,
    },
    {
      "name": "Santacruz West Center",
      "address": "S.V. Road, Near Milan Subway",
      "hours": "09:00 AM - 06:00 PM",
      "phone": "+91 98190 33445",
      "lat": 19.0843,
      "lng": 72.8360,
    },
    {
      "name": "Andheri Green Cycle",
      "address": "Laxmi Industrial Estate, Link Road, Andheri (W)",
      "hours": "10:00 AM - 07:00 PM",
      "phone": "+91 99876 54321",
      "lat": 19.1136,
      "lng": 72.8697,
    },
    {
      "name": "Malad Mindspace Drop-off",
      "address": "Mindspace, Link Road, Malad West",
      "hours": "24 Hours Drop-off",
      "phone": "+91 22 4000 5000",
      "lat": 19.1874,
      "lng": 72.8320,
    },
    {
      "name": "Borivali Eco Park",
      "address": "IC Colony, Borivali West",
      "hours": "08:00 AM - 04:00 PM",
      "phone": "+91 98201 66778",
      "lat": 19.2462,
      "lng": 72.8525,
    },

    // --- EASTERN SUBURBS ---
    {
      "name": "Ghatkopar E-Bin",
      "address": "MG Road, Ghatkopar East",
      "hours": "09:00 AM - 09:00 PM",
      "phone": "+91 98920 11223",
      "lat": 19.0865,
      "lng": 72.9090,
    },
    {
      "name": "Powai Eco-Collection",
      "address": "Hiranandani Gardens, Central Avenue, Powai",
      "hours": "08:00 AM - 05:00 PM",
      "phone": "+91 77100 99887",
      "lat": 19.1187,
      "lng": 72.9073,
    },
    {
      "name": "Mulund Green Spot",
      "address": "LBS Marg, Mulund West",
      "hours": "10:00 AM - 06:00 PM",
      "phone": "+91 98690 44556",
      "lat": 19.1726,
      "lng": 72.9425,
    },

    // --- NAVI MUMBAI ---
    {
      "name": "Vashi Recycling Point",
      "address": "Sector 17, Near Vashi Plaza, Navi Mumbai",
      "hours": "09:30 AM - 06:30 PM",
      "phone": "+91 88220 55664",
      "lat": 19.0745,
      "lng": 73.0024,
    },
    {
      "name": "Sanpada E-Waste",
      "address": "Palm Beach Road, Sector 14, Sanpada",
      "hours": "10:00 AM - 06:00 PM",
      "phone": "+91 99300 22334",
      "lat": 19.0650,
      "lng": 73.0118,
    },
    {
      "name": "Nerul Nature Care",
      "address": "Sector 21, Nerul East, Navi Mumbai",
      "hours": "08:00 AM - 02:00 PM",
      "phone": "+91 88790 66554",
      "lat": 19.0330,
      "lng": 73.0180,
    },
    {
      "name": "Seawoods Grand Central",
      "address": "Seawoods Station Complex, Navi Mumbai",
      "hours": "11:00 AM - 09:00 PM",
      "phone": "+91 22 2771 8899",
      "lat": 19.0200,
      "lng": 73.0160,
    },
    {
      "name": "Belapur Green Zone",
      "address": "Sector 11, CBD Belapur",
      "hours": "10:00 AM - 06:00 PM",
      "phone": "+91 70450 11223",
      "lat": 19.0237,
      "lng": 73.0409,
    },
    {
      "name": "Kharghar Eco Valley",
      "address": "Sector 12, Kharghar, Near Shilp Chowk",
      "hours": "09:00 AM - 07:00 PM",
      "phone": "+91 98330 77665",
      "lat": 19.0473,
      "lng": 73.0699,
    },
    {
      "name": "Panvel City Center",
      "address": "Old Panvel, Near Bus Depot",
      "hours": "10:00 AM - 05:00 PM",
      "phone": "+91 99200 44112",
      "lat": 18.9894,
      "lng": 73.1175,
    },
    {
      "name": "Airoli Tech Waste",
      "address": "Mindspace SEZ, Thane-Belapur Road",
      "hours": "24 Hours",
      "phone": "+91 91670 44332",
      "lat": 19.1590,
      "lng": 72.9986,
    },
    {
      "name": "Ghansoli Drop Point",
      "address": "Sector 4, Ghansoli, Navi Mumbai",
      "hours": "09:00 AM - 01:00 PM",
      "phone": "+91 98900 33221",
      "lat": 19.1254,
      "lng": 73.0040,
    },
  ];

  // Show Loading
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (c) => const Center(child: CircularProgressIndicator()),
  );

  try {
    // Optional: Delete existing documents first to avoid duplicates
    // (Only uncomment if you want to wipe the collection clean first)
    // var snapshots = await collection.get();
    // for (var doc in snapshots.docs) {
    //   await doc.reference.delete();
    // }

    // Add new docs
    for (var center in centers) {
      await collection.add(center);
    }

    Navigator.pop(context); // Close Loader
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("✅ 21 Centers Added Successfully!")),
    );
  } catch (e) {
    Navigator.pop(context); // Close Loader
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Error: $e")),
    );
  }
}