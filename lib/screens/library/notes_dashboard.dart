import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app_state.dart';
import '../../db/db_service.dart';
import '../../models.dart';
import '../../ui/sync_ui.dart';

// ----------------------------------------------------------
// SYNCPACE NOTES DASHBOARD
// ----------------------------------------------------------

class NotesTab extends StatefulWidget {
  const NotesTab({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  State<NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends State<NotesTab> {
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String? _deletingId;
  String _librarySection = 'All Notes';
  int _libraryBottomIndex = 0;
  int _todoFilter = 0;

  Color get _background => Theme.of(context).scaffoldBackgroundColor;

  Color get _surface => context.syncCard;

  Color get _nestedSurface => context.syncTint;

  Color get _primaryText => context.syncInk;

  Color get _secondaryText => context.syncSubtle;

  Color get _border => context.syncLine;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _border),
    );
  }

  Future<void> _openEditor({Note? note}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(note: note),
      ),
    );
  }

  Future<void> _deleteNote(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface,
        title: Text(
          'Permanently delete this note?',
          style: TextStyle(color: _primaryText),
        ),
        content: Text(
          'This will permanently delete "${note.title}". This action cannot be undone.',
          style: TextStyle(color: _secondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Delete',
              style: TextStyle(
                color: Theme.of(dialogContext).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deletingId = note.id);

    try {
      await DbService.instance.permanentlyDeleteNote(
        uid: appState.uid,
        noteId: note.id,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Note permanently deleted.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete note: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _deletingId = null);
      }
    }
  }

  Future<void> _copyNote(Note note) async {
    await Clipboard.setData(
      ClipboardData(
        text: '${note.title}\n\n${note.body}',
      ),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Note copied to clipboard.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() => _searchQuery = value.trim().toLowerCase());
      },
      style: TextStyle(color: _primaryText),
      decoration: InputDecoration(
        hintText: 'Search your notes...',
        hintStyle: TextStyle(color: _secondaryText),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: _secondaryText,
        ),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                icon: Icon(
                  Icons.close_rounded,
                  color: _secondaryText,
                ),
              )
            : null,
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: context.syncAccent,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required String title,
    required String message,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 35,
      ),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Container(
            width: 65,
            height: 65,
            decoration: BoxDecoration(
              color: context.syncTint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              icon,
              color: context.syncAccent,
              size: 30,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            title,
            style: TextStyle(
              color: _primaryText,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _secondaryText,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesList(List<Note> notes, {String section = 'All Notes'}) {
    final filteredNotes = notes.where((note) {
      if (note.deletedAt != null) return false;

      if (_searchQuery.isEmpty) return true;

      return note.title.toLowerCase().contains(_searchQuery) ||
          note.body.toLowerCase().contains(_searchQuery);
    }).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    if (filteredNotes.isEmpty) {
      if (_searchQuery.isNotEmpty) {
        return _buildEmptyState(
          title: 'No matching notes',
          message: 'Try searching with another title or keyword.',
          icon: Icons.search_off_rounded,
        );
      }

      return _buildEmptyState(
        title: 'No notes yet',
        message: 'Tap the + button to create your first note.',
        icon: Icons.note_add_outlined,
      );
    }

    return Column(
      children: filteredNotes.map((note) {
        return _NoteCard(
          note: note,
          deleting: _deletingId == note.id,
          onTap: () => _openEditor(note: note),
          onCopy: () => _copyNote(note),
          onDelete: () => _deleteNote(note),
          surface: _surface,
          nestedSurface: _nestedSurface,
          primaryText: _primaryText,
          secondaryText: _secondaryText,
          border: _border,
        );
      }).toList(),
    );
  }

  Future<void> _showTodoEditor({Task? task}) async {
    final isEditing = task != null;
    final controller = TextEditingController(
      text: task?.title ?? '',
    );

    try {
      final result = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: _surface,
            title: Text(
              isEditing ? 'Edit task' : 'Add a task',
              style: TextStyle(color: _primaryText),
            ),
            content: TextField(
              controller: controller,
              autofocus: true,
              maxLength: 100,
              style: TextStyle(color: _primaryText),
              decoration: InputDecoration(
                hintText: 'What do you need to do?',
                hintStyle: TextStyle(color: _secondaryText),
              ),
              onSubmitted: (_) {
                if (controller.text.trim().isNotEmpty) {
                  Navigator.pop(
                    dialogContext,
                    controller.text.trim(),
                  );
                }
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final text = controller.text.trim();
                  if (text.isEmpty) return;
                  Navigator.pop(dialogContext, text);
                },
                child: Text(isEditing ? 'Save' : 'Add task'),
              ),
            ],
          );
        },
      );

      if (result == null || result.trim().isEmpty || !mounted) return;

      await DbService.instance.saveLibraryTodoTask(
        id: task?.id,
        uid: appState.uid,
        title: result.trim(),
        dueDate: task?.dueDate ?? fmtDate(DateTime.now()),
        done: task?.done ?? false,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEditing ? 'Task updated.' : 'Task added.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save task: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _toggleTodoItem(Task task, bool completed) async {
    try {
      await DbService.instance.setLibraryTodoTaskDone(
        uid: appState.uid,
        id: task.id,
        done: completed,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to update task: $error')),
      );
    }
  }

  Future<void> _deleteTodoItem(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface,
        title: Text(
          'Delete task?',
          style: TextStyle(color: _primaryText),
        ),
        content: Text(
          'This task will be permanently removed.',
          style: TextStyle(color: _secondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await DbService.instance.deleteLibraryTodoTask(
        uid: appState.uid,
        id: task.id,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Task deleted.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to delete task: $error')),
      );
    }
  }

  Widget _buildTodoTab() {
    return StreamBuilder<List<Task>>(
      stream: DbService.instance.watchLibraryTodoTasks(appState.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(color: context.syncAccent),
          );
        }

        final tasks = snapshot.data ?? <Task>[];

        final pendingCount = tasks.where((task) => !task.done).length;
        final completedCount = tasks.where((task) => task.done).length;

        final filteredTasks = tasks
            .where((task) => _todoFilter == 0 ? !task.done : task.done)
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));

        final taskCards = filteredTasks.map((task) {
          return Container(
            margin: const EdgeInsets.only(bottom: 9),
            decoration: _cardDecoration(),
            child: Row(
              children: [
                Checkbox(
                  value: task.done,
                  activeColor: context.syncAccent,
                  onChanged: (value) {
                    if (value != null) {
                      _toggleTodoItem(task, value);
                    }
                  },
                ),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _showTodoEditor(task: task),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: TextStyle(
                              color: task.done ? _secondaryText : _primaryText,
                              decoration: task.done
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Personal task',
                            style: TextStyle(
                              color: _secondaryText,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: _secondaryText,
                  ),
                  onSelected: (action) {
                    if (action == 'edit') {
                      _showTodoEditor(task: task);
                    } else if (action == 'delete') {
                      _deleteTodoItem(task);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit task'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete task'),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
              ],
            ),
          );
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'TO-DO LIST',
                    style: TextStyle(
                      color: _primaryText,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _showTodoEditor(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add task'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$pendingCount pending Â· $completedCount completed',
              style: TextStyle(
                color: _secondaryText,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text('Pending ($pendingCount)'),
                  selected: _todoFilter == 0,
                  onSelected: (_) {
                    setState(() => _todoFilter = 0);
                  },
                ),
                ChoiceChip(
                  label: Text('Completed ($completedCount)'),
                  selected: _todoFilter == 1,
                  onSelected: (_) {
                    setState(() => _todoFilter = 1);
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: taskCards.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _todoFilter == 0
                                ? Icons.check_circle_outline_rounded
                                : Icons.playlist_add_check_rounded,
                            size: 42,
                            color: _secondaryText,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _todoFilter == 0
                                ? 'No pending tasks'
                                : 'No completed tasks yet',
                            style: TextStyle(
                              color: _primaryText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Add a task to get started.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _secondaryText),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 16),
                      children: taskCards,
                    ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final notesContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Your ideas, all in one place.',
                style: TextStyle(
                  color: _secondaryText,
                  fontSize: 13,
                ),
              ),
            ),
            IconButton(
              onPressed: () => _openEditor(),
              tooltip: 'Create note',
              icon: Icon(
                Icons.add_circle_outline_rounded,
                color: context.syncAccent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const SizedBox(height: 12),
        _buildSearchField(),
        const SizedBox(height: 16),
        Expanded(
          child: StreamBuilder<List<Note>>(
            stream: DbService.instance.watchNotes(appState.uid),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Unable to load your notes.',
                    style: TextStyle(color: _secondaryText),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return Center(
                  child: CircularProgressIndicator(
                    color: context.syncAccent,
                  ),
                );
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildNotesList(
                  snapshot.data ?? <Note>[],
                  section: 'All Notes',
                ),
              );
            },
          ),
        ),
      ],
    );

    final Widget selectedContent =
        _libraryBottomIndex == 1 ? _buildTodoTab() : notesContent;
    if (widget.embedded) {
      return Container(
        height: 420,
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
        ),
        padding: const EdgeInsets.all(14),
        child: notesContent,
      );
    }

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _primaryText,
        elevation: 0,
        title: Text(
          'My Notes',
          style: TextStyle(
            color: _primaryText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButton:
          _libraryBottomIndex == 0 && _librarySection == 'All Notes'
              ? FloatingActionButton(
                  onPressed: () => _openEditor(),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  tooltip: 'Create note',
                  child: const Icon(Icons.add_rounded, size: 28),
                )
              : null,
      bottomNavigationBar: NavigationBar(
        height: 62,
        backgroundColor: _surface,
        indicatorColor: context.syncAccent.withValues(alpha: 0.14),
        selectedIndex: _libraryBottomIndex,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) {
          setState(() => _libraryBottomIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.library_books_outlined, size: 19),
            selectedIcon: Icon(Icons.library_books_rounded, size: 19),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined, size: 19),
            selectedIcon: Icon(Icons.checklist_rounded, size: 19),
            label: 'To-do List',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
          child: selectedContent,
        ),
      ),
    );
  }
}
// ----------------------------------------------------------
// NOTE CARD
// ----------------------------------------------------------

