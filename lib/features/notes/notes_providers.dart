part of '../../app.dart';

final notesStreamProvider =
    StreamProvider.autoDispose.family<List<NoteModel>, String>(
  (ref, companyId) {
    return ref.read(notesRepositoryProvider).watchNotes(companyId);
  },
);

final showDoneNotesProvider = StateProvider<bool>((ref) => false);
final notesSearchQueryProvider = StateProvider<String>((ref) => '');

class NoteActionState {
  const NoteActionState({
    this.isLoading = false,
    this.errorMessage,
  });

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

  Future<bool> saveNote({
    required String companyId,
    required NoteModel note,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref.read(notesRepositoryProvider).saveNote(
            companyId: companyId,
            note: note,
          );
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to save note: $e',
      );
      return false;
    }
  }

  Future<bool> deleteNote({
    required String companyId,
    required String noteId,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref.read(notesRepositoryProvider).deleteNote(
            companyId: companyId,
            noteId: noteId,
          );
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

// TODO: Add @mention parsing and map to user IDs.
// TODO: Add tag filtering + "show done" derived provider.
// TODO: Add notifications subcollection writes on mention/close.
// TODO: Implement note create/edit UI wired to NoteActionController.
