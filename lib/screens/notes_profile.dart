import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../db/db_service.dart';
import '../models.dart';
import 'tools.dart';

// ----------------------------------------------------------
// SYNCPACE THEME
// ----------------------------------------------------------

const Color _mint = Color(0xFFA8DCC5);
const Color _mintDark = Color(0xFF65B99A);
const Color _cream = Color(0xFFFFF9F0);
const Color _coral = Color(0xFFED806B);
const Color _darkText = Color(0xFF373936);
const Color _mutedText = Color(0xFF898B85);

// ==========================================================
// NOTES TAB
// ==========================================================

class NotesTab extends StatefulWidget {
  const NotesTab({super.key});

  @override
  State<NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends State<NotesTab> {
  late final Stream<List<Note>> _notesStream;
  final TextEditingController _searchController = TextEditingController();

  String _search = '';

  @override
  void initState() {
    super.initState();
    _notesStream = DbService.instance.watchNotes(appState.uid);

    _searchController.addListener(() {
      if (!mounted) return;
      setState(() {
        _search = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _deleteNote(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _cream,
        title: const Text('Delete Note?'),
        content: const Text(
          'Are you sure you want to delete this note?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _coral,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await DbService.instance.deleteNote(note.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Note deleted successfully.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete note: $e')),
        );
      }
    }
  }

  Future<void> _copyNote(Note note) async {
    final content = [
      if (note.title.trim().isNotEmpty) note.title.trim(),
      if (note.body.trim().isNotEmpty) note.body.trim(),
    ].join('\n\n');

    if (content.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: content));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Note copied. You can now paste and share it.'),
        ),
      );
    }
  }

  void _openNote({Note? note}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(note: note),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Note>>(
      stream: _notesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Could not load notes:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: _coral),
          );
        }

        final allNotes = [...?snapshot.data]
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

        final notes = allNotes.where((note) {
          return note.title.toLowerCase().contains(_search) ||
              note.body.toLowerCase().contains(_search);
        }).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
          children: [
            const Text(
              'My Notes',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                color: _darkText,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Your thoughts, ideas, and study reminders in one place.',
              style: TextStyle(
                color: _mutedText,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search your notes...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: _mintDark,
                ),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(
                        onPressed: _searchController.clear,
                        icon: const Icon(Icons.close),
                      )
                    : null,
                filled: true,
                fillColor: _cream,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'YOUR COLLECTION',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: _darkText,
                  ),
                ),
                Text(
                  '${allNotes.length} ${allNotes.length == 1 ? 'note' : 'notes'}',
                  style: const TextStyle(
                    color: _mutedText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (allNotes.isEmpty)
              _EmptyNotes(onCreate: () => _openNote())
            else if (notes.isEmpty)
              const Card(
                color: _cream,
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 38,
                        color: _mutedText,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No matching notes found.',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...notes.map(
                (note) => _NoteCard(
                  note: note,
                  onTap: () => _openNote(note: note),
                  onDelete: () => _deleteNote(note),
                  onCopy: () => _copyNote(note),
                ),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _coral,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: () => _openNote(),
                icon: const Icon(Icons.add),
                label: const Text('Create New Note'),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EmptyNotes extends StatelessWidget {
  const _EmptyNotes({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: _cream,
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          children: [
            const Icon(
              Icons.sticky_note_2_outlined,
              size: 52,
              color: _mintDark,
            ),
            const SizedBox(height: 12),
            const Text(
              'Your notebook is empty!',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: _darkText,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Start writing down your thoughts, ideas, and reminders.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _mutedText),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: onCreate,
              child: const Text('Write your first note'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.onTap,
    required this.onDelete,
    required this.onCopy,
  });

  final Note note;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: _cream,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 8, 13),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: _mint.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.sticky_note_2_outlined,
                  color: _mintDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.title.isEmpty ? 'Untitled note' : note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _darkText,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      note.body.isEmpty ? 'No content' : note.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Copy note',
                onPressed: onCopy,
                icon: const Icon(
                  Icons.copy_outlined,
                  color: _mintDark,
                ),
              ),
              IconButton(
                tooltip: 'Delete note',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline,
                  color: _coral,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================================
// NOTE EDITOR
// ==========================================================

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.note,
  });

  final Note? note;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;

  bool _saving = false;

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(
      text: widget.note?.title ?? '',
    );

    _bodyController = TextEditingController(
      text: widget.note?.body ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_bodyController.text.trim().isEmpty &&
        _titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a title or note content.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      await DbService.instance.saveNote(
        id: widget.note?.id,
        uid: appState.uid,
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Note saved successfully.'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save note: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.note != null;

    return Scaffold(
      backgroundColor: _mint,
      appBar: AppBar(
        backgroundColor: _mint,
        title: Text(
          isEditing ? 'Edit Note' : 'New Note',
          style: const TextStyle(
            color: _darkText,
            fontWeight: FontWeight.w800,
          ),
        ),
        iconTheme: const IconThemeData(color: _darkText),
        actions: [
          IconButton(
            tooltip: 'Save note',
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: _darkText,
            ),
            decoration: InputDecoration(
              labelText: 'Note title',
              hintText: 'Give your note a title',
              prefixIcon: const Icon(Icons.title),
              filled: true,
              fillColor: _cream,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _bodyController,
            textCapitalization: TextCapitalization.sentences,
            minLines: 13,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              labelText: 'Your thoughts',
              hintText: 'Start writing here...',
              alignLabelWithHint: true,
              filled: true,
              fillColor: _cream,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _coral,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving...' : 'Save Note'),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// PROFILE TAB
// ==========================================================

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  static const List<Color> colors = [
    Color(0xFF65B99A),
    Color(0xFF4F46E5),
    Color(0xFF0EA5E9),
    Color(0xFFF97316),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
  ];

  static const List<String> avatars = ['male', 'female'];

  late final TextEditingController _nameController;
  late Future<int> _documentCount;

  String _avatar = 'male';
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: appState.displayName,
    );

    _avatar = appState.avatar;
    _documentCount = DbService.instance.docCount();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _editProfile() async {
    _nameController.text = appState.displayName;
    _avatar = appState.avatar;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: _cream,
              title: const Text('Edit Profile'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Display name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Choose Avatar',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: avatars.map((avatar) {
                        final selected = _avatar == avatar;

                        return Padding(
                          padding: const EdgeInsets.all(8),
                          child: GestureDetector(
                            onTap: () {
                              setDialogState(() {
                                _avatar = avatar;
                              });
                            },
                            child: CircleAvatar(
                              radius: 30,
                              backgroundColor:
                                  selected ? _mintDark : Colors.grey.shade300,
                              child: Icon(
                                avatar == 'female' ? Icons.woman : Icons.man,
                                size: 34,
                                color: selected ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _coral,
                  ),
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != true) return;

    if (_nameController.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Display name cannot be empty.'),
          ),
        );
      }
      return;
    }

    setState(() => _saving = true);

    try {
      await appState.updateProfile(
        displayName: _nameController.text.trim(),
        avatar: _avatar,
      );

      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating profile: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _pickColor() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _cream,
          title: const Text('Accent Color'),
          content: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: colors.map((color) {
              final selected = appState.primary.toARGB32() == color.toARGB32();

              return GestureDetector(
                onTap: () async {
                  try {
                    await appState.setPrimary(color);

                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }

                    if (mounted) setState(() {});
                  } catch (e) {
                    if (dialogContext.mounted) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(
                          content: Text('Could not save color: $e'),
                        ),
                      );
                    }
                  }
                },
                child: CircleAvatar(
                  backgroundColor: color,
                  radius: 23,
                  child: selected
                      ? const Icon(Icons.check, color: Colors.white)
                      : null,
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Future<void> _editPreferences() async {
    final current = appState.preferences;

    final goalController = TextEditingController(
      text: current.studyGoalMinutes.toString(),
    );
    final focusController = TextEditingController(
      text: current.focusDuration.toString(),
    );
    final breakController = TextEditingController(
      text: current.breakDuration.toString(),
    );
    final longBreakController = TextEditingController(
      text: current.longBreakDuration.toString(),
    );

    bool darkMode = current.darkMode;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: _cream,
              title: const Text('Study Preferences'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Daily study goal (minutes)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: goalController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Example: 240',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Focus duration (minutes)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: focusController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Short break (minutes)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: breakController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Long break (minutes)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: longBreakController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Dark Mode',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Use the darker SyncPace appearance.',
                      ),
                      activeThumbColor: _mintDark,
                      value: darkMode,
                      onChanged: (value) {
                        setDialogState(() {
                          darkMode = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _coral,
                  ),
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Save Settings'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      final goal = int.tryParse(goalController.text.trim());
      final focus = int.tryParse(focusController.text.trim());
      final shortBreak = int.tryParse(breakController.text.trim());
      final longBreak = int.tryParse(longBreakController.text.trim());

      if (goal == null ||
          focus == null ||
          shortBreak == null ||
          longBreak == null ||
          goal < 1 ||
          goal > 1440 ||
          focus < 1 ||
          focus > 180 ||
          shortBreak < 1 ||
          shortBreak > 60 ||
          longBreak < 1 ||
          longBreak > 120) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Enter valid values. Goal: 1–1440, focus: 1–180, short break: 1–60, long break: 1–120.',
              ),
            ),
          );
        }
      } else {
        try {
          await appState.updatePreferences(
            studyGoalMinutes: goal,
            focusDuration: focus,
            breakDuration: shortBreak,
            longBreakDuration: longBreak,
            darkMode: darkMode,
          );

          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Preferences saved successfully.'),
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Could not save preferences: $e')),
            );
          }
        }
      }
    }

    goalController.dispose();
    focusController.dispose();
    breakController.dispose();
    longBreakController.dispose();
  }

  Future<void> _toggleDarkMode(bool value) async {
    try {
      await appState.updatePreferences(darkMode: value);
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not change theme: $e')),
        );
      }
    }
  }

  void _showTutorial() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _cream,
        title: const Text('Welcome to SyncPace!'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _TutorialItem(
                icon: Icons.home_outlined,
                title: 'Home',
                description:
                    'View your daily overview, tasks, and study progress.',
              ),
              _TutorialItem(
                icon: Icons.timer_outlined,
                title: 'Focus',
                description:
                    'Use the focus timer and take short or long breaks.',
              ),
              _TutorialItem(
                icon: Icons.insights_outlined,
                title: 'Progress',
                description: 'Review your completed tasks and study activity.',
              ),
              _TutorialItem(
                icon: Icons.sticky_note_2_outlined,
                title: 'Notes',
                description: 'Create, edit, search, and copy your study notes.',
              ),
              _TutorialItem(
                icon: Icons.person_outline,
                title: 'Profile',
                description:
                    'Manage your profile, study preferences, and app settings.',
              ),
              SizedBox(height: 12),
              Text(
                'Remember: productivity also means giving yourself time to rest.',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _mintDark,
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _coral,
            ),
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }

  void _openWellness() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const WellnessScreen(),
      ),
    );
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _cream,
        title: const Text('Log Out?'),
        content: const Text(
          'Are you sure you want to log out of your account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _coral,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await appState.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final preferences = appState.preferences;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
      children: [
        const Text(
          'My Profile',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            color: _darkText,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Manage your account and personal preferences.',
          style: TextStyle(
            color: _mutedText,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 22),
        Card(
          color: _cream,
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 43,
                  backgroundColor: _mint.withValues(alpha: 0.55),
                  child: Icon(
                    appState.avatar == 'female' ? Icons.woman : Icons.man,
                    size: 52,
                    color: _mintDark,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  appState.displayName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _darkText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '@${appState.username}',
                  style: const TextStyle(color: _mutedText),
                ),
                const SizedBox(height: 15),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _editProfile,
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(_saving ? 'Saving...' : 'Edit Profile'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'WELLNESS',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: _darkText,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          color: _cream,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFFFE3DC),
              child: Icon(Icons.favorite_outline, color: _coral),
            ),
            title: const Text(
              'Wellness Check-in',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Take a moment to check how you feel.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openWellness,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'STUDY PREFERENCES',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: _darkText,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          color: _cream,
          child: Column(
            children: [
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE5F2E9),
                  child: Icon(
                    Icons.flag_outlined,
                    color: _mintDark,
                  ),
                ),
                title: const Text(
                  'Daily Study Goal',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${preferences.studyGoalMinutes} minutes per day',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _editPreferences,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFE3DC),
                  child: Icon(
                    Icons.timer_outlined,
                    color: _coral,
                  ),
                ),
                title: const Text(
                  'Focus and Break Durations',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${preferences.focusDuration} min focus · '
                  '${preferences.breakDuration} min short break · '
                  '${preferences.longBreakDuration} min long break',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _editPreferences,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'APPEARANCE',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: _darkText,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          color: _cream,
          child: Column(
            children: [
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE5F2E9),
                  child: Icon(
                    Icons.palette_outlined,
                    color: _mintDark,
                  ),
                ),
                title: const Text(
                  'Accent Color',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Choose your preferred accent color.',
                ),
                trailing: CircleAvatar(
                  backgroundColor: appState.primary,
                  radius: 12,
                ),
                onTap: _pickColor,
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const CircleAvatar(
                  backgroundColor: Color(0xFFE7E5FA),
                  child: Icon(
                    Icons.dark_mode_outlined,
                    color: Color(0xFF7568B8),
                  ),
                ),
                title: const Text(
                  'Dark Mode',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Switch between light and dark appearance.',
                ),
                activeThumbColor: _mintDark,
                value: preferences.darkMode,
                onChanged: _toggleDarkMode,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'APP INFORMATION',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: _darkText,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          color: _cream,
          child: FutureBuilder<int>(
            future: _documentCount,
            builder: (context, snapshot) {
              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE7E5FA),
                  child: Icon(
                    Icons.storage_outlined,
                    color: Color(0xFF7568B8),
                  ),
                ),
                title: const Text(
                  'Couchbase Lite Database',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  snapshot.hasError
                      ? 'Could not count documents'
                      : snapshot.hasData
                          ? '${snapshot.data} documents stored on this device'
                          : 'Counting documents...',
                ),
                trailing: IconButton(
                  tooltip: 'Refresh document count',
                  icon: const Icon(Icons.refresh),
                  onPressed: () {
                    setState(() {
                      _documentCount = DbService.instance.docCount();
                    });
                  },
                ),
              );
            },
          ),
        ),
        Card(
          color: _cream,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFE5F2E9),
              child: Icon(
                Icons.menu_book_outlined,
                color: _mintDark,
              ),
            ),
            title: const Text(
              'SyncPace Tutorial',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Learn how to use the main app features.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showTutorial,
          ),
        ),
        const SizedBox(height: 18),
        Card(
          color: _cream,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFFFE3DC),
              child: Icon(Icons.logout, color: _coral),
            ),
            title: const Text(
              'Log Out',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: _coral,
              ),
            ),
            subtitle: const Text('Sign out of your SyncPace account.'),
            onTap: _logout,
          ),
        ),
        const SizedBox(height: 18),
        const Center(
          child: Text(
            'SyncPace · Find your balance.',
            style: TextStyle(
              color: _mutedText,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

// ==========================================================
// TUTORIAL ITEM
// ==========================================================

class _TutorialItem extends StatelessWidget {
  const _TutorialItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _mintDark, size: 25),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _darkText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    color: _mutedText,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
