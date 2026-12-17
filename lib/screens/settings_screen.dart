import 'package:daily_vocab/app_services.dart';
import 'package:daily_vocab/screens/level_screen.dart';
import 'package:daily_vocab/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

class SettingsScreen extends StatefulWidget {
  final AppServices services;

  const SettingsScreen({super.key, required this.services});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  LearnerLevel? _level;
  DailySchedule? _schedule;
  ReminderSettings? _reminder;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final level = await widget.services.settings.getLevel();
    final schedule = await widget.services.settings.getSchedule();
    final reminder = await widget.services.settings.getReminder();
    if (!mounted) return;
    setState(() {
      _level = level;
      _schedule = schedule;
      _reminder = reminder;
    });
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<int?> _showTime(int currentMinutes, String helpText) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: currentMinutes ~/ 60,
        minute: currentMinutes % 60,
      ),
      helpText: helpText,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    return picked == null ? null : picked.hour * 60 + picked.minute;
  }

  // ---------- Niveau ----------

  Future<void> _openLevel() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LevelScreen(services: widget.services)),
    );
    _load();
  }

  // ---------- Heures des mots ----------

  Future<void> _pickWordsTime({required bool morning}) async {
    final schedule = _schedule;
    final reminder = _reminder;
    if (schedule == null || reminder == null || _saving) return;

    final current = morning
        ? schedule.morningMinutes
        : schedule.afternoonMinutes;
    final minutes = await _showTime(
      current,
      morning ? 'Morning words' : 'Afternoon words',
    );
    if (minutes == null || !mounted) return;

    final updated = morning
        ? schedule.copyWith(morningMinutes: minutes)
        : schedule.copyWith(afternoonMinutes: minutes);
    if (updated.sameAs(schedule)) return;

    if (!updated.isValid) {
      _snack('Afternoon words must come at least 1 hour after morning words.');
      return;
    }
    if (reminder.enabled && updated.afternoonMinutes >= reminder.minutes) {
      _snack(
        'Afternoon words must come before your evening reminder (${DailySchedule.format(reminder.minutes)}).',
      );
      return;
    }

    setState(() {
      _saving = true;
      _schedule = updated;
    });
    try {
      await widget.services.applyScheduleChange(updated);
    } catch (e) {
      debugPrint('Schedule change failed: $e');
    }
    if (!mounted) return;
    setState(() => _saving = false);
    _snack('Schedule updated. Notifications have been rescheduled.');
  }

  // ---------- Rappel du soir ----------

  Future<void> _applyReminder(ReminderSettings updated, String message) async {
    setState(() {
      _saving = true;
      _reminder = updated;
    });
    try {
      await widget.services.applyReminderChange(updated);
    } catch (e) {
      debugPrint('Reminder change failed: $e');
    }
    if (!mounted) return;
    setState(() => _saving = false);
    _snack(message);
  }

  Future<void> _toggleReminder(bool enabled) async {
    final reminder = _reminder;
    final schedule = _schedule;
    if (reminder == null || schedule == null || _saving) return;

    if (enabled && reminder.minutes <= schedule.afternoonMinutes) {
      _snack(
        'Choose a reminder time after your afternoon words (${DailySchedule.format(schedule.afternoonMinutes)}).',
      );
      return;
    }
    await _applyReminder(
      reminder.copyWith(enabled: enabled),
      enabled ? 'Evening reminder turned on.' : 'Evening reminder turned off.',
    );
  }

  Future<void> _pickReminderTime() async {
    final reminder = _reminder;
    final schedule = _schedule;
    if (reminder == null || schedule == null || _saving) return;

    final minutes = await _showTime(reminder.minutes, 'Evening reminder');
    if (minutes == null || !mounted || minutes == reminder.minutes) return;

    if (minutes <= schedule.afternoonMinutes) {
      _snack(
        'The reminder must come after your afternoon words (${DailySchedule.format(schedule.afternoonMinutes)}).',
      );
      return;
    }
    await _applyReminder(
      reminder.copyWith(minutes: minutes),
      'Reminder set for ${DailySchedule.format(minutes)}.',
    );
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final level = _level;
    final schedule = _schedule;
    final reminder = _reminder;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        bottom: _saving
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: level == null || schedule == null || reminder == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                _sectionHeader(context, 'Learning'),
                ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: const Text('Level'),
                  subtitle: Text('${level.label}  ·  ${level.range}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _saving ? null : _openLevel,
                ),
                const Divider(),
                _sectionHeader(context, 'Daily schedule'),
                ListTile(
                  leading: const Icon(Icons.wb_sunny_outlined),
                  title: const Text('Morning words'),
                  subtitle: const Text('3 words + 1 idiom'),
                  trailing: Text(
                    DailySchedule.format(schedule.morningMinutes),
                    style: theme.textTheme.titleMedium,
                  ),
                  onTap: _saving ? null : () => _pickWordsTime(morning: true),
                ),
                ListTile(
                  leading: const Icon(Icons.wb_twilight_outlined),
                  title: const Text('Afternoon words'),
                  subtitle: const Text('3 words + 1 idiom'),
                  trailing: Text(
                    DailySchedule.format(schedule.afternoonMinutes),
                    style: theme.textTheme.titleMedium,
                  ),
                  onTap: _saving ? null : () => _pickWordsTime(morning: false),
                ),
                const Divider(),
                _sectionHeader(context, 'Reminder'),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Evening reminder'),
                  subtitle: const Text("Only if you haven't studied that day"),
                  value: reminder.enabled,
                  onChanged: _saving ? null : _toggleReminder,
                ),
                ListTile(
                  enabled: reminder.enabled && !_saving,
                  leading: const Icon(Icons.schedule),
                  title: const Text('Reminder time'),
                  trailing: Text(
                    DailySchedule.format(reminder.minutes),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: reminder.enabled
                          ? null
                          : theme.colorScheme.onSurface.withValues(alpha: 0.38),
                    ),
                  ),
                  onTap: _pickReminderTime,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Text(
                    'Notifications and the home screen widget follow these times.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
