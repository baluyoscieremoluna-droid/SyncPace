part of 'shell.dart';

// ==========================================================
// PLANNER TAB
// ==========================================================

class TasksTab extends StatefulWidget {
  const TasksTab({super.key});

  @override
  State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  late final Stream<List<Task>> _tasks =
      DbService.instance.watchTasks(appState.uid);

  String _search = '';

  bool _matchesSearch(Task task) {
    final query = _search.trim().toLowerCase();

    if (query.isEmpty) return true;

    return task.title.toLowerCase().contains(query) ||
        task.subject.toLowerCase().contains(query) ||
        task.description.toLowerCase().contains(query);
  }

  void _openLibrary() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NotesTab(),
      ),
    );
  }

  void _openAutoAdjust(List<Task> tasks) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _AutoAdjustScreen(
          tasks: tasks,
          dailyLimitMinutes: appState.dailyStudyLimitMinutes,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtle = context.syncSubtle;

    return StreamBuilder<List<Task>>(
      stream: _tasks,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorState(
            context,
            'Unable to load planner tasks.',
            snapshot.error.toString(),
          );
        }

        final allTasks = snapshot.data ?? [];
        final activeTasks = allTasks
            .where((task) => task.archivedAt == null && task.deletedAt == null)
            .toList();

        final completed = activeTasks.where((task) => task.done).length;
        final pending = activeTasks.length - completed;

        final filtered = activeTasks.where(_matchesSearch).toList()
          ..sort((a, b) {
            if (a.pinned != b.pinned) {
              return a.pinned ? -1 : 1;
            }

            final dateCompare = a.dueDate.compareTo(b.dueDate);
            if (dateCompare != 0) return dateCompare;

            return _sortTasks(a, b);
          });

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          children: [
            // HEADER
            Row(
              children: [
                PopupMenuButton<String>(
                  tooltip: 'Task management',
                  icon: Icon(
                    Icons.folder_open_rounded,
                    color: context.syncInk,
                  ),
                  onSelected: (destination) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _PlannerTaskCollectionScreen(
                          collection: destination,
                        ),
                      ),
                    );
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'Completed',
                      child: Text('Completed'),
                    ),
                    PopupMenuItem(
                      value: 'Archived',
                      child: Text('Archived'),
                    ),
                    PopupMenuItem(
                      value: 'Deleted',
                      child: Text('Deleted'),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                Text(
                  'Planner',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: context.syncInk,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              'Organize your responsibilities and study materials.',
              style: TextStyle(color: subtle),
            ),
            const SizedBox(height: 18),
            // MY LIBRARY SHORTCUT
            _LibraryShortcut(onTap: _openLibrary),
            const SizedBox(height: 12),
            _AutoAdjustShortcut(
              onTap: () => _openAutoAdjust(activeTasks),
            ),
            const SizedBox(height: 20),

            // SEARCH
            TextField(
              onChanged: (value) {
                setState(() => _search = value);
              },
              decoration: InputDecoration(
                hintText: 'Search tasks, subjects...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          setState(() => _search = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
                filled: true,
                fillColor: context.syncCard2,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(
                    color: context.syncLine,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(
                    color: context.syncAccent,
                    width: 1.4,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            const SizedBox(height: 22),

            // ALL TASKS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'All Tasks',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: context.syncInk,
                  ),
                ),
                Text(
                  '${filtered.length} ${filtered.length == 1 ? 'task' : 'tasks'}',
                  style: TextStyle(
                    fontSize: 11,
                    color: subtle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (filtered.isEmpty)
              _emptyPlanner(context)
            else
              ...filtered.map(
                (task) => TaskTile(
                  task: task,
                  showDate: true,
                ),
              ),

            const SizedBox(height: 18),

            // ADD TASK
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => showTaskSheet(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add New Task'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _emptyPlanner(BuildContext context) {
    final hasSearch = _search.trim().isNotEmpty;

    return _PlannerMessageCard(
      icon: Icons.assignment_outlined,
      title: hasSearch ? 'No matching tasks' : 'No tasks yet',
      message: hasSearch
          ? 'Try another search term.'
          : 'Add a task to start organizing your schedule.',
    );
  }
}

// ==========================================================
// MY LIBRARY SHORTCUT
// ==========================================================

class _LibraryShortcut extends StatelessWidget {
  const _LibraryShortcut({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.syncCard,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: context.syncLine),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: context.syncTint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.library_books_rounded,
                  color: context.syncAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Library',
                      style: TextStyle(
                        color: context.syncInk,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Notes, reviewers and study materials',
                      style: TextStyle(
                        color: context.syncSubtle,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: context.syncSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================================
// PLANNER EMPTY / MESSAGE CARD
// ==========================================================

class _PlannerMessageCard extends StatelessWidget {
  const _PlannerMessageCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: context.syncCard,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(
              icon,
              size: 34,
              color: context.syncAccent,
            ),
            const SizedBox(height: 9),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: context.syncInk,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.syncSubtle,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================================
// SHARED ERROR STATE
// ==========================================================

Widget _errorState(
  BuildContext context,
  String message,
  String details,
) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            color: Theme.of(context).colorScheme.error,
            size: 42,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: context.syncInk,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            details,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.syncSubtle,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}

// ==========================================================
// PLANNER TASK COLLECTIONS
// ==========================================================

class _PlannerTaskCollectionScreen extends StatefulWidget {
  const _PlannerTaskCollectionScreen({
    required this.collection,
  });

  final String collection;

  @override
  State<_PlannerTaskCollectionScreen> createState() =>
      _PlannerTaskCollectionScreenState();
}

class _PlannerTaskCollectionScreenState
    extends State<_PlannerTaskCollectionScreen> {
  late final Stream<List<Task>> _tasks =
      DbService.instance.watchTasks(appState.uid);

  @override
  void initState() {
    super.initState();

    if (widget.collection == 'Deleted') {
      _cleanupExpiredTasks();
    }
  }

  Future<void> _cleanupExpiredTasks() async {
    try {
      await DbService.instance.cleanupExpiredDeletedTasks(appState.uid);
    } catch (error) {
      debugPrint('Could not clean up expired Planner tasks: $error');
    }
  }

  List<Task> _selectTasks(List<Task> tasks) {
    return tasks.where((task) {
      switch (widget.collection) {
        case 'Completed':
          return task.done && task.archivedAt == null && task.deletedAt == null;
        case 'Archived':
          return task.archivedAt != null && task.deletedAt == null;
        case 'Deleted':
          return task.deletedAt != null;
        default:
          return false;
      }
    }).toList()
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
  }

  Future<void> _restoreTask(Task task) async {
    try {
      if (widget.collection == 'Archived') {
        await DbService.instance.restoreArchivedTask(
          uid: appState.uid,
          taskId: task.id,
        );
      } else {
        await DbService.instance.restoreDeletedTask(
          uid: appState.uid,
          taskId: task.id,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task restored to Planner.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not restore task: $error')),
      );
    }
  }

  Future<bool> _confirmPermanentDelete(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Permanently delete task?'),
        content: Text(
          '"${task.title}" will be permanently deleted and cannot be restored.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );

    return confirmed ?? false;
  }

  Future<void> _permanentlyDelete(Task task) async {
    if (!await _confirmPermanentDelete(task)) return;

    try {
      await DbService.instance.permanentlyDeleteTask(
        uid: appState.uid,
        taskId: task.id,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task permanently deleted.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete task: $error')),
      );
    }
  }

  Future<void> _emptyDeletedTasks() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Empty Recently Deleted?'),
        content: const Text(
          'All tasks in Recently Deleted will be permanently deleted. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Empty'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await DbService.instance.emptyDeletedTasks(appState.uid);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recently Deleted is now empty.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not empty Recently Deleted: $error')),
      );
    }
  }

  Widget _taskCard(Task task) {
    if (widget.collection == 'Completed') {
      return TaskTile(task: task, showDate: true);
    }

    final isDeleted = widget.collection == 'Deleted';

    return Card(
      color: context.syncCard,
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              task.title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: context.syncInk,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              [
                if (task.subject.isNotEmpty) task.subject,
                prettyDate(task.dueDate),
              ].join(' Â· '),
              style: TextStyle(
                fontSize: 12,
                color: context.syncSubtle,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _restoreTask(task),
                  icon: const Icon(Icons.restore_rounded, size: 17),
                  label: const Text('Restore'),
                ),
                if (isDeleted)
                  TextButton.icon(
                    onPressed: () => _permanentlyDelete(task),
                    icon: const Icon(Icons.delete_forever_outlined, size: 17),
                    label: const Text('Delete permanently'),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                  )
                else
                  TextButton.icon(
                    onPressed: () async {
                      try {
                        await DbService.instance.deleteTask(uid: appState.uid, id: task.id);
                      } catch (error) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Could not move task: $error'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.delete_outline, size: 17),
                    label: const Text('Move to Deleted'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDeleted = widget.collection == 'Deleted';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.collection),
        actions: [
          if (isDeleted)
            IconButton(
              tooltip: 'Empty Recently Deleted',
              onPressed: _emptyDeletedTasks,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: StreamBuilder<List<Task>>(
        stream: _tasks,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _errorState(
              context,
              'Unable to load ${widget.collection.toLowerCase()} tasks.',
              snapshot.error.toString(),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final tasks = _selectTasks(snapshot.data ?? []);

          if (tasks.isEmpty) {
            final message = switch (widget.collection) {
              'Completed' => 'Completed tasks will appear here.',
              'Archived' => 'Tasks you archive will appear here.',
              _ => 'Deleted tasks will remain here for up to 30 days.',
            };

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: _PlannerMessageCard(
                  icon: isDeleted
                      ? Icons.delete_outline_rounded
                      : widget.collection == 'Archived'
                          ? Icons.archive_outlined
                          : Icons.check_circle_outline_rounded,
                  title: 'No ${widget.collection.toLowerCase()} tasks',
                  message: message,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              if (isDeleted)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Deleted tasks are automatically removed after 30 days.',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.syncSubtle,
                    ),
                  ),
                ),
              ...tasks.map(_taskCard),
            ],
          );
        },
      ),
    );
  }
}
