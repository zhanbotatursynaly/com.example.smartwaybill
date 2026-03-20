import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/offline_cache_service.dart';
import '../../models/app_notification.dart';

class NotificationRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final OfflineCacheService _cache;

  NotificationRepository({FirebaseFirestore? firestore, FirebaseAuth? auth, OfflineCacheService? cache})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _cache = cache ?? OfflineCacheService();

  Future<List<AppNotification>> fetchNotifications() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const [];

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .orderBy('created_at', descending: true)
          .get();

      final rows = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return AppNotification.fromJson(data);
      }).toList();
      await _cache.write(_cacheKey(uid), AppNotification.encodeList(rows));
      return rows;
    } catch (_) {
      final cached = await _cache.read(_cacheKey(uid));
      if (cached != null) {
        try {
          return AppNotification.decodeList(cached);
        } catch (_) {}
      }
      return const [];
    }
  }

  Future<void> seedDemoDataIfEmpty() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final collection = _firestore.collection('users').doc(uid).collection('notifications');
    final existing = await collection.limit(1).get();
    if (existing.docs.isNotEmpty) return;

    final now = DateTime.now();
    final demoNotifications = <AppNotification>[
      AppNotification(
        id: 'notif_1',
        title: 'Shipment AB1234XY78 updated',
        body: 'Status changed to in-transit on Almaty route.',
        isRead: false,
        createdAt: now.subtract(const Duration(minutes: 45)),
      ),
      AppNotification(
        id: 'notif_2',
        title: 'Delivery completed',
        body: 'Shipment JK9876LM34 has been delivered in Astana.',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
    ];

    final batch = _firestore.batch();
    for (final notification in demoNotifications) {
      batch.set(collection.doc(notification.id), notification.toJson(), SetOptions(merge: true));
    }
    await batch.commit();
  }

  Future<void> markAsRead(String id) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    await _firestore
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .doc(id)
        .set({'is_read': true, 'updated_at': FieldValue.serverTimestamp()}, SetOptions(merge: true));

    final cached = await _cache.read(_cacheKey(uid));
    if (cached == null) return;
    try {
      final list = AppNotification.decodeList(cached);
      final updated = list.map((e) => e.id == id ? e.copyWith(isRead: true) : e).toList();
      await _cache.write(_cacheKey(uid), AppNotification.encodeList(updated));
    } catch (_) {}
  }

  String _cacheKey(String uid) => 'cached_notifications_$uid';
}
