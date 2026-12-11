import 'package:flutter_tts/flutter_tts.dart';

enum Accent { us, uk }

class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;

  Future<void> _init() async {
    if (_initialized) return;
    await _tts.awaitSpeakCompletion(true);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _initialized = true;
  }

  String _locale(Accent accent) => accent == Accent.us ? 'en-US' : 'en-GB';

  Future<bool> isAccentAvailable(Accent accent) async {
    final result = await _tts.isLanguageAvailable(_locale(accent));
    return result == true;
  }

  Future<void> speak(
    String text, {
    Accent accent = Accent.us,
    bool slow = false,
  }) async {
    await _init();
    await _tts.stop();
    await _tts.setLanguage(_locale(accent));
    await _tts.setSpeechRate(slow ? 0.25 : 0.45);
    await _tts.speak(text);
  }

  Future<void> stop() => _tts.stop();
}
