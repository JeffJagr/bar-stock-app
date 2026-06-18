part of '../../app.dart';

class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  static const String routeName = '/notes';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companyId = ref.watch(activeCompanyIdProvider);
    final canEdit =
        ref.watch(permissionCheckProvider(PermissionAction.createNotes));
    final canDelete =
        ref.watch(permissionCheckProvider(PermissionAction.deleteNotes));
    if (companyId == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.info_outline, size: 48),
            const SizedBox(height: 12),
            const Text('Select a company to view notes'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () =>
                  context.pushNamed(CompanySelectionScreen.routeName),
              child: const Text('Choose Company'),
            ),
          ],
        ),
      );
    }

    ref.listen<NoteActionState>(
      noteActionControllerProvider,
      (previous, next) {
        final message = next.errorMessage;
        if (message != null && message != previous?.errorMessage) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
        }
      },
    );

    final notesAsync = ref.watch(filteredNotesProvider(companyId));
    final tagsAsync = ref.watch(availableNoteTagsProvider(companyId));
    final showDone = ref.watch(showDoneNotesProvider);
    final selectedTag = ref.watch(notesSelectedTagProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: [
          IconButton(
            tooltip: showDone ? 'Hide done' : 'Show done',
            icon: Icon(showDone ? Icons.check_circle : Icons.check_circle_outline),
            onPressed: () => ref.read(showDoneNotesProvider.notifier).state =
                !showDone,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (value) =>
                  ref.read(notesSearchQueryProvider.notifier).state =
                      value.trim(),
              decoration: const InputDecoration(
                hintText: 'Search notes or tags',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          tagsAsync.when(
            data: (tags) {
              if (tags.isEmpty) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected:
                            selectedTag == null || selectedTag.trim().isEmpty,
                        onSelected: (_) => ref
                            .read(notesSelectedTagProvider.notifier)
                            .state = null,
                      ),
                      for (final tag in tags)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: ChoiceChip(
                            label: Text(tag),
                            selected: tag.toLowerCase() ==
                                (selectedTag ?? '').toLowerCase(),
                            onSelected: (_) => ref
                                .read(notesSelectedTagProvider.notifier)
                                .state = tag,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (error, stackTrace) => const SizedBox.shrink(),
          ),
          Expanded(
            child: notesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline,
                          color: Colors.redAccent, size: 40),
                      const SizedBox(height: 12),
                      Text('Failed to load notes.\n$e'),
                    ],
                  ),
                ),
              ),
              data: (notes) {
                if (notes.isEmpty) {
                  return const Center(
                    child: Text('No notes yet.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: notes.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    final isDone =
                        note.status.toLowerCase() == 'done' ||
                        note.tags.any((tag) => tag.toLowerCase() == 'done');
                    final noteType = _normalizeNoteType(note.noteType);
                    final typeColor = _noteTypeColor(noteType, isDone: isDone);
                    final typeIcon = _noteTypeIcon(noteType, isDone: isDone);
                    final assignee = _noteAssigneeLabel(note);
                    final creator = _noteCreatorLabel(note);
                    final completer = isDone ? _noteCompleterLabel(note) : null;
                    return Card(
                      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                      child: ListTile(
                        leading: Icon(typeIcon, color: typeColor),
                        title: Text(
                          note.title.isEmpty ? 'Untitled note' : note.title,
                        ),
                        subtitle: Text(
                          '${_noteTypeLabel(noteType)} | $assignee'
                          '\nCreated by: $creator'
                          '${completer == null ? '' : '\nCompleted by: $completer'}'
                          '${note.body.isEmpty ? '' : '\n${note.body}'}',
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: isDone
                            ? const Icon(Icons.check_circle, color: Colors.green)
                            : (noteType == 'todo'
                                  ? FilledButton.tonal(
                                      onPressed: () async {
                                        final success = await ref
                                            .read(
                                              noteActionControllerProvider
                                                  .notifier,
                                            )
                                            .markTodoDone(
                                              companyId: companyId,
                                              note: note,
                                            );
                                        if (!context.mounted || !success) return;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text('To-Do marked done'),
                                          ),
                                        );
                                      },
                                      child: const Text('Done'),
                                    )
                                  : null),
                        onTap: () {
                          _openNoteDetail(
                            context,
                            note: note,
                            companyId: companyId,
                            canEdit: canEdit,
                            canDelete: canDelete,
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        onPressed: () => _openNoteEditor(
          context,
          companyId: companyId,
          canDelete: canDelete,
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

void _openNoteDetail(
  BuildContext context, {
  required String companyId,
  required NoteModel note,
  required bool canEdit,
  required bool canDelete,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _NoteDetailSheet(
      parentContext: context,
      companyId: companyId,
      note: note,
      canEdit: canEdit,
      canDelete: canDelete,
    ),
  );
}

void _openNoteEditor(
  BuildContext context, {
  required String companyId,
  required bool canDelete,
  NoteModel? note,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _NoteEditorSheet(
      companyId: companyId,
      canDelete: canDelete,
      note: note,
    ),
  );
}

class _NoteDetailSheet extends ConsumerWidget {
  const _NoteDetailSheet({
    required this.parentContext,
    required this.companyId,
    required this.note,
    required this.canEdit,
    required this.canDelete,
  });

  final BuildContext parentContext;
  final String companyId;
  final NoteModel note;
  final bool canEdit;
  final bool canDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final createdLabel =
        note.createdAt != null ? _formatDate(note.createdAt!) : 'Unknown';
    final updatedLabel =
        note.updatedAt != null ? _formatDate(note.updatedAt!) : null;
    final tags = note.tags.where((tag) => tag.trim().isNotEmpty).toList();
    final isDone =
        note.status.toLowerCase() == 'done' ||
        note.tags.any((tag) => tag.toLowerCase() == 'done');
    final noteType = _normalizeNoteType(note.noteType);
    final assignee = _noteAssigneeLabel(note);
    final creator = _noteCreatorLabel(note);
    final completer = isDone ? _noteCompleterLabel(note) : null;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        top: 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            note.title.isEmpty ? 'Untitled note' : note.title,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _noteTypeIcon(noteType, isDone: isDone),
                size: 18,
                color: _noteTypeColor(noteType, isDone: isDone),
              ),
              const SizedBox(width: 6),
              Text(
                '${_noteTypeLabel(noteType)} | ${isDone ? 'Done' : 'Open'}',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Assignee: $assignee',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Created by: $creator',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (completer != null)
            Text(
              'Completed by: $completer',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const SizedBox(height: 16),
          Text(
            note.body.isEmpty ? 'No details' : note.body,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Text(
            'Tags',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          if (tags.isEmpty)
            const Text('No tags')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: tags
                  .map((tag) => Chip(label: Text(tag)))
                  .toList(),
            ),
          const SizedBox(height: 16),
          Text(
            'Created: $createdLabel',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (updatedLabel != null)
            Text(
              'Updated: $updatedLabel',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const SizedBox(height: 16),
          // TODO: Add comments thread for notes.
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: canEdit
                      ? () {
                          Navigator.pop(context);
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!parentContext.mounted) return;
                            _openNoteEditor(
                              parentContext,
                              companyId: companyId,
                              note: note,
                              canDelete: canDelete,
                            );
                          });
                        }
                      : null,
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _NoteEditorSheet extends ConsumerStatefulWidget {
  const _NoteEditorSheet({
    required this.companyId,
    required this.canDelete,
    this.note,
  });

  final String companyId;
  final bool canDelete;
  final NoteModel? note;

  @override
  ConsumerState<_NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends ConsumerState<_NoteEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late final TextEditingController _tagsController;
  late String _noteType;
  late String _assigneeScope;
  String? _assigneeUserId;
  String? _assigneeName;
  late bool _isDone;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _bodyController = TextEditingController(text: widget.note?.body ?? '');
    final tags = (widget.note?.tags ?? const <String>[])
        .where((tag) => tag.toLowerCase() != 'done')
        .toList();
    _tagsController = TextEditingController(text: tags.join(', '));
    _noteType = _normalizeNoteType(widget.note?.noteType ?? 'basic');
    _assigneeScope = widget.note?.assigneeScope ?? 'none';
    _assigneeUserId = widget.note?.assigneeUserId;
    _assigneeName = widget.note?.assigneeName;
    _isDone =
        widget.note?.status.toLowerCase() == 'done' ||
        (widget.note?.tags.any((tag) => tag.toLowerCase() == 'done') ?? false);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  List<String> _parseTags(String raw, {required bool isDone}) {
    final tags = raw
        .split(',')
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toSet()
        .toList();
    if (isDone && !tags.contains('done')) {
      tags.add('done');
    } else if (!isDone) {
      tags.removeWhere((tag) => tag.toLowerCase() == 'done');
    }
    return tags;
  }

  Future<void> _pickAssignee() async {
    List<StaffUserModel> staff;
    try {
      staff = await ref
          .read(staffMembersProvider(widget.companyId).future)
          .timeout(const Duration(seconds: 6));
    } catch (_) {
      staff = ref.read(staffMembersProvider(widget.companyId)).valueOrNull ??
          const <StaffUserModel>[];
    }

    final byId = <String, StaffUserModel>{
      for (final member in staff)
        if (member.id.trim().isNotEmpty) member.id.trim(): member,
    };

    if (byId.values.where((member) => member.active).isEmpty) {
      try {
        final membersSnap = await FirebaseFirestore.instance
            .collection('companies')
            .doc(widget.companyId)
            .collection('members')
            .limit(100)
            .get()
            .timeout(const Duration(seconds: 6));
        for (final doc in membersSnap.docs) {
          final data = doc.data();
          final memberId = doc.id.trim();
          if (memberId.isEmpty || byId.containsKey(memberId)) continue;
          final role = (data['role'] as String?)?.trim();
          final name = (data['name'] as String?)?.trim();
          final email = (data['email'] as String?)?.trim();
          final display = (name != null && name.isNotEmpty)
              ? name
              : ((email != null && email.isNotEmpty) ? email : memberId);
          byId[memberId] = StaffUserModel(
            id: memberId,
            companyId: widget.companyId,
            name: display,
            pin: '',
            role: role,
            active: (data['active'] as bool?) ?? true,
          );
        }
      } catch (_) {
        // Ignore fallback failures and keep available candidates.
      }
    }

    if (byId.values.where((member) => member.active).isEmpty) {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null && currentUser.uid.trim().isNotEmpty) {
        final label = (currentUser.displayName ?? currentUser.email ?? '').trim();
        byId[currentUser.uid] = StaffUserModel(
          id: currentUser.uid,
          companyId: widget.companyId,
          name: label.isEmpty ? currentUser.uid : label,
          pin: '',
          role: 'owner',
          active: true,
        );
      }
    }

    if (!mounted) return;
    staff = byId.values.where((member) => member.active).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final current = _AssigneeSelection(
      scope: _assigneeScope,
      userId: _assigneeUserId,
      userName: _assigneeName,
    );
    final selected = await showDialog<_AssigneeSelection>(
      context: context,
      builder: (dialogContext) {
        var scope = current.scope;
        String? selectedUserId = current.userId;
        String? selectedUserName = current.userName;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Assign Note'),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RadioGroup<String>(
                        groupValue: scope,
                        onChanged: (String? value) {
                          setState(() {
                            final nextScope = value ?? 'none';
                            scope = nextScope;
                            if (nextScope == 'specific') {
                              if (selectedUserId == null && staff.isNotEmpty) {
                                selectedUserId = staff.first.id;
                                selectedUserName = staff.first.name;
                              }
                            } else {
                              selectedUserId = null;
                              selectedUserName = null;
                            }
                          });
                        },
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RadioListTile<String>(
                              value: 'none',
                              title: Text('Assign to none'),
                            ),
                            RadioListTile<String>(
                              value: 'everyone',
                              title: Text('Assign to everyone'),
                            ),
                            RadioListTile<String>(
                              value: 'specific',
                              title: Text('Assign to specific staff'),
                            ),
                          ],
                        ),
                      ),
                      if (scope == 'specific') ...[
                        const SizedBox(height: 8),
                        if (staff.isEmpty)
                          const Text('No staff members available.')
                        else
                          DropdownButtonFormField<String>(
                            initialValue:
                                staff.any((member) => member.id == selectedUserId)
                                ? selectedUserId
                                : null,
                            items: staff
                                .map(
                                  (member) => DropdownMenuItem<String>(
                                    value: member.id,
                                    child: Text(member.name),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                if (value == null) {
                                  selectedUserId = null;
                                  selectedUserName = null;
                                  return;
                                }
                                selectedUserId = value;
                                selectedUserName = staff
                                    .firstWhere(
                                      (member) => member.id == value,
                                      orElse: () => staff.first,
                                    )
                                    .name;
                              });
                            },
                            decoration: const InputDecoration(
                              labelText: 'Staff member',
                              border: OutlineInputBorder(),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    if (scope == 'specific' && (selectedUserId ?? '').isEmpty) {
                      return;
                    }
                    Navigator.pop(
                      dialogContext,
                      _AssigneeSelection(
                        scope: scope,
                        userId: scope == 'specific' ? selectedUserId : null,
                        userName: scope == 'specific' ? selectedUserName : null,
                      ),
                    );
                  },
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() {
      _assigneeScope = selected.scope;
      _assigneeUserId = selected.userId;
      _assigneeName = selected.userName;
    });
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    if (title.isEmpty && body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a title or note content.')),
      );
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final allowDone = _noteType == 'todo';
    final effectiveDone = allowDone ? _isDone : false;
    final tags = _parseTags(_tagsController.text, isDone: effectiveDone);
    final success =
        await ref.read(noteActionControllerProvider.notifier).upsertNote(
              companyId: widget.companyId,
              existing: widget.note,
              title: title,
              body: body,
              noteType: _noteType,
              assigneeScope: _assigneeScope,
              assigneeUserId: _assigneeUserId,
              assigneeName: _assigneeName,
              isDone: effectiveDone,
              tags: tags,
            );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.note == null ? 'Note created' : 'Note updated'),
        ),
      );
    }
  }

  Future<void> _delete() async {
    if (widget.note == null || !widget.canDelete) return;
    final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete note'),
            content: const Text('Delete this note? This cannot be undone.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirm) return;
    final success =
        await ref.read(noteActionControllerProvider.notifier).deleteNote(
              companyId: widget.companyId,
              noteId: widget.note!.id,
            );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Note deleted')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(noteActionControllerProvider);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        top: 12,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.note == null ? 'New Note' : 'Edit Note',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bodyController,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Details',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _noteType,
              items: const [
                DropdownMenuItem(
                  value: 'important',
                  child: Text('Note Bene (Important)'),
                ),
                DropdownMenuItem(value: 'todo', child: Text('To-Do')),
                DropdownMenuItem(value: 'basic', child: Text('Basic')),
              ],
              onChanged: state.isLoading
                  ? null
                  : (value) {
                      if (value == null) return;
                      setState(() {
                        _noteType = value;
                        if (_noteType != 'todo') {
                          _isDone = false;
                        }
                      });
                    },
              decoration: const InputDecoration(
                labelText: 'Type',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.assignment_ind_outlined),
              title: const Text('Assignee'),
              subtitle: Text(
                _assigneeScope == 'specific'
                    ? (_assigneeName ?? 'Specific staff')
                    : (_assigneeScope == 'everyone' ? 'Everyone' : 'None'),
              ),
              trailing: TextButton(
                onPressed: state.isLoading ? null : _pickAssignee,
                child: const Text('Select'),
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _tagsController,
              decoration: const InputDecoration(
                labelText: 'Tags (comma separated)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            if (_noteType == 'todo')
              SwitchListTile(
                value: _isDone,
                onChanged: state.isLoading
                    ? null
                    : (value) => setState(() => _isDone = value),
                title: const Text('Mark as done'),
                contentPadding: EdgeInsets.zero,
              ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: state.isLoading ? null : _save,
              icon: state.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(state.isLoading ? 'Saving...' : 'Save'),
            ),
            TextButton(
              onPressed: state.isLoading ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            if (widget.note != null && widget.canDelete) ...[
              const Divider(),
              TextButton.icon(
                onPressed: state.isLoading ? null : _delete,
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                label: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.redAccent),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AssigneeSelection {
  const _AssigneeSelection({
    required this.scope,
    this.userId,
    this.userName,
  });

  final String scope;
  final String? userId;
  final String? userName;
}

String _normalizeNoteType(String raw) {
  switch (raw.trim().toLowerCase()) {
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

String _noteTypeLabel(String noteType) {
  switch (_normalizeNoteType(noteType)) {
    case 'important':
      return 'Note Bene';
    case 'todo':
      return 'To-Do';
    case 'basic':
    default:
      return 'Basic';
  }
}

IconData _noteTypeIcon(String noteType, {required bool isDone}) {
  if (isDone) return Icons.check_circle;
  switch (_normalizeNoteType(noteType)) {
    case 'important':
      return Icons.priority_high_rounded;
    case 'todo':
      return Icons.checklist_rtl;
    case 'basic':
    default:
      return Icons.note_alt_outlined;
  }
}

Color _noteTypeColor(String noteType, {required bool isDone}) {
  if (isDone) return Colors.green;
  switch (_normalizeNoteType(noteType)) {
    case 'important':
      return Colors.redAccent;
    case 'todo':
      return Colors.amber.shade800;
    case 'basic':
    default:
      return Colors.blueGrey;
  }
}

String _noteAssigneeLabel(NoteModel note) {
  final scope = note.assigneeScope.trim().toLowerCase();
  if (scope == 'everyone') return 'Everyone';
  if (scope == 'specific') {
    final name = (note.assigneeName ?? '').trim();
    return name.isEmpty ? 'Specific staff' : name;
  }
  return 'No assignee';
}

String _noteCreatorLabel(NoteModel note) {
  final byName = (note.createdByName ?? '').trim();
  if (byName.isNotEmpty) return byName;
  final byId = (note.createdBy ?? '').trim();
  if (byId.isNotEmpty) return byId;
  return 'Unknown';
}

String _noteCompleterLabel(NoteModel note) {
  final byName = (note.completedByName ?? '').trim();
  if (byName.isNotEmpty) return byName;
  final byId = (note.completedBy ?? '').trim();
  if (byId.isNotEmpty) return byId;
  return 'Unknown';
}
