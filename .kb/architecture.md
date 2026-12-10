# Preface

The intended architecture of the application, with pointers to the records and documents for what exists today.

IMPORTANT: Read the `.kb/agents.md` file.

# Concepts

## Application

- Linux Flutter desktop app: `lib/main.dart` initializes the window, Riverpod `ProviderScope`, and system-aware Yaru theme. `TimerPage` coordinates a single responsive screen, keyboard shortcuts, and participant/timer transitions.
- `lib/widgets/people_section.dart` manages the participant list UI; `lib/widgets/timer_section.dart` switches between the pre-start XKCD comic (`lib/comic.dart`), optional CI dashboard (`lib/screens/dashboard_screen.dart`), countdown controls, and completion celebration. `lib/widgets/session_info.dart` shows the expected session length and duration settings.

## State and integrations

- `lib/providers/participants_provider.dart` owns participant order and current speaker; `lib/services/participant_service.dart` persists names in `shared_preferences` and reads plain-text email-address lists through Flutter's built-in clipboard API. Names can be added, removed, reordered, or shuffled.
- `lib/providers/timer_provider.dart` owns the countdown controller, running state, and per-person duration (120 seconds by default, persisted in `shared_preferences`). `lib/widgets/circular_timer.dart` wraps `circular_countdown_timer` and reports ticks/completion; `TimerPage` advances speakers and resets or restarts the timer.
- `lib/services/config_service.dart` reads `~/.config/standup-timer/workflows.yaml` and creates GitHub Actions or Jenkins implementations of `CiProvider` (`lib/services/ci_provider.dart`). `lib/providers/workflows_provider.dart` fetches their latest `CiRun` results on demand and every 60 seconds for the dashboard. See `README.md` for the configuration format and Snap-specific path.

## Pointers

- `test/` covers widgets, providers, and services; `pubspec.yaml` lists runtime dependencies; `linux/` and `snap/` contain desktop and packaging integration. See `.kb/development.md` for build and contribution workflows.
