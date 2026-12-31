# NAIJA DAILY Architecture (Phase 1)
## Stack
Flutter+Dart (Android/iOS one codebase) • Supabase (Postgres, Auth, Storage, RLS) • OpenStreetMap • AdMob (later) • GitHub • Web admin (same Supabase, role-gated)
## Principles
- No invented prices. Empty state + "Community reported / Verified / Pending / Rejected / Expired" labels everywhere.
- Never compare different units: comparison grouped by product+unit+quantity.
- Anon key in app only; service_role never in frontend. RLS on every table.
- Low bandwidth: pagination, cached last-viewed (Hive), small images, offline queue for submissions.
## Modules
Phase1 PriceCheck only. Later: Jobs, Services (link Oracle OG Pro Connect), Marketplace, Budget (private, RLS owner-only), AI assistant (labelled AI vs verified).
## Languages
en/yo/ig/ha via flutter_localizations + ARB files; proper human-reviewed translations, settings switcher.
## Data flow
Submit price → status=pending → admin approve→verified / community threshold→community_reported → expiry job marks >14d expired. Reports flag abuse; audit_logs record admin actions.
## Free tools
Supabase free, GitHub free, FlutLab/Zapp/Codespaces, OpenStreetMap, Firebase Crashlytics free (optional).