class _NoteCard extends StatelessWidget {
  final Note note;
  final bool deleting;
  final VoidCallback onTap;
  final VoidCallback onCopy;
  final VoidCallback onDelete;

  final Color surface;
  final Color nestedSurface;
  final Color primaryText;
  final Color secondaryText;
  final Color border;

  const _NoteCard({
    required this.note,
    required this.deleting,
    required this.onTap,
    required this.onCopy,
    required this.onDelete,
    required this.surface,
    required this.nestedSurface,
    required this.primaryText,
    required this.secondaryText,
    required this.border,
  });

  String _formatDate() {
    final date = DateTime.fromMillisecondsSinceEpoch(note.updatedAt);

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: primaryText,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Note options',
                    color: surface,
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      color: secondaryText,
                    ),
                    onSelected: (value) {
                      if (value == 'copy') onCopy();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'copy',
                        child: Row(
                          children: [
                            Icon(
                              Icons.copy_rounded,
                              size: 18,
                              color: primaryText,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Copy',
                              style: TextStyle(color: primaryText),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Delete',
                              style: TextStyle(color: primaryText),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                note.body.isEmpty ? 'No content' : note.body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: secondaryText,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 13,
                    color: secondaryText,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _formatDate(),
                    style: TextStyle(
                      color: secondaryText,
                      fontSize: 10,
                    ),
                  ),
                  const Spacer(),
                  if (deleting)
                    SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    )
                  else
                    Text(
                      'Open note',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------
// NOTE HIGHLIGHT TEXT CONTROLLER
// ----------------------------------------------------------

class _HighlightTextEditingController extends TextEditingController {
  _HighlightTextEditingController({
    required String text,
    required List<Json> initialHighlights,
  }) : super(text: text) {
    highlights = initialHighlights
        .map((item) => Map<String, Object?>.from(item))
        .toList();
  }

  List<Json> highlights = [];

  static const Map<String, Color> colors = {
    'yellow': Color(0x66F5D547),
    'mint': Color(0x665DBB96),
    'pink': Color(0x66F28BA8),
    'blue': Color(0x6677A9F5),
    'purple': Color(0x669D8BE8),
    'red': Color(0x66EF5350),
    'orange': Color(0x66FF9800),
  };

  void replaceHighlights(List<Json> value) {
    highlights = value.map((item) => Map<String, Object?>.from(item)).toList();
    notifyListeners();
  }

  void syncHighlights(List<Json> value) {
    highlights = value.map((item) => Map<String, Object?>.from(item)).toList();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (highlights.isEmpty || text.isEmpty) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }

    final valid = highlights.where((item) {
      final start = item['start'];
      final end = item['end'];
      final color = item['color'];

      return start is int &&
          end is int &&
          start >= 0 &&
          end <= text.length &&
          start < end &&
          colors.containsKey(color);
    }).toList()
      ..sort((a, b) => (a['start'] as int).compareTo(b['start'] as int));

    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final item in valid) {
      final start = item['start'] as int;
      final end = item['end'] as int;

      if (start < cursor) continue;

      if (start > cursor) {
        spans.add(TextSpan(
          text: text.substring(cursor, start),
          style: style,
        ));
      }

      final color = colors[item['color']]!;

      spans.add(TextSpan(
        text: text.substring(start, end),
        style: style?.copyWith(backgroundColor: color) ??
            TextStyle(backgroundColor: color),
      ));

      cursor = end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(
        text: text.substring(cursor),
        style: style,
      ));
    }

    return TextSpan(children: spans);
  }
}

// ----------------------------------------------------------
// NOTE EDITOR
// ----------------------------------------------------------

class NoteEditorScreen extends StatefulWidget {
  final Note? note;

