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
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final level = await widget.services.settings.getLevel();
    final schedule = await widget.services.settings.getSchedule();
    if (!mounted) return;
    setState(() {
      _level = level;
      _schedule = schedule;
    });
  }

  Future<void> _openLevel() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LevelScreen(services: widget.services)),
    );
    _load();
  }

  Future<void> _pickTime({required bool morning}) async {
    final schedule = _schedule;
    if (schedule == null || _saving) return;

    final current = morning
        ? schedule.morningMinutes
        : schedule.afternoonMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: morning ? 'Morning words' : 'Afternoon words',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;

    final minutes = picked.hour * 60 + picked.minute;
    final updated = morning
        ? schedule.copyWith(morningMinutes: minutes)
        : schedule.copyWith(afternoonMinutes: minutes);

    if (updated.sameAs(schedule)) return;
    if (!updated.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Afternoon words must come at least 1 hour after morning words',
          ),
        ),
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Schedule updated. Notifications have been rescheduled'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final level = _level;
    final schedule = _schedule;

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
      body: level == null || schedule == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                _sectionHeader(context, 'Learning'),
                ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: const Text('Level'),
                  subtitle: Text('${level.label} · ${level.range}'),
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
                  onTap: _saving ? null : () => _pickTime(morning: true),
                ),
                ListTile(
                  leading: const Icon(Icons.wb_twilight_outlined),
                  title: const Text('Afternoon words'),
                  subtitle: const Text('3 words + 1 idiom'),
                  trailing: Text(
                    DailySchedule.format(schedule.afternoonMinutes),
                    style: theme.textTheme.titleMedium,
                  ),
                  onTap: _saving ? null : () => _pickTime(morning: false),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Text(
                    'Notifications and the home screen widget follow this times.',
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
