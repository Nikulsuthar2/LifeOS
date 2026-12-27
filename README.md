# LifeOS

A calm, **local-first** personal operating system built with Flutter. LifeOS brings daily execution, long-term goal planning, knowledge management, and health tracking together in one unified SQLite-backed workspace—with zero cloud lock-in.

---

## Screenshots

| Today (Timeline) | Today (15-Min Grid) | Plan |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01_today.png" width="240" alt="Today Timeline" /> | <img src="docs/screenshots/02_today_grid.png" width="240" alt="Today 15-Min Grid" /> | <img src="docs/screenshots/03_plan.png" width="240" alt="Plan" /> |

| Knowledge Hub | Health | Quick Capture |
| :---: | :---: | :---: |
| <img src="docs/screenshots/04_hub.png" width="240" alt="Knowledge Hub" /> | <img src="docs/screenshots/05_health.png" width="240" alt="Health" /> | <img src="docs/screenshots/06_capture.png" width="240" alt="Quick Capture" /> |

---

## Core Features

### 1. Today — Daily Execution
- **Chronological Timeline:** Merges 24-hour routine blocks, scheduled tasks (with start/end time ranges), anytime tasks, and daily habits into Night, Morning, Afternoon, and Evening sections.
- **15-Minute Schedule Grid:** Full-width day grid with 15m/30m/1h lines, color-tinted routine bands, long-press drag-to-reschedule, and bottom-handle drag-to-resize duration.
- **Now / Next Spotlight:** Highlights the active routine block or next upcoming item alongside one-tap hydration and sleep logging.
- **Eisenhower Filter:** Filter Today's timeline by `Q1 Do`, `Q2 Plan`, `Q3 Delegate`, or `Q4 Drop`.

### 2. Plan — Goals, Projects & Roadmaps
- **Hierarchical Goals:** Track Goals → Milestones → Projects, Roadmaps, and Tasks from one view, with completion progress synced across the app.
- **Project Feature Backlogs:** Manage project deliverables across `Upcoming`, `In Progress`, and `Done` tabs, sorted by priority (`Urgent → High → Medium → Low`), with **Bulk Paste Import** (`Title;Priority(U|H|M|L);State(U|P|D)`).
- **Learning Roadmaps:** Organize stages and topics, reorder stages/topics, mark topics complete in one tap, and track study minutes.

### 3. Hub — 3-Zone Knowledge & Vault
- **Zones:** `00 Inbox` (weekly reset triage), `01 Active`, `02 Waiting`, `03 Vault` (books, bucket list, watchlist), and `Notes & Journal`.
- **Energy Mode Filter:** Switch between `Deep Focus` and `Light Recharge`.
- **Local Cover Images:** Attach local gallery images directly to books, games, and bucket list items.
- **Optional Seasons:** 2–4 week focus windows when enabled.

### 4. Health & Trackers
- **Daily & Weekly Health:** Hydration tracker, sleep logs, vitals/BMI, workouts, meals, and supplements.
- **Habits:** 3-state daily tracking (`Done`, `Pending`, `Fail`), streaks, and monthly calendar analysis.
- **Focus & Pomodoro:** Timer linked to tasks/roadmap topics with weekly focus trend charts.
- **24-Hour Routine & Eisenhower Matrix:** Dedicated full-screen views accessible from the app drawer.

### 5. Local-First Privacy & AI Export
- **100% Offline SQLite Storage:** All data stays on your device.
- **Full JSON Backup & Restore** plus **Selective Export for AI** (pick `Today`, `7 Days`, or `All Time` and choose specific modules to copy as clean JSON to your clipboard).

---

## Tech Stack
- **Framework:** Flutter (Dart `^3.13.5`)
- **State Management:** `flutter_riverpod`
- **Local Storage:** `sqflite` (SQLite with versioned schema migrations)
- **Charts & UI:** `fl_chart`, Material 3 with custom shadcn/iOS design tokens (`lib/core/theme/`)
- **Media:** `image_picker`, `path_provider`

---

## Getting Started

### Prerequisites
- Flutter SDK (`3.x` / Dart `^3.13.5`)
- Android Studio / Xcode / platform build tools

### Run Locally
```bash
git clone https://github.com/Nikulsuthar2/LifeOS.git
cd LifeOS
flutter pub get
flutter run
```

### Run Tests & Analyzer
```bash
flutter analyze
flutter test
```

### Build Release APK
```bash
flutter build apk --release
```
The release APK will be generated at:
`build/app/outputs/flutter-apk/app-release.apk`

---

## License
Distributed under the MIT License. See [LICENSE](LICENSE) for details.
