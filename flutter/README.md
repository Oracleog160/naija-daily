# NAIJA DAILY — Flutter app

One codebase for Android/iOS. Screens: splash, onboarding, auth, home,
explore (PriceCheck), submit price, saved, profile, jobs, services,
marketplace, budget (private), AI assistant (labelled, not yet connected),
settings (EN/Yorùbá/Igbo/Hausa + dark mode) and an admin moderation queue.

## Layout

- `lib/main.dart` — app entry, theme/locale wiring and all screens
- `lib/models/` — data models mirroring `../supabase/schema.sql`
- `lib/repositories/` — the only place that queries Supabase
- `lib/services/` — auth, preferences, AI boundary
- `lib/i18n/app_strings.dart` — EN/YO/IG/HA strings (draft translations,
  human review required before launch)
- `lib/core/` — build config (`--dart-define`) and brand theme

## Run

First create the backend: see `../supabase/README.md` (phone-friendly).

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
```

Only the anon/publishable key goes in the app — never `service_role`.
Without the defines the app still runs and shows honest empty states;
it never invents prices, jobs or listings.

No laptop? Open this folder in FlutLab, Zapp.run or GitHub Codespaces
and add the same two `--dart-define` values in the run settings.
