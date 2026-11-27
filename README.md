# UniTask 2.2 — Archive and deadline reminders

A calm university task manager. Version 2.2 adds two features that the research
proposal promises:

- the **archive**: swipe a finished task toward the start of the screen (or tap
  "Archive all" in the Done section) to move it to the **Archive** filter;
  swipe it the same way there to bring it back. Archived tasks no longer count
  in the progress card,
- **deadline reminders**: a notification before a task is due. Switch it on or
  off and choose 1 day, 3 hours, 1 hour or 15 minutes before in Settings.
  Finished, archived, deleted or edited tasks update their reminder by
  themselves,

and keeps everything from version 2.1:

- the **Mint Calm** look (teal summary card with an animated progress ring,
  floating navigation bar, round add button, pastel subject colors),
- **SQLite storage**: tasks and subjects now survive closing the app,
- a **Subjects** tab (add with a color, delete with its tasks),
- **editing** a task by tapping it (title, subject, date, priority),
- a quick **language button** in the header (English, Bahasa Indonesia, Arabic).

## Run

```bash
flutter pub get      # new packages: flutter_local_notifications, timezone, flutter_timezone
flutter analyze
flutter test
flutter run
```

Note: the app starts empty on purpose. Add your subjects first (Subjects tab,
or "New subject" inside the task sheet), then your tasks.

## Structure

```
lib/
  main.dart                      start-up
  app/                           MaterialApp, theme/locale wiring, scopes
  core/
    l10n/                        en / id / ar strings + AppLocalizations
    theme/                       AppPalette (all colors) + AppTheme
    utils/                       bidi helpers
  features/
    reminders/ domain (when to remind) · data (Android notifications) ·
               application (keeps reminders in step with the tasks)
    settings/  domain · data · application · presentation
    tasks/     domain · data · application · presentation (+ widgets)
  shell/                         floating navigation bar
test/                            unit + widget tests (RTL, language, theme)
```

Each feature follows the same four layers:
`domain` (plain models) → `data` (repositories) → `application` (controllers) →
`presentation` (screens and widgets). Screens never touch storage; swapping the
in-memory repository for SQLite later changes nothing above the `data` layer.

## How language switching works

1. `SettingsController` holds the chosen language (or `null` = follow phone).
2. `UniTaskApp` listens to it with `ListenableBuilder` and rebuilds
   `MaterialApp(locale: …)`.
3. Flutter derives the text direction from the locale, so the whole tree
   mirrors at once. Nothing restarts and no screen state is lost.
4. The choice is saved with `shared_preferences` right after the UI switches.

## RTL rules used in every widget

- Use `EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`
  and `TextAlign.start` — never `left` / `right`.
- Use `Icons.arrow_back` (it mirrors by itself); do not flip non-directional
  icons such as a check mark.
- Wrap user-typed text with `bidiIsolate()` when it sits inside a sentence.
- Never set `letterSpacing`: it breaks the joining of Arabic letters.
- Arabic gets a slightly taller line height (`AppTheme(tallText: true)`).

## Colors

All colors live in `core/theme/app_palette.dart` and are read with
`context.palette`. Widgets never hard-code a color.

## Next steps

1. Notes and attachments on a task.
2. Calendar view, polish and release build.

## How reminders work

1. `ReminderPlanner` (pure Dart, unit tested) decides the time: the chosen lead
   time, or a shorter one when the deadline is close; nothing when it is past.
2. `ReminderCoordinator` listens to the tasks and the settings. After any
   change it works out which reminders should exist and only schedules or
   cancels the ones that differ. No screen has to remember notifications.
3. `NotificationService` talks to Android through `flutter_local_notifications`.
   It uses *inexact* scheduling, which needs no special alarm permission (a
   reminder can arrive a few minutes late). On Android 13 and later the app
   asks for the notification permission the first time.
4. The database is now version 2 (new `archived` column). Existing data is kept
   by a migration.
