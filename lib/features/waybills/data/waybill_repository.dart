import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_constants.dart';
import '../domain/waybill_models.dart';

class WaybillRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userWaybills(String userId) =>
      _firestore.collection('users').doc(userId).collection('waybills');

  Future<List<WaybillModel>> getWaybills({String? userId, int page = 1, int limit = 20}) async {
    final uid = userId ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('User not authenticated');

    final snapshot = await _userWaybills(uid)
        .orderBy('created_at', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map((doc) {
      final map = doc.data();
      map['id'] = doc.id;
      return WaybillModel.fromJson(map);
    }).toList();
  }

  Future<WaybillModel> getWaybill(String id, {String? userId}) async {
    final uid = userId ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('User not authenticated');

    final doc = await _userWaybills(uid).doc(id).get();
    if (!doc.exists) throw Exception('Waybill not found');

    final map = doc.data()!;
    map['id'] = doc.id;
    return WaybillModel.fromJson(map);
  }

  Future<WaybillModel> createWaybill(WaybillModel waybill) async {
    final docRef = _userWaybills(waybill.userId).doc(waybill.id);
    final payload = waybill.toJson();
    payload['created_at'] = waybill.createdAt.toIso8601String();
    payload['updated_at'] = waybill.updatedAt.toIso8601String();
    await docRef.set(payload);
    return waybill;
  }

  Future<WaybillModel> updateWaybill(WaybillModel waybill) async {
    final docRef = _userWaybills(waybill.userId).doc(waybill.id);
    final payload = waybill.toJson();
    payload['updated_at'] = waybill.updatedAt.toIso8601String();
    await docRef.set(payload, SetOptions(merge: true));
    return waybill;
  }

  Future<void> deleteWaybill(String id, {String? userId}) async {
    final uid = userId ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('User not authenticated');
    await _userWaybills(uid).doc(id).delete();
  }

  Future<WaybillModel> fixMismatch(WaybillModel waybill, MismatchItem mismatch, String correctedValue) async {
    final updatedMismatches = waybill.mismatches.map((m) {
      if (m.field == mismatch.field && m.paperValue == mismatch.paperValue && m.electronicValue == mismatch.electronicValue) {
        return MismatchItem(
          field: m.field,
          paperValue: m.paperValue,
          electronicValue: correctedValue,
          severity: m.severity,
          description: m.description,
        );
      }
      return m;
    }).toList();

    final updated = waybill.copyWith(electronicData: waybill.electronicData?.copyWith(cargoName: waybill.electronicData?.cargoName ?? ''), mismatches: updatedMismatches);
    await updateWaybill(updated);
    return updated;
  }

  Future<void> markAsReady(String id, {String? userId}) async {
    final uid = userId ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('User not authenticated');

    final doc = await _userWaybills(uid).doc(id).get();
    if (!doc.exists) throw Exception('Waybill not found');

    final data = doc.data()!;
    data['status'] = WaybillStatus.ready;
    data['updated_at'] = DateTime.now().toIso8601String();
    await _userWaybills(uid).doc(id).set(data, SetOptions(merge: true));
  }

  Future<CargoData> extractFromImage(_) async {
    // Local placeholder: OCR not yet supported in offline mode.
    return const CargoData(cargoName: '', weight: 0, quantity: 0);
  }

  Future<List<MismatchItem>> compareDocuments(CargoData paper, CargoData electronic) async {
    return WaybillComparer.compare(paper, electronic);
  }
}
