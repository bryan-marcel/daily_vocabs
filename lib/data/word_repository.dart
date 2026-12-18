import 'dart:convert';

import 'package:daily_vocab/models/word.dart';
import 'package:flutter/services.dart';

class WordRepository {
  static const String wordsFolder = 'assets/words/';

  Map<String, Word>? _byId;

  List<Word>? _cache;

  Future<Word?> byId(String id) async {
    _byId ??= {for (final w in await getAll()) w.id: w};
    return _byId![id];
  }

  Future<List<Word>> getAll() async {
    if (_cache != null) return _cache!;

    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final files =
        manifest
            .listAssets()
            .where((p) => p.startsWith(wordsFolder) && p.endsWith('.json'))
            .toList()
          ..sort();
    if (files.isEmpty) {
      throw StateError('No word files found in $wordsFolder');
    }

    final result = <Word>[];
    for (final path in files) {
      final list = jsonDecode(await rootBundle.loadString(path)) as List;
      for (var i = 0; i < list.length; i++) {
        result.add(_parse(list[i], path, i));
      }
    }
    _cache = result;
    return result;
  }

  Word _parse(Object? entry, String path, int index) {
    try {
      return Word.fromJson(entry as Map<String, dynamic>);
    } catch (e) {
      throw FormatException('$path, entry #${index + 1}: $e');
    }
  }
}
