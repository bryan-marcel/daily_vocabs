import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/word.dart';

class WordRepository {
  List<Word>? _cache;

  Future<List<Word>> getAll() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/words.json');
    final list = jsonDecode(raw) as List;
    _cache = [for (var i = 0; i < list.length; i++) _parse(list[i], i)];
    return _cache!;
  }

  Word _parse(Object? entry, int index) {
    try {
      return Word.fromJson(entry as Map<String, dynamic>);
    } catch (e) {
      throw FormatException('words.json, entry #${index + 1}: $e');
    }
  }
}
