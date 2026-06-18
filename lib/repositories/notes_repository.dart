import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/models.dart';
import '../services/services.dart';

class NotesRepository {
  NotesRepository(this._firebaseService);

  final FirebaseService _firebaseService;
  static const int _notesStreamLimit = 300;

  FirebaseFirestore get _firestore => _firebaseService.firestore;

  CollectionReference<Map<String, dynamic>> _auditCollection(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('auditLogs');
  }

  Stream<List<NoteModel>> watchNotes(String companyId) {
    if (companyId.trim().isEmpty) {
      return Stream.value(const <NoteModel>[]);
    }
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('notes')
        .orderBy('createdAt', descending: true)
        .limit(_notesStreamLimit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => NoteModel.fromFirestore(doc, companyId: companyId))
              .toList();
        });
  }

  String _normalizeNoteType(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'note_bene':
      case 'important':
        return 'important';
      case 'to-do':
      case 'todo':
        return 'todo';
      case 'basic':
      default:
        return 'basic';
    }
  }

  String _normalizeAssigneeScope(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'everyone':
        return 'everyone';
      case 'specific':
        return 'specific';
      case 'none':
      default:
        return 'none';
    }
  }

  String _normalizeStatus(String raw) {
    return raw.trim().toLowerCase() == 'done' ? 'done' : 'open';
  }

  Future<String> saveNote({
    required String companyId,
    required NoteModel note,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final notesRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('notes');
    final doc = note.id.isEmpty ? notesRef.doc() : notesRef.doc(note.id);
    final isCreate = note.id.isEmpty;
    final normalizedType = _normalizeNoteType(note.noteType);
    final normalizedScope = _normalizeAssigneeScope(note.assigneeScope);
    final normalizedStatus = _normalizeStatus(note.status);
    final data = <String, dynamic>{
      ...note.toJson(),
      'noteType': normalizedType,
      'assigneeScope': normalizedScope,
      'status': normalizedStatus,
      'updatedAt': FieldValue.serverTimestamp(),
      if (isCreate) 'createdAt': FieldValue.serverTimestamp(),
    };
    await doc.set(data, SetOptions(merge: true));
    try {
      await _logAudit(
        companyId: companyId,
        action: isCreate ? 'note_created' : 'note_updated',
        targetId: doc.id,
        meta: {
          'title': note.title,
          'tagCount': note.tags.length,
          'noteType': normalizedType,
          'status': normalizedStatus,
          'assigneeScope': normalizedScope,
        },
      );
    } catch (_) {}
    return doc.id;
  }

  Future<void> deleteNote({
    required String companyId,
    required String noteId,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final noteRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('notes')
        .doc(noteId);
    final noteSnap = await noteRef.get();
    final title = (noteSnap.data()?['title'] as String?)?.trim();
    await noteRef.delete();
    try {
      await _logAudit(
        companyId: companyId,
        action: 'note_deleted',
        targetId: noteId,
        meta: {if (title != null && title.isNotEmpty) 'title': title},
      );
    } catch (_) {}
  }

  List<NoteModel> filterNotesByQuery(List<NoteModel> notes, String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return notes;
    return notes.where((note) {
      return note.title.toLowerCase().contains(normalized) ||
          note.body.toLowerCase().contains(normalized) ||
          note.tags.any((tag) => tag.toLowerCase().contains(normalized));
    }).toList();
  }

  List<String> normalizeTags(Iterable<String> tags) {
    return tags
        .map((tag) => tag.trim().toLowerCase())
        .where((tag) => tag.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<void> addTag({
    required String companyId,
    required String noteId,
    required String tag,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final normalizedTag = tag.trim().toLowerCase();
    if (normalizedTag.isEmpty) {
      throw StateError('Tag is required.');
    }
    await _firestore
        .collection('companies')
        .doc(companyId)
        .collection('notes')
        .doc(noteId)
        .update({
          'tags': FieldValue.arrayUnion([normalizedTag]),
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> removeTag({
    required String companyId,
    required String noteId,
    required String tag,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final normalizedTag = tag.trim().toLowerCase();
    if (normalizedTag.isEmpty) {
      throw StateError('Tag is required.');
    }
    await _firestore
        .collection('companies')
        .doc(companyId)
        .collection('notes')
        .doc(noteId)
        .update({
          'tags': FieldValue.arrayRemove([normalizedTag]),
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> _logAudit({
    required String companyId,
    required String action,
    required String targetId,
    Map<String, dynamic>? meta,
  }) {
    final user = FirebaseAuth.instance.currentUser;
    return _auditCollection(companyId).add({
      'companyId': companyId,
      'action': action,
      'targetType': 'note',
      'targetId': targetId,
      'actorId': user?.uid,
      'actorEmail': user?.email,
      'actorName': user?.displayName,
      'createdAt': FieldValue.serverTimestamp(),
      if (meta != null && meta.isNotEmpty) 'meta': meta,
    });
  }

  Future<void> logNoteAction({
    required String companyId,
    required String noteId,
    required String action,
    Map<String, dynamic>? meta,
  }) {
    return _logAudit(
      companyId: companyId,
      action: action,
      targetId: noteId,
      meta: meta,
    );
  }
}
