# UniTask 2.1 — Step 2: Mint Calm design, SQLite and subjects

A calm university task manager. This step adds:

- the **Mint Calm** look (teal summary card with an animated progress ring,
  floating navigation bar, round add button, pastel subject colors),
- **SQLite storage**: tasks and subjects now survive closing the app,
- a **Subjects** tab (add with a color, delete with its tasks),
- **editing** a task by tapping it (title, subject, date, priority),
- a quick **language button** in the header (English, Bahasa Indonesia, Arabic).

## Run

```bash
flutter pub get      # new packages: sqflite, path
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

2. SQLite storage for subjects and tasks (replaces the in-memory repository).
3. Subjects screen, edit task, notes and attachments.
4. Reminders (local notifications) and the archive.
5. Calendar view, polish and release build.
