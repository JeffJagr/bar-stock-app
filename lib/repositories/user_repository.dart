import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/services.dart';

class UserRepository {
  UserRepository(this._firebaseService);

  final FirebaseService _firebaseService;

  FirebaseFirestore get _firestore => _firebaseService.firestore;

  Future<UserModel?> fetchUserProfile(String uid) async {
    final normalized = uid.trim();
    if (normalized.isEmpty) return null;
    final doc = await _firestore.collection('users').doc(normalized).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  Future<List<UserModel>> fetchUsersByNamesOrEmails(
    Iterable<String> rawValues,
  ) async {
    final values = rawValues
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();
    if (values.isEmpty) return const <UserModel>[];

    final names = values.where((value) => !value.contains('@')).toList();
    final emails = values.where((value) => value.contains('@')).toList();
    final users = <String, UserModel>{};

    for (final chunk in _chunk(values: names, size: 10)) {
      final snapshot = await _firestore
          .collection('users')
          .where('name', whereIn: chunk)
          .get();
      for (final doc in snapshot.docs) {
        users[doc.id] = UserModel.fromFirestore(doc);
      }
    }

    for (final chunk in _chunk(values: emails, size: 10)) {
      final snapshot = await _firestore
          .collection('users')
          .where('email', whereIn: chunk)
          .get();
      for (final doc in snapshot.docs) {
        users[doc.id] = UserModel.fromFirestore(doc);
      }
    }

    return users.values.toList();
  }

  Iterable<List<String>> _chunk({
    required List<String> values,
    required int size,
  }) sync* {
    for (var i = 0; i < values.length; i += size) {
      final end = i + size;
      yield values.sublist(i, end > values.length ? values.length : end);
    }
  }
}
