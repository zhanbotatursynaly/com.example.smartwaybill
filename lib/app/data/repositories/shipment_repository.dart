import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/offline_cache_service.dart';
import '../../models/shipment.dart';

class ShipmentRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final OfflineCacheService _cache;

  ShipmentRepository({FirebaseFirestore? firestore, FirebaseAuth? auth, OfflineCacheService? cache})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _cache = cache ?? OfflineCacheService();

  Future<List<Shipment>> fetchShipments({DateTime? from, DateTime? to}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const [];

    final baseQuery = _firestore
        .collection('users')
        .doc(uid)
        .collection('shipments')
        .orderBy('created_at', descending: true);

    try {
      Query<Map<String, dynamic>> query = baseQuery;
      if (from != null) {
        query = query.where('created_at', isGreaterThanOrEqualTo: Timestamp.fromDate(from));
      }
      if (to != null) {
        query = query.where('created_at', isLessThanOrEqualTo: Timestamp.fromDate(to));
      }

      final snapshot = await query.get();
      final rows = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return Shipment.fromJson(data);
      }).toList();
      await _writeCachedShipments(uid, rows);
      return rows;
    } catch (_) {
      final cached = await _readCachedShipments(uid);
      return cached.where((shipment) {
        final afterFrom = from == null || !shipment.createdAt.isBefore(from);
        final beforeTo = to == null || !shipment.createdAt.isAfter(to);
        return afterFrom && beforeTo;
      }).toList();
    }
  }

  Future<void> seedDemoDataIfEmpty() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final collection = _firestore.collection('users').doc(uid).collection('shipments');
    final existing = await collection.limit(1).get();
    if (existing.docs.isNotEmpty) return;

    final now = DateTime.now();
    final demoShipments = <Shipment>[
      Shipment(
        id: 'demo_ship_1',
        shipmentNumber: 'AB1234XY78',
        receiverName: 'Paul Cortez',
        receiverPhone: '09863162371',
        receiverAddress: 'Almaty, Kazakhstan',
        deliveryFee: 15000,
        status: ShipmentStatus.inTransit,
        createdAt: now.subtract(const Duration(hours: 2)),
        timeline: [
          ShipmentTimelineEntry(
            title: 'inTransit',
            details: 'Package is in-transit.',
            timestamp: now.subtract(const Duration(minutes: 35)),
            status: ShipmentStatus.inTransit,
          ),
          ShipmentTimelineEntry(
            title: 'pickedUp',
            details: 'Package is picked up.',
            timestamp: now.subtract(const Duration(hours: 2)),
            status: ShipmentStatus.pickedUp,
          ),
        ],
      ),
      Shipment(
        id: 'demo_ship_2',
        shipmentNumber: 'CDF357KSB8',
        receiverName: 'Maria Santos',
        receiverPhone: '09770001122',
        receiverAddress: 'Astana, Kazakhstan',
        deliveryFee: 23000,
        status: ShipmentStatus.pickedUp,
        createdAt: now.subtract(const Duration(hours: 6)),
        timeline: [
          ShipmentTimelineEntry(
            title: 'pickedUp',
            details: 'Shipment was collected from origin.',
            timestamp: now.subtract(const Duration(hours: 6)),
            status: ShipmentStatus.pickedUp,
          ),
        ],
      ),
      Shipment(
        id: 'demo_ship_3',
        shipmentNumber: 'JK9876LM34',
        receiverName: 'Lourdes Villa',
        receiverPhone: '09171112233',
        receiverAddress: 'Shymkent, Kazakhstan',
        deliveryFee: 18000,
        status: ShipmentStatus.delivered,
        createdAt: now.subtract(const Duration(days: 1)),
        timeline: [
          ShipmentTimelineEntry(
            title: 'delivered',
            details: 'Delivered to receiver.',
            timestamp: now.subtract(const Duration(days: 1, hours: 1)),
            status: ShipmentStatus.delivered,
          ),
          ShipmentTimelineEntry(
            title: 'inTransit',
            details: 'Package in-transit.',
            timestamp: now.subtract(const Duration(days: 1, hours: 3)),
            status: ShipmentStatus.inTransit,
          ),
        ],
      ),
    ];

    final batch = _firestore.batch();
    for (final shipment in demoShipments) {
      batch.set(collection.doc(shipment.id), shipment.toJson(), SetOptions(merge: true));
    }
    await batch.commit();
  }

  Future<void> createShipment(Shipment shipment) async {
    await saveShipment(shipment);
    await _pushNotification(
      title: 'New shipment created',
      body: '${shipment.shipmentNumber} for ${shipment.receiverName} is now in progress.',
    );
  }

  Future<void> saveShipment(Shipment shipment) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw FirebaseException(plugin: 'auth', code: 'user-not-found');

    await _firestore
        .collection('users')
        .doc(uid)
        .collection('shipments')
        .doc(shipment.id)
        .set(shipment.toJson(), SetOptions(merge: true));

    final cached = await _readCachedShipments(uid);
    final filtered = cached.where((row) => row.id != shipment.id).toList();
    filtered.add(shipment);
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _writeCachedShipments(uid, filtered);
  }

  Future<void> updateShipmentStatus({
    required Shipment shipment,
    required ShipmentStatus status,
    required String details,
  }) async {
    final updatedTimeline = [
      ShipmentTimelineEntry(
        title: status.name,
        details: details,
        timestamp: DateTime.now(),
        status: status,
      ),
      ...shipment.timeline,
    ];

    await saveShipment(
      shipment.copyWith(
        status: status,
        timeline: updatedTimeline,
      ),
    );

    await _pushNotification(
      title: 'Shipment ${shipment.shipmentNumber} updated',
      body: 'Current status: ${_statusLabel(status)}.',
    );
  }

  Future<void> deleteShipment(String shipmentId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw FirebaseException(plugin: 'auth', code: 'user-not-found');

    await _firestore
        .collection('users')
        .doc(uid)
        .collection('shipments')
        .doc(shipmentId)
        .delete();

    final cached = await _readCachedShipments(uid);
    final filtered = cached.where((row) => row.id != shipmentId).toList();
    await _writeCachedShipments(uid, filtered);

    await _pushNotification(
      title: 'Shipment deleted',
      body: 'Shipment $shipmentId was removed from your records.',
    );
  }

  Future<void> _pushNotification({required String title, required String body}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final now = DateTime.now();
    final id = 'notif_${now.millisecondsSinceEpoch}';
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .doc(id)
        .set({
      'id': id,
      'title': title,
      'body': body,
      'is_read': false,
      'created_at': Timestamp.fromDate(now),
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String _statusLabel(ShipmentStatus status) {
    switch (status) {
      case ShipmentStatus.delivered:
        return 'Delivered';
      case ShipmentStatus.unsuccessful:
        return 'Unsuccessful';
      case ShipmentStatus.cancelled:
        return 'Cancelled';
      case ShipmentStatus.inTransit:
        return 'In transit';
      case ShipmentStatus.pickedUp:
        return 'Picked up';
    }
  }

  Future<List<Shipment>> _readCachedShipments(String uid) async {
    final raw = await _cache.read(_shipmentsCacheKey(uid));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => Shipment.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeCachedShipments(String uid, List<Shipment> shipments) async {
    await _cache.write(_shipmentsCacheKey(uid), Shipment.encodeList(shipments));
  }

  String _shipmentsCacheKey(String uid) => 'cached_shipments_$uid';
}
