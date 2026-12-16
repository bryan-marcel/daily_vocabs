import 'dart:convert';
import 'dart:io';

const String wordsDir = 'assets/words';
const Set<String> validTypes = {'word', 'idiom', 'phrasalVerb'};
const Set<String> validLevels = {'A1', 'A2', 'B1', 'B2', 'C1', 'C2'};

void main() {
  final dir = Directory(wordsDir);
  if (!dir.existsSync()) {
    stderr.writeln(
      'Folder "$wordsDir" not found. Run this script from the project root.',
    );
    exit(2);
  }

  final files =
      dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  final errors = <String>[];
  final warnings = <String>[];
  final ids = <String, String>{};
  final words = <String, String>{};
  final counts = <String, int>{};
  final maxIdByPrefix = <String, int>{};
  final idWidthByPrefix = <String, int>{};
  var total = 0;

  for (final file in files) {
    final name = file.uri.pathSegments.last;

    dynamic data;
    try {
      data = jsonDecode(file.readAsStringSync());
    } catch (e) {
      errors.add('$name: invalid JSON ($e)');
      continue;
    }
    if (data is! List) {
      errors.add('$name: the root must be a JSON array [...]');
      continue;
    }

    for (var i = 0; i < data.length; i++) {
      total++;
      final entry = data[i];
      final where = '$name #${i + 1}';
      if (entry is! Map<String, dynamic>) {
        errors.add('$where: not a JSON object');
        continue;
      }

      String? str(String key) {
        final v = entry[key];
        return v is String && v.trim().isNotEmpty ? v.trim() : null;
      }

      final id = str('id');
      final word = str('word');
      final definition = str('definition');
      final label = '$where (${id ?? word ?? '?'})';

      if (id == null) errors.add('$label: missing "id"');
      if (word == null) errors.add('$label: missing "word"');
      if (definition == null) errors.add('$label: missing "definition"');

      final type = str('type') ?? 'word';
      if (!validTypes.contains(type)) {
        errors.add('$label: unknown type "$type"');
      }

      final level = str('level');
      if (level == null) {
        warnings.add('$label: missing "level"');
      } else if (!validLevels.contains(level)) {
        errors.add('$label: invalid level "$level"');
      }

      if (type == 'word') {
        if (str('ipaUs') == null) warnings.add('$label: missing "ipaUs"');
        if (str('ipaUk') == null) warnings.add('$label: missing "ipaUk"');
        if (str('partOfSpeech') == null) {
          warnings.add('$label: missing "partOfSpeech"');
        }
      }

      final rawExamples = entry['examples'];
      final examples = rawExamples is List
          ? rawExamples
                .whereType<String>()
                .where((s) => s.trim().isNotEmpty)
                .toList()
          : <String>[];
      if (examples.isEmpty) {
        errors.add('$label: needs at least 1 example');
      } else if (examples.length < 2) {
        warnings.add('$label: only 1 example');
      }

      if (id != null) {
        final previous = ids[id];
        if (previous != null) {
          errors.add('$label: duplicate id (also in $previous)');
        } else {
          ids[id] = label;
        }
        final m = RegExp(r'^([a-zA-Z_-]*?)(\d+)$').firstMatch(id);
        if (m != null) {
          final prefix = m.group(1)!;
          final n = int.parse(m.group(2)!);
          if (n > (maxIdByPrefix[prefix] ?? 0)) maxIdByPrefix[prefix] = n;
          idWidthByPrefix[prefix] = m.group(2)!.length;
        }
      }

      if (word != null) {
        final key = '$type|${word.toLowerCase()}';
        final previous = words[key];
        if (previous != null) {
          errors.add('$label: duplicate $type "$word" (also in $previous)');
        } else {
          words[key] = label;
        }

        if (examples.isNotEmpty && !examples.any(blankPattern(word).hasMatch)) {
          warnings.add(
            '$label: no example contains "$word" -> fill-in-the-blank disabled',
          );
        }
        if (definition != null &&
            type == 'word' &&
            RegExp(
              '\\b${RegExp.escape(word)}\\b',
              caseSensitive: false,
            ).hasMatch(definition)) {
          warnings.add('$label: the definition contains the word itself');
        }
      }

      final countKey = '$type ${level ?? '?'}';
      counts[countKey] = (counts[countKey] ?? 0) + 1;
    }
  }

  // ---------- Rapport --------------
  stdout.writeln('Files: ${files.length} · Entries: $total');
  stdout.writeln('');
  stdout.writeln('By type and level:');
  for (final key in counts.keys.toList()..sort()) {
    stdout.writeln(' ${key.padRight(14)} ${counts[key]}');
  }

  stdout.writeln('');
  stdout.writeln('Next free ids:');
  for (final prefix in maxIdByPrefix.keys.toList()..sort()) {
    final next = (maxIdByPrefix[prefix]! + 1).toString().padLeft(
      idWidthByPrefix[prefix] ?? 4,
      '0',
    );
    stdout.writeln(' $prefix$next');
  }

  if (warnings.isNotEmpty) {
    stdout.writeln('');
    stdout.writeln('${warnings.length} warning(s):');
    for (final w in warnings) {
      stdout.writeln('  - $w');
    }
  }

  if (errors.isNotEmpty) {
    stdout.writeln('');
    stdout.writeln('${errors.length} error(s):');
    for (final e in errors) {
      stdout.writeln('   -  $e');
    }
    exit(1);
  }

  stdout.writeln('');
  stdout.writeln('No errors.');
}

/// Même logique que la phrase à trous de l'app (formes conjuguées comprises).
RegExp blankPattern(String word) {
  final parts = word.trim().split(RegExp(r'\s+')).map(RegExp.escape).toList();
  parts[parts.length - 1] = '${parts.last}\\w*';
  return RegExp('\\b${parts.join(r'\s+')}\\b', caseSensitive: false);
}
