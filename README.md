# Daily Vocab

A Flutter app for learning English vocabulary a little every day.
Each day, the app unlocks **3 words and 1 idiom in the morning**, then **3 words and 1 idiom in the afternoon**.
Unlocked entries then come back for review through a **spaced repetition system (Leitner boxes)**.

## Features

- **Daily words**: two batches a day, at **6:00** and **13:00**, with a countdown while a batch is still locked.
- **Level selection** on first launch, which you can change later (the *Level* button at the top of the main screen):

  | Level        | Range   | CEFR levels used       |
  |--------------|---------|------------------------|
  | Beginner     | A2 – B1 | A1, A2, B1             |
  | Intermediate | B1 – B2 | B1, B2 (default)       |
  | Advanced     | B2 – C1 | B2, C1, C2             |
  | All levels   | A2 – C1 | all                    |

- **Detail page** for each entry: definition, IPA pronunciation (US and UK), examples and a usage note.
- **Text-to-speech** with `flutter_tts` (US and UK accents, normal or slow speed).
- **Varied exercises**, never the same type twice in a row:
  - word → meaning
  - meaning → word
  - listening (choose what you hear)
  - fill in the blank (conjugated forms are recognized)
  - dictation (type the word you hear)
- **Two session modes**:
  - *Practice*: 10 exercises, mostly on the 8 most recently unlocked entries.
  - *Review*: the entries due today (up to 20).
- **Spaced repetition**: 5 boxes, with intervals of 1, 3, 7, 14 and 30 days. A wrong answer sends the entry back to box 1.
- **Local notifications** scheduled for the next 14 days, one for each new batch.
- **Android home screen widget**: it shows the current batch and the number of reviews due today.
- **Background task** (`workmanager`, every 6 hours): it reschedules notifications and updates the widget, even when the app is closed.

## Tech stack

| Purpose                  | Package                         |
|--------------------------|---------------------------------|
| Local database           | `drift`, `drift_flutter`        |
| Preferences, daily picks | `shared_preferences`            |
| Notifications            | `flutter_local_notifications`, `timezone` |
| Text-to-speech           | `flutter_tts`                   |
| Home screen widget       | `home_widget`                   |
| Background tasks         | `workmanager`                   |

Dart SDK: `^3.14.2`.

## Getting started

Requirements: Flutter (stable channel) and an Android device or emulator.
Notifications, the widget and the background task are built for **Android**.

```bash
flutter pub get
flutter run
```

If you change the database schema (`lib/data/database.dart`), regenerate `database.g.dart`:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Project structure

```
lib/
├── main.dart                     # Entry point: services, notifications, background task
├── app_services.dart             # Creates and groups all services (UI and background task)
├── models/
│   ├── word.dart                 # Word / EntryType (word, idiom, phrasalVerb)
│   └── exercise.dart             # Exercise / ExerciseType
├── data/
│   ├── word_repository.dart      # Loads every JSON file in assets/words/
│   └── database.dart             # Drift tables: EntryProgress, ReviewLogs
├── services/
│   ├── daily_words_service.dart  # Daily pick of words and idioms
│   ├── progress_service.dart     # Leitner boxes, due reviews
│   ├── exercise_service.dart     # Builds exercise sessions
│   ├── settings_service.dart     # Learner level (LearnerLevel)
│   ├── notification_service.dart # Scheduled notifications
│   ├── widget_service.dart       # Data sent to the Android widget
│   └── tts_service.dart          # Text-to-speech
├── background/
│   └── background_tasks.dart     # Periodic workmanager task
├── screen/                       # Screens: today, exercises, word details
├── screens/level_screen.dart     # Level selection (onboarding and settings)
└── widgets/word_card.dart

assets/words/                     # Content: words and idioms in JSON
tool/check_words.dart             # Content checker
android/.../VocabWidgetProvider.kt  # Native widget rendering
```

### How the daily pick works

- Each day's pick is **deterministic** (seeded by the date) and saved in `shared_preferences`. The same day therefore shows the same words in the app, in notifications and in the widget.
- Picks for the next 14 days are prepared in advance for notifications and the widget.
- An entry that was already picked is not offered again until every entry of the level has been seen. Then a new cycle starts.
- If the chosen level does not have enough entries, the pick is made from all levels.
- After a level change, the picks for the following days are redone, and their words go back into the pool.

## Adding vocabulary

Every `.json` file in `assets/words/` is loaded automatically.
To add content, create a new file or extend an existing one.

Each file contains an array of entries:

```json
[
  {
    "id": "w0002",
    "type": "word",
    "word": "grateful",
    "partOfSpeech": "adjective",
    "level": "B1",
    "ipaUs": "/ˈɡreɪt.fəl/",
    "ipaUk": "/ˈɡreɪt.fəl/",
    "definition": "feeling or showing thanks to someone",
    "examples": [
      "I'm really grateful for your help.",
      "She was grateful to have a job close to home."
    ],
    "note": "Optional: a usage note."
  }
]
```

| Field | Required | Description |
| --- | --- | --- |
| `id` | yes | Unique id: `w0001` for a word, `i0001` for an idiom |
| `word` | yes | The word or phrase |
| `definition` | yes | Definition in English, without the word itself |
| `examples` | yes | At least 1 example, ideally 2, containing the word (otherwise no fill-in-the-blank) |
| `type` | no | `word` (default), `idiom` or `phrasalVerb` |
| `level` | recommended | `A1`, `A2`, `B1`, `B2`, `C1` or `C2` |
| `partOfSpeech` | recommended for words | `noun`, `verb`, `adjective`… |
| `ipaUs`, `ipaUk` | recommended for words | IPA pronunciation |
| `note` | no | Usage note shown on the detail page |

### Checking the content

Run the checker from the project root after each change:

```bash
dart run tool/check_words.dart
```

It reports:

- errors: invalid JSON, missing required field, duplicate `id` or word, unknown level;
- warnings: missing pronunciation, only one example, a definition that contains the word…

It also shows the number of entries by type and level, and the **next free `id`s**.
The script exits with code 1 if it finds an error.

Current content: 518 entries (362 words from A2 to C1 and 156 idioms from A2 to B2).

## Testing tips

A few commented-out lines in `lib/main.dart` help with manual testing:

- `services.progress.debugMakeAllDue()`: makes every entry due for review today.
- `runBackgroundRefreshOnce()`: runs the background task once, right away.

`NotificationService.showTestNow()` also shows a notification immediately.
