part of '../../app.dart';

class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  static const String routeName = '/notes';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companyId = ref.watch(activeCompanyIdProvider);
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

    final notesAsync = ref.watch(notesStreamProvider(companyId));
    final showDone = ref.watch(showDoneNotesProvider);
    final query = ref.watch(notesSearchQueryProvider);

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
                final filtered = notes.where((note) {
                  final isDone = note.tags.contains('done');
                  if (!showDone && isDone) return false;
                  if (query.isEmpty) return true;
                  final q = query.toLowerCase();
                  return note.title.toLowerCase().contains(q) ||
                      note.body.toLowerCase().contains(q) ||
                      note.tags.any((tag) => tag.toLowerCase().contains(q));
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('No notes yet.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final note = filtered[index];
                    final isDone = note.tags.contains('done');
                    return ListTile(
                      leading: Icon(
                        isDone ? Icons.check_circle : Icons.note_alt_outlined,
                      ),
                      title: Text(note.title.isEmpty ? 'Untitled note' : note.title),
                      subtitle: Text(
                        note.body.isEmpty ? 'No details' : note.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: isDone
                          ? const Icon(Icons.check, color: Colors.green)
                          : null,
                      onTap: () {
                        // TODO: Open note detail/edit sheet.
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Open note creation dialog/screen.
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

// TODO: Add note detail sheet for editing + mark done toggle.
