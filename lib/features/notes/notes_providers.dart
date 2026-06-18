part of '../../app.dart';

final notesStreamProvider = StreamProvider.autoDispose
    .family<List<NoteModel>, String>((ref, companyId) {
      return ref.read(notesRepositoryProvider).watchNotes(companyId);
    });

final showDoneNotesProvider = StateProvider<bool>((ref) => false);
final notesSearchQueryProvider = StateProvider<String>((ref) => '');
final notesSelectedTagProvider = StateProvider<String?>((ref) => null);

final filteredNotesProvider = Provider.autoDispose
    .family<AsyncValue<List<NoteModel>>, String>((ref, companyId) {
      final notesAsync = ref.watch(notesStreamProvider(companyId));
      final showDone = ref.watch(showDoneNotesProvider);
      final query = ref.watch(notesSearchQueryProvider).trim();
      final selectedTag = ref.watch(notesSelectedTagProvider)?.trim();

      if (notesAsync.isLoading) {
        return const AsyncLoading();
      }
      if (notesAsync.hasError) {
        return AsyncError(
          notesAsync.error!,
          notesAsync.stackTrace ?? StackTrace.current,
        );
      }

      final notes = notesAsync.value ?? const <NoteModel>[];
      final q = query.toLowerCase();
      final tagFilter = selectedTag == null || selectedTag.isEmpty
          ? null
          : selectedTag.toLowerCase();

      final filtered = notes.where((note) {
        final isDone =
            note.status.toLowerCase() == 'done' ||
            note.tags.any((tag) => tag.toLowerCase() == 'done');
        if (!showDone && isDone) return false;
        if (tagFilter != null &&
            !note.tags.any((tag) => tag.toLowerCase() == tagFilter)) {
          return false;
        }
        if (q.isEmpty) return true;
        return note.title.toLowerCase().contains(q) ||
            note.body.toLowerCase().contains(q) ||
            note.tags.any((tag) => tag.toLowerCase().contains(q));
      }).toList();

      return AsyncData(filtered);
    });

final availableNoteTagsProvider = Provider.autoDispose
    .family<AsyncValue<List<String>>, String>((ref, companyId) {
      final notesAsync = ref.watch(notesStreamProvider(companyId));

      if (notesAsync.isLoading) {
        return const AsyncLoading();
      }
      if (notesAsync.hasError) {
        return AsyncError(
          notesAsync.error!,
          notesAsync.stackTrace ?? StackTrace.current,
        );
      }

      final notes = notesAsync.value ?? const <NoteModel>[];
      final tags = <String>{};
      for (final note in notes) {
        for (final tag in note.tags) {
          final trimmed = tag.trim();
          if (trimmed.isEmpty) continue;
          if (trimmed.toLowerCase() == 'done') continue;
          tags.add(trimmed);
        }
      }
      final sorted = tags.toList()..sort();
      return AsyncData(sorted);
    });

class NoteActionState {
  const NoteActionState({this.isLoading = false, this.errorMessage});

  final bool isLoading;
  final String? errorMessage;

  NoteActionState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NoteActionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final noteActionControllerProvider =
    StateNotifierProvider.autoDispose<NoteActionController, NoteActionState>(
      (ref) => NoteActionController(ref),
    );

class NoteActionController extends StateNotifier<NoteActionState> {
  NoteActionController(this.ref) : super(const NoteActionState());

  final Ref ref;
  static final RegExp _mentionPattern = RegExp(r'@<<([^>]+)>>');
  static final RegExp _simpleMentionPattern = RegExp(r'@([A-Za-z0-9._-]+)');

  String _normalizeNoteType(String noteType) {
    switch (noteType.trim().toLowerCase()) {
      case 'important':
      case 'note_bene':
        return 'important';
      case 'todo':
      case 'to-do':
        return 'todo';
      case 'basic':
      default:
        return 'basic';
    }
  }

  String _normalizeAssigneeScope(String assigneeScope) {
    switch (assigneeScope.trim().toLowerCase()) {
      case 'specific':
        return 'specific';
      case 'everyone':
        return 'everyone';
      case 'none':
      default:
        return 'none';
    }
  }

  Future<bool> upsertNote({
    required String companyId,
    NoteModel? existing,
    required String title,
    required String body,
    required String noteType,
    required String assigneeScope,
    String? assigneeUserId,
    String? assigneeName,
    required bool isDone,
    required List<String> tags,
  }) async {
    final normalizedCompanyId = companyId.trim();
    if (normalizedCompanyId.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Select a company first.',
      );
      return false;
    }

