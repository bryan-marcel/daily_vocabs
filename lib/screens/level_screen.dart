import 'package:daily_vocab/app_services.dart';
import 'package:daily_vocab/screen/today_screen.dart';
import 'package:daily_vocab/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

class LevelScreen extends StatefulWidget {
  final AppServices services;
  final bool isOnboarding;

  const LevelScreen({
    super.key,
    required this.services,
    this.isOnboarding = false,
  });

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  LearnerLevel? _selected;
  LearnerLevel? _initial;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    widget.services.settings.getLevelOrNull().then((level) {
      if (!mounted) return;
      setState(() {
        _initial = level;
        _selected = level ?? SettingsService.defaultLevel;
      });
    });
  }

  bool get _canSave =>
      _selected != null &&
      !_saving &&
      (widget.isOnboarding || _selected != _initial);

  Future<void> _save() async {
    final level = _selected;
    if (level == null) return;
    setState(() => _saving = true);

    try {
      // Nouvel utilisateur : on refait aussi le tirage d'aujourd'hui au bon niveau.
      final includeToday =
          widget.isOnboarding && await widget.services.isNewLearner();
      await widget.services.applyLevelChange(level, includeToday: includeToday);
    } catch (e) {
      debugPrint('Level change failed: $e');
    }

    if (!mounted) return;
    setState(() => _saving = false);

    if (widget.isOnboarding) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => TodayScreen(services: widget.services),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Level updated. Your new words will match it from tomorrow.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: widget.isOnboarding
          ? null
          : AppBar(title: const Text('Your level')),
      body: SafeArea(
        child: _selected == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (widget.isOnboarding) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Welcome! 👋',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    'What is your English level?',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'We will choose your daily words and idioms for this level. You can change it at any time.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (final level in LearnerLevel.values) ...[
                    _option(context, level),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _canSave ? _save : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.isOnboarding ? 'Start learning' : 'Save'),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _option(BuildContext context, LearnerLevel level) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = _selected == level;

    return Card(
      elevation: 0,
      color: selected
          ? scheme.primaryContainer
          : scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? scheme.primary : Colors.transparent,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(
          '${level.label}  ·  ${level.range}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(level.description),
        ),
        trailing: Icon(
          selected ? Icons.check_circle : Icons.circle_outlined,
          color: selected ? scheme.primary : scheme.outline,
        ),
        onTap: _saving ? null : () => setState(() => _selected = level),
      ),
    );
  }
}
