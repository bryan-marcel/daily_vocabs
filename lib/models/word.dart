enum EntryType { word, idiom, phrasalVerb }

EntryType _parseType(String? raw) => switch (raw) {
  'idiom' => EntryType.idiom,
  'phrasalVerb' => EntryType.phrasalVerb,
  _ => EntryType.word,
};

class Word {
  final String id;
  final EntryType type;
  final String word;
  final String partOfSpeech;
  final String level;
  final String? ipaUs;
  final String? ipaUk;
  final String definition;
  final List<String> examples;
  final String? note;

  const Word({
    required this.id,
    required this.type,
    required this.word,
    required this.partOfSpeech,
    required this.level,
    required this.ipaUs,
    required this.ipaUk,
    required this.definition,
    required this.examples,
    this.note,
  });

  bool get isIdiom => type == EntryType.idiom;

  factory Word.fromJson(Map<String, dynamic> json) {
    final label = json['id'] ?? json['word'] ?? '?';

    String req(String key) {
      final v = json[key];
      if (v is String && v.trim().isNotEmpty) return v;
      throw FormatException(
        'Entry "$label": field "$key" is missing or not a string (got: $v)',
      );
    }

    String? opt(String key) {
      final v = json[key];
      return v is String && v.trim().isNotEmpty ? v : null;
    }

    final type = _parseType(opt('type'));
    final rawExamples = json['examples'];

    return Word(
      id: req('id'),
      type: type,
      word: req('word'),
      partOfSpeech:
          opt('partOfSpeech') ?? (type == EntryType.idiom ? 'idiom' : ''),
      level: opt('level') ?? '—',
      ipaUs: opt('ipaUs'),
      ipaUk: opt('ipaUk'),
      definition: req('definition'),
      examples: rawExamples is List
          ? rawExamples.whereType<String>().toList()
          : const [],
      note: opt('note'),
    );
  }
}