    final mentionIds = await _resolveMentions(
      normalizedCompanyId,
      '$title $body',
    );
    final normalizedNoteType = _normalizeNoteType(noteType);
    final normalizedAssigneeScope = _normalizeAssigneeScope(assigneeScope);
    final normalizedAssigneeUserId =
        assigneeUserId == null || assigneeUserId.trim().isEmpty
        ? null
        : assigneeUserId.trim();
    final normalizedAssigneeName =
        assigneeName == null || assigneeName.trim().isEmpty
        ? null
        : assigneeName.trim();
    final normalizedStatus = isDone ? 'done' : 'open';
    final normalizedTags = tags
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toSet()
        .toList();
    if (isDone && !normalizedTags.any((tag) => tag.toLowerCase() == 'done')) {
      normalizedTags.add('done');
    }
    if (!isDone) {
      normalizedTags.removeWhere((tag) => tag.toLowerCase() == 'done');
    }
    final wasDone =
        existing?.status.toLowerCase() == 'done' ||
        (existing?.tags.any((tag) => tag.toLowerCase() == 'done') ?? false);
    final now = DateTime.now();
    final actor = FirebaseAuth.instance.currentUser;
    final actorName = (actor?.displayName ?? actor?.email ?? '').trim();
    final actorLabel = actorName.isEmpty ? null : actorName;
    final note = NoteModel(
      id: existing?.id ?? '',
      companyId: normalizedCompanyId,
      title: title.trim(),
      body: body.trim(),
      noteType: normalizedNoteType,
      assigneeScope: normalizedAssigneeScope,
      assigneeUserId: normalizedAssigneeScope == 'specific'
          ? normalizedAssigneeUserId
          : null,
      assigneeName: normalizedAssigneeScope == 'specific'
          ? normalizedAssigneeName
          : null,
      status: normalizedStatus,
      tags: normalizedTags,
      mentionUserIds: mentionIds,
      completedAt: isDone ? (existing?.completedAt ?? now) : null,
      completedBy: isDone
          ? (existing?.completedBy ?? FirebaseAuth.instance.currentUser?.uid)
          : null,
      completedByName: isDone ? (existing?.completedByName ?? actorLabel) : null,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      createdBy: existing?.createdBy ?? FirebaseAuth.instance.currentUser?.uid,
      createdByName: existing?.createdByName ?? actorLabel,
    );
    final noteId = await saveNote(companyId: normalizedCompanyId, note: note);
    if (noteId == null) return false;

    final savedNote = note.copyWith(id: noteId);
    final existingMentions = existing?.mentionUserIds ?? const <String>[];
    final newMentions = mentionIds.toSet()
      ..removeWhere((id) => existingMentions.contains(id));

    await _writeNotifications(
      companyId: normalizedCompanyId,
      note: savedNote,
      newMentionIds: newMentions,
      wasDone: wasDone,
      isDone: normalizedStatus == 'done',
    );
    return true;
  }

