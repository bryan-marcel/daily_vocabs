import 'package:daily_vocab/data/word_repository.dart';
import 'package:daily_vocab/screen/today_screen.dart';
import 'package:daily_vocab/services/daily_words_service.dart';
import 'package:daily_vocab/services/tts_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = WordRepository();
  runApp(VocabApp(dailyService: DailyWordsService(repo), tts: TtsService()));
}

class VocabApp extends StatelessWidget {
  final DailyWordsService dailyService;
  final TtsService tts;

  const VocabApp({super.key, required this.dailyService, required this.tts});

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    return MaterialApp(
      title: 'Daily Vocab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: TodayScreen(dailyService: dailyService, tts: tts),
    );
  }
}
