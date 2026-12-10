import 'package:material_ui/material_ui.dart';
import '../../ui/sync_ui.dart';
import '../../app_state.dart';
import '../../db/db_service.dart';
import '../../models.dart';

// ----------------------------------------------------------
// SYNCPACE WELLNESS DASHBOARD
// ----------------------------------------------------------

const Color _wellnessCoral = Color(0xFFED806B);

const List<Map<String, String>> _wellnessMoods = [
  {'emoji': '😄', 'label': 'Great'},
  {'emoji': '🙂', 'label': 'Good'},
  {'emoji': '😐', 'label': 'Okay'},
  {'emoji': '😟', 'label': 'Low'},
  {'emoji': '😢', 'label': 'Awful'},
];

class WellnessScreen extends StatefulWidget {
  const WellnessScreen({super.key});

  @override
  State<WellnessScreen> createState() => _WellnessScreenState();
}

class _WellnessScreenState extends State<WellnessScreen> {
  String _mood = '🙂';
  double _stress = 5;
  final TextEditingController _note = TextEditingController();

  bool _saving = false;
  String? _deletingId;

  Color get _background => Theme.of(context).scaffoldBackgroundColor;

  Color get _surface => context.syncCard;

  Color get _nestedSurface => context.syncTint;

  Color get _primaryText => context.syncInk;

  Color get _secondaryText => context.syncSubtle;

  Color get _border => context.syncLine;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String _moodLabel(String emoji) {
    for (final mood in _wellnessMoods) {
      if (mood['emoji'] == emoji) {
        return mood['label']!;
      }
    }
    return 'Unknown';
  }

  Color _stressColor(int stress) {
    final scheme = Theme.of(context).colorScheme;

    if (stress <= 3) return context.syncAccent;
    if (stress <= 6) return scheme.tertiary;
    return scheme.error;
  }

  String _stressLabel(int stress) {
    if (stress <= 3) return 'Low stress';
    if (stress <= 6) return 'Moderate stress';
    return 'High stress';
  }

  String _formatDate(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);
    final recordDay = DateTime(date.year, date.month, date.day);

    final difference = today.difference(recordDay).inDays;

    final time = TimeOfDay.fromDateTime(date).format(context);

    if (difference == 0) {
      return 'Today • $time';
    }

    if (difference == 1) {
      return 'Yesterday • $time';
    }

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