  Future<bool> markTodoDone({
    required String companyId,
    required NoteModel note,
  }) async {
    final normalizedCompanyId = companyId.trim();
    if (normalizedCompanyId.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Select a company first.',
      );
      return false;
    }
    final type = note.noteType.trim().toLowerCase();
    if (type != 'todo') {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Only To-Do notes can be marked done.',
      );
      return false;
    }
    final alreadyDone =
        note.status.toLowerCase() == 'done' ||
        note.tags.any((tag) => tag.toLowerCase() == 'done');
    if (alreadyDone) {
      return true;
    }
    final now = DateTime.now();
    final actor = FirebaseAuth.instance.currentUser;
    final actorName = (actor?.displayName ?? actor?.email ?? '').trim();
    final actorLabel = actorName.isEmpty ? null : actorName;
    final updatedTags = <String>{
      ...note.tags.where((tag) => tag.trim().isNotEmpty).map((tag) => tag.trim()),
      'done',
    }.toList();
    final updatedNote = note.copyWith(
      status: 'done',
      completedAt: now,
      completedBy: FirebaseAuth.instance.currentUser?.uid,
      completedByName: actorLabel,
      tags: updatedTags,
      updatedAt: now,
    );
    final savedId = await saveNote(companyId: normalizedCompanyId, note: updatedNote);
    if (savedId == null) return false;
    try {
      await ref.read(notesRepositoryProvider).logNoteAction(
            companyId: normalizedCompanyId,
            noteId: savedId,
            action: 'note_done',
            meta: {
              'noteType': updatedNote.noteType,
              'title': updatedNote.title,
            },
          );
    } catch (_) {}
    await _writeNotifications(
      companyId: normalizedCompanyId,
      note: updatedNote.copyWith(id: savedId),
      newMentionIds: const <String>{},
      wasDone: false,
      isDone: true,
    );
    return true;
  }

  Future<void> _writeNotifications({
    required String companyId,
    required NoteModel note,
    required Set<String> newMentionIds,
    required bool wasDone,
    required bool isDone,
  }) async {
    final firestore = ref.read(firebaseServiceProvider).firestore;
    final actorId = FirebaseAuth.instance.currentUser?.uid;
    CompanyNotificationSettings settings = const CompanyNotificationSettings();
    try {
      final companySnap = await firestore
          .collection('companies')
          .doc(companyId)
          .get();
      settings = CompanyNotificationSettings.fromJson(
        companySnap.data()?['notificationSettings'],
      );
    } catch (_) {}

    final mentionRecipients = newMentionIds
        .where((id) => id.trim().isNotEmpty && id != actorId)
        .toSet();
    final closeRecipients = <String>{};

    if (!wasDone && isDone) {
      closeRecipients.addAll(note.mentionUserIds);
      if (note.createdBy != null && note.createdBy!.trim().isNotEmpty) {
        closeRecipients.add(note.createdBy!);
      }
      if (actorId != null) {
        closeRecipients.remove(actorId);
      }
    }

    if (!settings.noteMentions) {
      mentionRecipients.clear();
    }
    if (!settings.noteCompleted) {
      closeRecipients.clear();
    }

    if (mentionRecipients.isEmpty && closeRecipients.isEmpty) {
      return;
    }

    final batch = firestore.batch();
    final now = FieldValue.serverTimestamp();
    final preview = note.body.trim();
    final bodyPreview = preview.length > 140
        ? preview.substring(0, 140)
        : preview;

    void addNotification({
      required String userId,
      required String type,
      Map<String, dynamic>? meta,
    }) {
      final doc = firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc();
      batch.set(doc, {
        'companyId': companyId,
        'noteId': note.id,
        'type': type,
        'createdAt': now,
        'createdBy': note.createdBy,
        'title': note.title,
        'bodyPreview': bodyPreview,
        'tags': note.tags,
        if (meta != null) 'meta': meta,
      });
    }

    for (final userId in mentionRecipients) {
      addNotification(
        userId: userId,
        type: 'note_mention',
        meta: {'mentionUserIds': newMentionIds.toList()},
      );
    }

    if (!wasDone && isDone) {
      for (final userId in closeRecipients) {
        addNotification(
          userId: userId,
          type: 'note_closed',
          meta: {'mentionUserIds': note.mentionUserIds},
        );
      }
    }

    try {
      await batch.commit();
    } catch (e) {
      ref
          .read(loggerServiceProvider)
          .warn('Failed to write note notifications: $e');
    }
  }

  Future<List<String>> _resolveMentions(String companyId, String text) async {
    final mentioned = <String>{};
    for (final match in _mentionPattern.allMatches(text)) {
      final name = match.group(1)?.trim();
      if (name != null && name.isNotEmpty) {
        mentioned.add(name);
      }
    }
    for (final match in _simpleMentionPattern.allMatches(text)) {
      final name = match.group(1)?.trim();
      if (name != null && name.isNotEmpty) {
        mentioned.add(name);
      }
    }

    if (mentioned.isEmpty) return const <String>[];

    final resolvedIds = <String>{};
    try {
      final users = await ref
          .read(userRepositoryProvider)
          .fetchUsersByNamesOrEmails(mentioned);
      resolvedIds.addAll(users.map((user) => user.id));
    } catch (_) {}

    final names = mentioned.where((value) => !value.contains('@')).toList();
    if (companyId.trim().isNotEmpty && names.isNotEmpty) {
      final firestore = ref.read(firebaseServiceProvider).firestore;
      for (final chunk in _chunkValues(names, 10)) {
        final snapshot = await firestore
            .collection('companies')
            .doc(companyId)
            .collection('users')
            .where('name', whereIn: chunk)
            .get();
        for (final doc in snapshot.docs) {
          resolvedIds.add(doc.id);
        }
      }
    }

    return resolvedIds.toList();
  }

  Iterable<List<String>> _chunkValues(List<String> values, int size) sync* {
    for (var i = 0; i < values.length; i += size) {
      final end = i + size;
      yield values.sublist(i, end > values.length ? values.length : end);
    }
  }

  Future<String?> saveNote({
    required String companyId,
    required NoteModel note,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final noteId = await ref
          .read(notesRepositoryProvider)
          .saveNote(companyId: companyId, note: note);
      state = state.copyWith(isLoading: false);
      return noteId;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to save note: $e',
      );
      return null;
    }
  }

  Future<bool> deleteNote({
    required String companyId,
    required String noteId,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(notesRepositoryProvider)
          .deleteNote(companyId: companyId, noteId: noteId);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to delete note: $e',
      );
      return false;
    }
  }
}

// TODO: Add notification read status and in-app badge counts.
