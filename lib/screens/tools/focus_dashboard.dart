part of 'tools.dart';

class FocusTimerScreen extends StatefulWidget {
  const FocusTimerScreen({super.key});

  @override
  State<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends State<FocusTimerScreen> {
  Timer? _timer;
  DateTime? _endTime;

  String _mode = 'Focus';
  int _selectedMinutes = 25;
  int _remainingSeconds = 25 * 60;

  bool _running = false;
  bool _saving = false;

  final Map<String, int> _durations = {
    'Focus': 25,
    'Short Break': 5,
    'Long Break': 15,
  };

  @override
  void initState() {
    super.initState();
    appState.addListener(_handleNotificationPreferencesChanged);
  }

  void _handleNotificationPreferencesChanged() {
    if (!_running) return;

    final endTime = _endTime;
    if (endTime == null) return;

    final preferences = appState.preferences;

    if (preferences.notificationsEnabled &&
        preferences.focusNotificationsEnabled) {
      unawaited(
        NotificationService.instance.scheduleTimerCompletion(
          endTime: endTime,
          mode: _mode,
        ),
      );
    } else {
      unawaited(
        NotificationService.instance.cancelFocusCompletion(),
      );
    }
  }

  Color get _modeColor {
    final scheme = Theme.of(context).colorScheme;

    switch (_mode) {
      case 'Short Break':
        return context.syncAccent;
      case 'Long Break':
        return scheme.tertiary;
      default:
        return context.syncAccent;
    }
  }

  Color get _panelColor => context.syncCard;

  Color get _nestedPanelColor => context.syncTint;

  Color get _primaryText => context.syncInk;

  BoxDecoration _panelDecoration(Color color) => BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.syncLine),
      );

  String get _timeText {
    final hours = _remainingSeconds ~/ 3600;
    final minutes = (_remainingSeconds % 3600) ~/ 60;
    final seconds = _remainingSeconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }

    final totalMinutes = _remainingSeconds ~/ 60;

    return '${totalMinutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _selectMode(String mode) {
    if (_saving) return;

    _timer?.cancel();
    _endTime = null;
    unawaited(NotificationService.instance.cancelFocusCompletion());

    final minutes = _durations[mode] ?? 25;

    setState(() {
      _mode = mode;
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
      _running = false;
    });
  }

  void _selectMinutes(int minutes) {
    if (_saving) return;

    _timer?.cancel();
    _endTime = null;
    unawaited(NotificationService.instance.cancelFocusCompletion());

    setState(() {
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
      _running = false;
    });
  }

  Future<void> _setCustomDuration() async {
    if (_running || _saving) return;

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        String hoursInput = (_selectedMinutes ~/ 60).toString();
        String minutesInput = (_selectedMinutes % 60).toString();
        String? validationMessage;

        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Custom duration'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: hoursInput,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          maxLength: 1,
                          decoration: const InputDecoration(
                            labelText: 'Hours',
                            suffixText: 'hr',
                            counterText: '',
                          ),
                          onChanged: (value) {
                            hoursInput = value;
                            if (validationMessage != null) {
                              setDialogState(
                                () => validationMessage = null,
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: TextFormField(
                          initialValue: minutesInput,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          maxLength: 2,
                          decoration: const InputDecoration(
                            labelText: 'Minutes',
                            suffixText: 'min',
                            counterText: '',
                          ),
                          onChanged: (value) {
                            minutesInput = value;
                            if (validationMessage != null) {
                              setDialogState(
                                () => validationMessage = null,
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  if (validationMessage != null) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        validationMessage!,
                        style: TextStyle(
                          color: Theme.of(dialogContext).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Maximum duration: 3 hours.',
                    style: TextStyle(
                      color: Theme.of(
                        dialogContext,
                      ).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final hours = int.tryParse(hoursInput.trim());
                    final minutes = int.tryParse(minutesInput.trim());

                    if (hours == null ||
                        minutes == null ||
                        hours < 0 ||
                        hours > 3 ||
                        minutes < 0 ||
                        minutes > 59) {
                      setDialogState(() {
                        validationMessage = 'Enter valid hours and minutes.';
                      });
                      return;
                    }

                    final totalMinutes = hours * 60 + minutes;

                    if (totalMinutes < 1 || totalMinutes > 180) {
                      setDialogState(() {
                        validationMessage =
                            'Duration must be between 1 minute and 3 hours.';
                      });
                      return;
                    }

                    Navigator.of(dialogContext).pop(totalMinutes);
                  },
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || result == null) return;

    _selectMinutes(result);
  }

  void _start() {
    if (_running || _remainingSeconds <= 0 || _saving) return;

    _endTime = DateTime.now().add(
      Duration(seconds: _remainingSeconds),
    );

    unawaited(
      NotificationService.instance.scheduleTimerCompletion(
        endTime: _endTime!,
        mode: _mode,
      ),
    );

    setState(() => _running = true);

    _timer?.cancel();

    // Recalculate from the target time instead of subtracting one
    // second per tick. This helps reduce countdown drift.
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        final endTime = _endTime;
        if (endTime == null) return;

        final secondsLeft = endTime.difference(DateTime.now()).inSeconds;

        if (secondsLeft <= 0) {
          timer.cancel();
          _endTime = null;

          setState(() {
            _remainingSeconds = 0;
            _running = false;
          });

          _completeSession();
          return;
        }

        if (_remainingSeconds != secondsLeft) {
          setState(() {
            _remainingSeconds = secondsLeft;
          });
        }
      },
    );
  }

  void _pause() {
    if (!_running) return;

    final endTime = _endTime;

    _timer?.cancel();
    _endTime = null;
    unawaited(NotificationService.instance.cancelFocusCompletion());

    final secondsLeft = endTime == null
        ? _remainingSeconds
        : endTime.difference(DateTime.now()).inSeconds;

    setState(() {
      _remainingSeconds = secondsLeft.clamp(0, _selectedMinutes * 60);
      _running = false;
    });

    if (_remainingSeconds == 0) {
      _completeSession();
    }
  }

  void _reset() {
    _timer?.cancel();
    _endTime = null;
    unawaited(NotificationService.instance.cancelFocusCompletion());

    setState(() {
      _remainingSeconds = _selectedMinutes * 60;
      _running = false;
    });
  }

  Future<void> _completeSession() async {
    if (_mode != 'Focus' || _saving) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$_mode completed. Great job!'),
          ),
        );
      }
      return;
    }

    setState(() => _saving = true);

    try {
      await DbService.instance.saveFocusLog(
        uid: appState.uid,
        minutes: _selectedMinutes,
        sessionType: 'focus',
        completed: true,
      );

      try {
        await DbService.instance.saveNotification(
          uid: appState.uid,
          title: 'Focus session completed',
          body: 'You completed $_selectedMinutes minutes of focused study.',
          category: 'focus',
        );
      } catch (_) {
        // Keep a saved focus log even if its inbox entry cannot be saved.
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Focus session completed and saved!'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save focus session: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    appState.removeListener(_handleNotificationPreferencesChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalSeconds = _selectedMinutes * 60;
    final progress = totalSeconds == 0
        ? 0.0
        : (1 - _remainingSeconds / totalSeconds).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('Focus Timer'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // TIMER MODES
          Container(
            decoration: _panelDecoration(_panelColor),
            padding: const EdgeInsets.all(12),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: _durations.keys.map((mode) {
                return ChoiceChip(
                  label: Text(mode),
                  selected: _mode == mode,
                  selectedColor: context.syncTint,
                  labelStyle: TextStyle(
                    color: _mode == mode ? context.syncInk : context.syncSubtle,
                    fontWeight:
                        _mode == mode ? FontWeight.w700 : FontWeight.w500,
                  ),
                  side: BorderSide(color: context.syncLine),
                  onSelected: _saving ? null : (_) => _selectMode(mode),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 24),

          // COUNTDOWN
          Center(
            child: SizedBox(
              width: 255,
              height: 255,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 13,
                      backgroundColor:
                          context.syncAccent.withValues(alpha: 0.22),
                      valueColor: AlwaysStoppedAnimation<Color>(_modeColor),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _mode.toUpperCase(),
                        style: TextStyle(
                          color: _modeColor,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _timeText,
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: context.syncInk,
                        ),
                      ),
                      Text(
                        _saving
                            ? 'Saving session...'
                            : _running
                                ? 'Stay focused'
                                : _remainingSeconds == 0
                                    ? 'Session complete'
                                    : 'Ready when you are',
                        style: TextStyle(
                          color: context.syncSubtle,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // DURATION PRESETS
          Text(
            'Choose duration',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _primaryText,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [15, 25, 45, 60].map((minutes) {
              final selected = _selectedMinutes == minutes;
              return ChoiceChip(
                label: Text('$minutes min'),
                selected: selected,
                selectedColor: context.syncTint,
                labelStyle: TextStyle(
                  color: selected ? context.syncInk : context.syncSubtle,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                side: BorderSide(color: context.syncLine),
                onSelected: _saving ? null : (_) => _selectMinutes(minutes),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              onPressed: _running || _saving ? null : _setCustomDuration,
              icon: const Icon(Icons.tune),
              label: const Text('Custom duration'),
            ),
          ),
          const SizedBox(height: 18),

          // TIMER CONTROLS
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: _saving ? null : (_running ? _pause : _start),
                  icon: Icon(
                    _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(_running ? 'Pause' : 'Start'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _reset,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reset'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // REST REMINDER
          Container(
            decoration: _panelDecoration(_nestedPanelColor),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.favorite_outline,
                  color: context.syncAccent,
                  size: 25,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Rest is productive too. Take breaks whenever you need them.',
                    style: TextStyle(color: _primaryText, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'A little progress each day adds up.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.syncSubtle,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// WELLNESS CHECK-IN
// ==========================================================
