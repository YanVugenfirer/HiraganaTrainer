# Hiragana Trainer

A SwiftUI iPhone app that teaches the 46 basic hiragana: letter shapes, stroke order, writing practice, recognition drills, example words, and a daily challenge with streaks and rewards.

## Build and run

1. Open `HiraganaTrainer.xcodeproj` in Xcode 15 or later.
2. Pick an iPhone simulator and press Run (Cmd+R).
3. To run on your own iPhone: select the HiraganaTrainer target, open Signing & Capabilities, choose your Team, and change the bundle identifier from `com.example.HiraganaTrainer` to one of your own.

Requirements: iOS 17 or later, iPhone, portrait. No third-party packages.

**This project was written without access to Xcode or a Swift compiler, so it has not been compiled or run.** Expect to fix a small number of compile errors on first build, and to tune things on a device (see "Things to tune").

## What is in the app

| Tab | Screens |
|---|---|
| Path | Lessons in gojūon order, next lesson card, daily challenge entry, streak / weekly goal / level chips |
| Kana chart | Pick any letters or whole rows to drill; bars show mastery per letter |
| Drill | "Weakest first" and "Everything I know" drills |
| Progress | Weekly goal, mastery bar, row seals, personal bests, word album, reset |

Pushed screens: letter (stroke order, animated demo, audio, example words), writing drill, recognition drill with summary, daily challenge, word album.

## Rules implemented

- **Mastery:** new (seen once), learning (3 correct answers), mastered (6 correct answers across 3 different days). A wrong answer pulls a mastered kana back to learning.
- **Row seal:** earned when every kana in a lesson has been started.
- **Writing drill:** 5 repetitions per kana; the grey guide is hidden on repetitions 4 and 5. Each stroke is checked for position, size and direction and scored 0-100.
- **Speed round level:** from the number of kana known. Level 1: 10 kana, level 2 (10 known): 20, level 3 (20 known): 30 with word reading, level 4 (30 known): 40, level 5 (all 46): 50. Always 60 seconds; a missed kana comes back until answered correctly.
- **Stamps and streak:** finishing the speed round in time earns the day's stamp. One missed day per calendar week is bridged by a streak freeze.
- **Reward:** a 7-day streak unlocks a fine-grid practice paper (toggle in Progress).
- **Word album:** a word is collected the first time it is read correctly in a drill. Words only appear once all their kana are known or selected.
- **Weekly goal:** practice days per week, adjustable 1-7 in Progress.

Progress is stored in UserDefaults under `hiragana.progress.v1`.

## Files

| File | Purpose |
|---|---|
| `HiraganaTrainerApp.swift` | App entry, tabs, navigation routes |
| `Theme.swift` | Colours, button styles, seal view |
| `KanaData.swift` | Kana chart, lessons, word list, pronunciation hints, look-alike pairs |
| `Strokes.swift` | Stroke data loading, stroke drawing, handwriting matcher, speech |
| `strokes.json` | Stroke order for 46 kana (see below) |
| `ProgressStore.swift` | Saved progress and all gamification rules |
| `Quiz.swift` | Question building and drill session logic |
| `PathView`, `ChartView`, `LetterView`, `TraceView`, `QuizView`, `DailyView`, `ProgressScreen` | Screens |

## Stroke data

`strokes.json` maps each kana to its strokes, in writing order. Each stroke is a flat list `[x0, y0, x1, y1, ...]` of points in a 100 x 100 box, in writing direction. The strokes were drawn by hand over a reference font, so the order and direction follow the standard, but the shapes are approximations. For production, replace them with a proper source such as KanjiVG (CC BY-SA 3.0), converted to the same format.

## Things to tune on a device

- Handwriting tolerance: `StrokeMatcher.evaluate` in `Strokes.swift` (the `forward < 15` threshold and the score formula).
- Speed round timing: `QuizConfig.speedSeconds` and the per-answer delay in `QuizSession.pick`.
- Audio uses the system Japanese voice; the simulator may need the voice downloaded.

## Not included

- Voiced marks (が, ぱ ...) and combined sounds (きゃ ...). The design's lessons 11 and 12 are not in this build.
- The Klee One handwriting font from the design; the app uses the system Japanese font.