    return '${months[date.month - 1]} ${date.day}, ${date.year} • $time';
  }

  Future<void> _saveCheckIn() async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      await DbService.instance.saveCheckIn(
        uid: appState.uid,
        mood: _mood,
        stress: _stress.round(),
        note: _note.text.trim(),
      );

      if (!mounted) return;

      _note.clear();

      setState(() {
        _mood = '🙂';
        _stress = 5;
        _saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your wellness check-in has been saved!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save check-in: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteCheckIn(CheckIn record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface,
        title: Text(
          'Delete check-in?',
          style: TextStyle(color: _primaryText),
        ),
        content: Text(
          'This wellness record will be permanently deleted.',
          style: TextStyle(color: _secondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: _wellnessCoral),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deletingId = record.id);

    try {
      await DbService.instance.deleteCheckIn(uid: appState.uid, id: record.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wellness check-in deleted.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete check-in: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _deletingId = null);
      }
    }
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _border),
    );
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: _primaryText,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: _secondaryText,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMoodSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'How are you feeling today?',
            subtitle: 'Choose the mood that best describes you.',
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 9,
            runSpacing: 10,
            children: _wellnessMoods.map((mood) {
              final emoji = mood['emoji']!;
              final label = mood['label']!;
              final selected = _mood == emoji;

              return ChoiceChip(
                selected: selected,
                showCheckmark: false,
                avatar: Text(
                  emoji,
                  style: const TextStyle(fontSize: 19),
                ),
                label: Text(label),
                labelStyle: TextStyle(
                  color: selected ? context.syncInk : context.syncSubtle,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                selectedColor: context.syncTint,
                backgroundColor: context.syncCard,
                side: BorderSide(
                  color: selected ? context.syncAccent : context.syncLine,
                ),
                onSelected: (_) {
                  setState(() => _mood = emoji);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStressSelector() {
    final stress = _stress.round();
    final stressColor = _stressColor(stress);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Stress level',
            subtitle: 'How stressed have you been feeling?',
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  _stressLabel(stress),
                  style: TextStyle(
                    color: _primaryText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: stressColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$stress / 10',
                  style: TextStyle(
                    color: stressColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          Slider(
            value: _stress,
            min: 1,
            max: 10,
            divisions: 9,
            activeColor: stressColor,
            inactiveColor: _border,
            label: stress.toString(),
            onChanged: (value) {
              setState(() => _stress = value);
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1 • Relaxed',
                style: TextStyle(
                  color: _secondaryText,
                  fontSize: 11,
                ),
              ),
              Text(
                '10 • Very stressed',
                style: TextStyle(
                  color: _secondaryText,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNoteField() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Personal reflection',
            subtitle: 'Write down anything on your mind.',
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _note,
            maxLines: 4,
            maxLength: 500,
            style: TextStyle(color: _primaryText),
            decoration: InputDecoration(
              hintText: 'What happened today? How are you feeling?',
              hintStyle: TextStyle(
                color: _secondaryText,
                fontSize: 13,
              ),
              filled: true,
              fillColor: _nestedSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: _border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: _border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: context.syncAccent,
                  width: 1.5,
                ),
              ),
              counterStyle: TextStyle(color: _secondaryText),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistory() {
    return StreamBuilder<List<CheckIn>>(
      stream: DbService.instance.watchCheckIns(appState.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(18),
            decoration: _cardDecoration(),
            child: Text(
              'Unable to load wellness history.',
              style: TextStyle(color: _secondaryText),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: CircularProgressIndicator(
                color: context.syncAccent,
              ),
            ),
          );
        }

        final records = [...?snapshot.data]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        if (records.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: _cardDecoration(),
            child: Column(
              children: [
                const Text('🌱', style: TextStyle(fontSize: 34)),
                const SizedBox(height: 10),
                Text(
                  'No check-ins yet',
                  style: TextStyle(
                    color: _primaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Your wellness records will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          children: records.map((record) {
            final stressColor = _stressColor(record.stress);

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(15),
              decoration: _cardDecoration(),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _nestedSurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      record.mood,
                      style: const TextStyle(fontSize: 23),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _moodLabel(record.mood),
                          style: TextStyle(
                            color: _primaryText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _formatDate(record.createdAt),
                          style: TextStyle(
                            color: _secondaryText,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: stressColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Stress: ${record.stress}/10',
                            style: TextStyle(
                              color: stressColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (record.note.trim().isNotEmpty) ...[
                          const SizedBox(height: 9),
                          Text(
                            record.note,
                            style: TextStyle(
                              color: _secondaryText,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete check-in',
                    onPressed: _deletingId == record.id
                        ? null
                        : () => _deleteCheckIn(record),
                    icon: _deletingId == record.id
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
                            Icons.delete_outline_rounded,
                            color: Theme.of(context).colorScheme.error,
                            size: 21,
                          ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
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
          'Wellness Check-in',
          style: TextStyle(
            color: _primaryText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFA8DCC5),
                      Color(0xFFC5E9D8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Take a moment for yourself 🌿',
                      style: TextStyle(
                        color: Color(0xFF244638),
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Your well-being matters just as much as your productivity. Check in with yourself today.',
                      style: TextStyle(
                        color: Color(0xFF365C4B),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _buildMoodSelector(),
              const SizedBox(height: 14),
              _buildStressSelector(),
              const SizedBox(height: 14),
              _buildNoteField(),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _saving ? null : _saveCheckIn,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    disabledBackgroundColor:
                        Theme.of(context).colorScheme.primary.withValues(
                              alpha: 0.5,
                            ),
                    disabledForegroundColor:
                        Theme.of(context).colorScheme.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: _saving
                      ? SizedBox(
                          width: 21,
                          height: 21,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        )
                      : const Text(
                          'Save Wellness Check-in',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 28),
              _sectionTitle(
                'Previous Check-ins',
                subtitle: 'Keep track of how you have been feeling.',
              ),
              const SizedBox(height: 14),
              _buildHistory(),
            ],
          ),
        ),
      ),
    );
  }
}