  const NoteEditorScreen({
    super.key,
    this.note,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final _HighlightTextEditingController _bodyController;

  bool _saving = false;
  late double _fontSize;
  late TextAlign _paragraphAlignment;

  Color get _background => Theme.of(context).scaffoldBackgroundColor;

  Color get _surface => context.syncCard;

  Color get _primaryText => context.syncInk;

  Color get _secondaryText => context.syncSubtle;

  Color get _border => context.syncLine;

  bool get _isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(
      text: widget.note?.title ?? '',
    );

    _bodyController = _HighlightTextEditingController(
      text: widget.note?.body ?? '',
      initialHighlights: widget.note?.highlights ?? const [],
    );

    _bodyController.addListener(_reconcileHighlights);

    _fontSize = widget.note?.fontSize ??
        appState.preferences.defaultNoteFontSize.toDouble();

    final savedAlignment = widget.note?.paragraphAlignment ??
        appState.preferences.defaultNoteAlignment;

    _paragraphAlignment = switch (savedAlignment) {
      'center' => TextAlign.center,
      'right' => TextAlign.right,
      'justify' => TextAlign.justify,
      _ => TextAlign.left,
    };
  }

  @override
  void dispose() {
    _bodyController.removeListener(_reconcileHighlights);
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _reconcileHighlights() {
    final currentText = _bodyController.text;
    final updated = <Json>[];

    for (final item in _bodyController.highlights) {
      final selectedText = item['text'] as String? ?? '';
      if (selectedText.isEmpty) continue;

      final start = item['start'];
      final end = item['end'];

      if (start is int &&
          end is int &&
          start >= 0 &&
          end <= currentText.length &&
          start < end &&
          currentText.substring(start, end) == selectedText) {
        updated.add(Map<String, Object?>.from(item));
        continue;
      }

      final newStart = currentText.indexOf(selectedText);
      if (newStart >= 0) {
        updated.add({
          ...item,
          'start': newStart,
          'end': newStart + selectedText.length,
        });
      }
    }

    _bodyController.syncHighlights(updated);
  }

  void _applyHighlight(String color) {
    final selection = _bodyController.selection;
    final start = selection.start;
    final end = selection.end;

    if (selection.isCollapsed ||
        start < 0 ||
        end > _bodyController.text.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select some text before applying a highlight.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final selectedText = _bodyController.text.substring(start, end);
    final updated = _bodyController.highlights
        .where((item) {
          final oldStart = item['start'];
          final oldEnd = item['end'];

          if (oldStart is! int || oldEnd is! int) return false;

          return oldEnd <= start || oldStart >= end;
        })
        .map((item) => Map<String, Object?>.from(item))
        .toList();

    updated.add({
      'start': start,
      'end': end,
      'text': selectedText,
      'color': color,
    });

    updated.sort((a, b) => (a['start'] as int).compareTo(b['start'] as int));

    _bodyController.replaceHighlights(updated);
  }

  void _removeHighlight() {
    final selection = _bodyController.selection;
    final start = selection.start;
    final end = selection.end;

    if (selection.isCollapsed || start < 0) return;

    final updated = _bodyController.highlights
        .where((item) {
          final oldStart = item['start'];
          final oldEnd = item['end'];

          if (oldStart is! int || oldEnd is! int) return true;

          return oldEnd <= start || oldStart >= end;
        })
        .map((item) => Map<String, Object?>.from(item))
        .toList();

    _bodyController.replaceHighlights(updated);
  }

  Widget _highlightColorButton(String color, String label) {
    final selectedColor = _HighlightTextEditingController.colors[color]!;

    return ActionChip(
      avatar: Container(
        width: 15,
        height: 15,
        decoration: BoxDecoration(
          color: selectedColor,
          shape: BoxShape.circle,
          border: Border.all(color: _border),
        ),
      ),
      label: Text(label),
      onPressed: _saving ? null : () => _applyHighlight(color),
      backgroundColor: _surface,
      side: BorderSide(color: _border),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      labelStyle: TextStyle(
        color: _primaryText,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  Widget _removeHighlightButton() {
    return ActionChip(
      avatar: Icon(
        Icons.highlight_off_rounded,
        size: 16,
        color: _secondaryText,
      ),
      label: const Text('Remove'),
      onPressed: _saving ? null : _removeHighlight,
      backgroundColor: _surface,
      side: BorderSide(color: _border),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      labelStyle: TextStyle(
        color: _primaryText,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required Color fillColor,
    required Color borderColor,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: _secondaryText),
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.all(15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: context.syncAccent,
          width: 1.5,
        ),
      ),
    );
  }

  Future<void> _saveNote() async {
    if (_saving) return;

    final title = _titleController.text.trim();
    final body = _bodyController.text;

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a note title.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      await DbService.instance.saveNote(
        id: widget.note?.id,
        uid: appState.uid,
        title: title,
        body: body,
        fontSize: _fontSize,
        paragraphAlignment: switch (_paragraphAlignment) {
          TextAlign.center => 'center',
          TextAlign.right => 'right',
          TextAlign.justify => 'justify',
          _ => 'left',
        },
        highlights: _bodyController.highlights,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Note updated successfully.'
                : 'Note saved successfully.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save note: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _editorAlignmentChip(String label, TextAlign alignment) {
    final selected = _paragraphAlignment == alignment;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => _paragraphAlignment = alignment);
      },
      selectedColor: context.syncAccent.withValues(alpha: 0.18),
      labelStyle: TextStyle(
        color: selected ? context.syncAccent : _primaryText,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide(color: selected ? context.syncAccent : _border),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _primaryText,
        elevation: 0,
        title: Text(
          _isEditing ? 'Edit Note' : 'New Note',
          style: TextStyle(
            color: _primaryText,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Save note',
            onPressed: _saving ? null : _saveNote,
            icon: const Icon(Icons.check_rounded),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Note title',
                style: TextStyle(
                  color: _primaryText,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 9),
              TextField(
                controller: _titleController,
                maxLength: 100,
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                decoration: _fieldDecoration(
                  hint: 'Give your note a title...',
                  fillColor: _surface,
                  borderColor: _border,
                ),
              ),
              const SizedBox(height: 17),
              Text(
                'Your thoughts',
                style: TextStyle(
                  color: _primaryText,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 9),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Font size',
                          style: TextStyle(
                            color: _primaryText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${_fontSize.round()} pt',
                          style: TextStyle(
                            color: context.syncAccent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _fontSize.clamp(12.0, 24.0),
                      min: 12,
                      max: 24,
                      divisions: 12,
                      activeColor: context.syncAccent,
                      onChanged: (value) {
                        setState(() => _fontSize = value);
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Paragraph alignment',
                      style: TextStyle(
                        color: _primaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        _editorAlignmentChip('Left', TextAlign.left),
                        _editorAlignmentChip('Center', TextAlign.center),
                        _editorAlignmentChip('Right', TextAlign.right),
                        _editorAlignmentChip('Justified', TextAlign.justify),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Highlights',
                style: TextStyle(
                  color: _primaryText,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Select text in your note, then choose a color.',
                style: TextStyle(
                  color: _secondaryText,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 4,
                children: [
                  _highlightColorButton('yellow', 'Yellow'),
                  _highlightColorButton('mint', 'Mint'),
                  _highlightColorButton('pink', 'Pink'),
                  _highlightColorButton('blue', 'Blue'),
                  _highlightColorButton('purple', 'Purple'),
                  _highlightColorButton('red', 'Red'),
                  _highlightColorButton('orange', 'Orange'),
                  _removeHighlightButton(),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bodyController,
                maxLines: 16,
                minLines: 12,
                maxLength: 10000,
                textAlignVertical: TextAlignVertical.top,
                textAlign: _paragraphAlignment,
                style: TextStyle(
                  color: _primaryText,
                  fontSize: _fontSize,
                  height: 1.6,
                ),
                decoration: _fieldDecoration(
                  hint: 'Start writing your ideas here...',
                  fillColor: _surface,
                  borderColor: _border,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _saveNote,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  icon: _saving
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    _saving ? 'Saving...' : 'Save Note',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
