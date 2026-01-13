import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/services.dart';

class NotesRepository {
  NotesRepository(this._firebaseService);

  final FirebaseService _firebaseService;

  FirebaseFirestore get _firestore => _firebaseService.firestore;

  Stream<List<NoteModel>> watchNotes(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('notes')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map((doc) => NoteModel.fromFirestore(doc, companyId: companyId))
            .toList();
      },
    );
  }

  Future<void> saveNote({
    required String companyId,
    required NoteModel note,
  }) async {
    final notesRef =
        _firestore.collection('companies').doc(companyId).collection('notes');
    final doc = note.id.isEmpty ? notesRef.doc() : notesRef.doc(note.id);
    await doc.set(note.toJson(), SetOptions(merge: true));
  }

  Future<void> deleteNote({
    required String companyId,
    required String noteId,
  }) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('notes')
        .doc(noteId)
        .delete();
  }

  // TODO: Add tags and search helpers for note lists.
}
