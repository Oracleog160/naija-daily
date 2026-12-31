# NAIJA DAILY – Nigeria's Everyday Problem Solver
**One App. Everyday Solutions.** Owner: ORACLE OG PROCONNECT HUB

Phase 1 MVP: **NAIJA PRICECHECK** – market price comparison with verification.
No fake prices: database starts empty; prices appear only from community submissions (labelled) or admin-verified reports.

## Deliverables in this folder
- `docs/ARCHITECTURE.md` – architecture, roadmap, free tools, setup
- `flutter/` – Flutter project scaffold (pubspec, lib/ structure, screens)
- `supabase/schema.sql` – PostgreSQL schema + Row Level Security + seed states/products/markets structure (no prices)
- `web-prototype/index.html` – working phone-friendly PriceCheck prototype (open in browser; localStorage demo data layer mirroring Supabase model)

## First setup step (phone-friendly)
1. Create free Supabase project at supabase.com (no card for free tier).
2. SQL Editor → paste `supabase/schema.sql` → Run.
3. Create free GitHub repo `naija-daily`, upload this folder.
4. Flutter: use FlutLab / Zapp.run / GitHub Codespaces in browser, or Android Studio later. `flutter pub get`, set Supabase URL + anon key via `--dart-define` (never service_role key in app).
5. Test web prototype first: open `web-prototype/index.html`.

Paid/ID later: Google Play ($25 one-time), Apple Developer ($99/yr), AdMob account. Not needed for Phase 1 testing.
