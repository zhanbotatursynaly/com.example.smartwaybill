import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

class DocumentStorageService {
  final FirebaseStorage _storage;

  DocumentStorageService({FirebaseStorage? storage}) : _storage = storage ?? FirebaseStorage.instance;

  Future<String> uploadDocument({required String userId, required File file, required String fileName}) async {
    final ref = _storage.ref().child('users/$userId/documents/$fileName');
    final task = await ref.putFile(file);
    return task.ref.getDownloadURL();
  }
}
