# NAIJA DAILY — Architecture

**Product:** NAIJA DAILY — *One App. Everyday Solutions.*
**Owner:** ORACLE OG PROCONNECT HUB
**Phase 1 module:** NAIJA PRICECHECK (market price comparison with verification)

> **Honesty rule used in every document in this folder**
> - ✅ **Implemented** — present in the files today and checkable.
> - 🟡 **Partial** — started, but not complete or not connected.
> - ⏳ **Planned** — designed here, not built yet.
> - 🔑 **Needs owner account/keys** — cannot work until the owner creates the account and supplies the keys through the proper secure place.
> - 💳 **Paid / ID** — needs payment and/or identity verification by the owner.
>
> Nothing in these docs claims a live backend, a store listing, users, prices, or revenue that does not exist yet.

---

## 1. What exists today (checked against the files)

| Part | Status | Reality |
|---|---|---|
| Web prototype (`index.html`, identical copy in `web-prototype/index.html`) | ✅ Implemented (prototype) | One self-contained HTML file. Phone-friendly screens: splash, onboarding, sign-in form, home, explore/compare, market directory, submit price, saved, profile, notifications, settings, admin, help/privacy/terms. Data is stored **only in the browser on that device** (`localStorage`). It does **not** talk to Supabase yet. |
| Product/market lists in the prototype | ✅ Implemented (starter lists) | 18 products (Rice, Beans, Garri, Yam, Tomatoes, Pepper, Onions, Palm Oil, Groundnut Oil, Eggs, Chicken, Fish, Bread, Sugar, Flour, Semovita, Milk, Salt), 15 named markets, and all 36 states + FCT in the dropdowns. **No prices are pre-loaded** — the price list starts empty. |
| Language switcher in the prototype | 🟡 Partial | English / Yorùbá / Igbo / Hausa selector exists, but it currently translates only the bottom navigation and the home headline. Full translation is ⏳ planned. |
| Jobs / Services / Budget tiles | ⏳ Planned | Tapping them shows a "coming soon" message. PriceCheck is the only working module. |
| Flutter app (`flutter/`) | 🟡 Partial (shell only) | `pubspec.yaml` + one `lib/main.dart`: app theme, Supabase initialisation code reading `SUPABASE_URL` / `SUPABASE_ANON_KEY` from `--dart-define`, and a 5-tab bottom bar (Home, Explore, Submit, Saved, Profile) with a placeholder home message. The tabs do not yet switch to real screens. There are **no `android/` or `ios/` folders yet**, so it cannot be built into an installable app until the platform folders are generated (see `DEPLOYMENT.md`). |
| Supabase schema (`supabase/schema.sql`) | 🟡 Partial (written, not applied) | Tables, one enum, state/category seed rows, and Row Level Security (RLS) policies for 3 tables. It has **not** been run against a real Supabase project in this workspace, and no Supabase project keys are present in the folder. 🔑 |
| Vercel config (`vercel.json`) | ✅ Implemented (minimal) | Only `{"cleanUrls": true}`. No deployment has been made from this docs task. |
| AdMob | ⏳ Planned | No ads SDK, no ad unit IDs, no AdMob account wired. See `ADMOB_REVENUE.md`. |
| Automated tests | ⏳ Planned | `flutter_test` is listed as a dev dependency, but there is no `test/` folder and no test files yet. See `TESTING.md`. |

### Known prototype limitations (fix before public launch — see `TESTING.md` §8)
1. **Pending prices are visible** in "Latest" and Compare (only `rejected` is hidden). The production rule is: public sees only `community_reported` and `verified`.
2. **The demo Admin screen is open to anyone** on that device — anyone can tap Verify/Reject. Production admin must be role-gated in Supabase.
3. **Sign-in is a local form only.** It saves name / email-or-phone / state on the device; the password is checked for length but **not stored and not verified** against any server. It is not real authentication.
4. **Compare filters by product + unit and sorts by price-per-quantity**, but does not group by identical quantity. Production rule (§5) is stricter.
5. Settings other than language (preferred state, alerts) show "saved" but are not persisted; notifications are a welcome card plus verified-price cards generated locally.
6. "Delete my local data" clears **all** `localStorage` for the site on that device — correct for a demo, but production deletion must be account-based (see `SECURITY_PRIVACY.md`).

---

## 2. Target architecture (what Phase 1 is being built toward)

```
┌─────────────────────────────┐   ┌──────────────────────────────┐
│  Flutter app (Android/iOS)  │   │  Web app (Vercel-hosted)     │
│  one Dart codebase          │   │  starts as the prototype,    │
│  ⏳ screens to build         │   │  then wired to Supabase ⏳   │
└──────────────┬──────────────┘   └───────────────┬──────────────┘
               │  HTTPS, anon/publishable key only │
               ▼                                   ▼
┌───────────────────────────────────────────────────────────────┐
│  Supabase 🔑 (owner creates project; keys not in this repo)   │
│  • Postgres database (schema in supabase/schema.sql)          │
│  • Auth (email/phone sign-in, password reset)                 │
│  • Row Level Security on EVERY table (target — see §7)        │
│  • Storage (product/market images, later)                     │
│  • Scheduled job: expire old prices (⏳ to add)                │
│  • Edge Function for account deletion (⏳ to add)              │
└───────────────────────────────────────────────────────────────┘
               ▲
               │  admin role only (never the service_role key in an app)
┌──────────────┴──────────────┐   ┌──────────────────────────────┐
│  Admin verification         │   │  Later modules ⏳             │
│  (in-app/web, role-gated)   │   │  Jobs • Services (link to    │
│  approve / reject / audit   │   │  Oracle OG Pro Connect) •    │
│                             │   │  Marketplace • Budget        │
└─────────────────────────────┘   │  (private) • AI assistant    │
                                  │  (clearly labelled)          │
                                  └──────────────────────────────┘

Source control: GitHub  Oracleog160/naija-daily    (target repo named in the brief)
Web hosting:    Vercel  account "ademolaakinboye" (target account named in the brief)
Maps (later):   OpenStreetMap (free) — no map code exists yet ⏳
Ads (later):    Google AdMob 💳/ID — see ADMOB_REVENUE.md
```

Neither the GitHub repo nor a Vercel deployment was created or verified during this documentation task; `DEPLOYMENT.md` gives the phone-only steps to create/connect them.

---

## 3. Stack choices and why

| Layer | Choice | Why | Status |
|---|---|---|---|
| Mobile app | Flutter + Dart | One codebase for Android and iOS; owner is phone-first, so one codebase halves the work. | 🟡 shell |
| Backend | Supabase (Postgres + Auth + Storage + RLS) | Free tier to start, real SQL, security enforced in the database itself (RLS), no server to maintain. | 🟡 schema written, 🔑 project/keys needed |
| Web | Static site on Vercel | The prototype is already a single HTML file; Vercel serves it fast and free at this scale. | ✅ file, ⏳ deploy |
| State management (Flutter) | Riverpod (`flutter_riverpod`) | Declared in `pubspec.yaml`; not used in code yet. | 🟡 declared |
| Navigation (Flutter) | `go_router` | Declared; not used yet. | 🟡 declared |
| Offline cache (Flutter) | Hive (`hive_flutter`) | Declared; planned for last-viewed prices + offline submission queue. Not used yet. | 🟡 declared |
| Formatting/i18n | `intl`, later `flutter_localizations` + ARB files | Naira/date formatting; en/yo/ig/ha with human-reviewed translations. | 🟡/⏳ |
| Maps | OpenStreetMap | Free, no API-key billing risk. Markets table already has `lat`/`lng` columns. | ⏳ |
| Ads | Google AdMob | Standard for Flutter apps; needs owner account + store listing first. | ⏳ 💳 |
| Crash reporting | Firebase Crashlytics (optional) | Free; only add when the app is in testers' hands, and disclose it in the privacy policy. | ⏳ |

**Low-bandwidth principles (⏳ to implement in the app, designed now):** paginate price lists, cache last-viewed results, compress images, queue submissions offline and sync when data returns, avoid heavy fonts/animations on data screens.

---

## 4. Data model (`supabase/schema.sql`)

✅ Written in the file. 🔑 Not yet applied to a live project.

| Table | Purpose | Notes |
|---|---|---|
| `states` | 36 states + FCT | ✅ Seeded (37 rows). |
| `cities` | Cities within a state | Structure only; no seed rows. |
| `markets` | Market directory | `name, address, lat, lng, is_active`. No seed rows in SQL — the 15 markets in the prototype still need to be inserted as data (⏳). |
| `product_categories` | Grains, Tubers, Vegetables, Oils, Protein, Household | ✅ Seeded (6 rows). |
| `products` | Product catalogue | `name, default_unit, image_url, is_active`, unique on `(name, default_unit)`. No seed rows yet — the prototype's 18 products need inserting (⏳). |
| `user_profiles` | Display name, state/city, language (`en/yo/ig/ha`), role (`user/moderator/admin`) | `id` should reference Supabase Auth user id (⏳ add FK + sign-up trigger). |
| `price_reports` | The heart of PriceCheck | `product_id, market_id, price_ngn (>0), quantity (>0), unit, status, contributor_id, note, submitted_at, expires_at (default +14 days)`. Indexed on `(product_id, unit, quantity, status, submitted_at desc)`. **No price rows are seeded — ever. Prices only come from real submissions.** |
| `price_verifications` | Admin/moderator decisions | `price_report_id, verifier_id, decision, reason`. |
| `saved_products` | User bookmarks | Composite PK `(user_id, product_id)`. |
| `notifications` | In-app notifications | Structure only; no sending mechanism yet. |
| `user_reports` | "Report wrong price" flags | `reporter_id, price_report_id, reason, status`. |
| `advertisements` | Future direct/sponsored listings | `is_sponsored` defaults true — sponsored items must always be labelled (see `ADMOB_REVENUE.md`). |
| `audit_logs` | Record of admin actions | `actor_id, action, entity, entity_id`. Writing to it is ⏳ (admin actions must insert rows). |

`price_status` enum: `pending → community_reported / verified / rejected`, and `expired` for stale prices.

**Schema gaps to close before production (⏳, tracked in `ROADMAP.md`):**
- RLS is enabled on only 3 tables (`price_reports`, `user_profiles`, `saved_products`). **Every other table must get RLS + policies before real users arrive** — a public table without RLS can be readable/writable through the API depending on grants. See the target matrix in `SECURITY_PRIVACY.md` §5.
- No admin/moderator policies yet (the file itself notes: *"Admin policies: add via role check function"*).
- `contributor_id`, `verifier_id`, `reporter_id`, `user_id` (notifications/saved) have no foreign keys to auth users yet.
- No expiry job, no community-threshold logic, no `updated_at` columns, no constraints preventing duplicate/spam submissions.
- The script is **not safely re-runnable** as-is (e.g. `create type` / `create table` will error on a second run). Run it once on a fresh project, or convert future changes into migration files.

---

## 5. Core rules (non-negotiable product logic)

1. **No invented prices.** Empty state is honest: *"No prices yet — be the first to submit a real price you saw today."* (✅ in prototype.)
2. **Every price shows its status and date:** Pending / Community reported / Verified / Rejected / Expired. (✅ labels in prototype; production must also hide pending/rejected from the public.)
3. **Compare like with like.** Production grouping key: **product + unit + quantity**. A 50kg bag is never ranked against 1kg as if equal. (🟡 prototype filters product+unit and normalises by quantity — tighten to the production rule when wiring Supabase.)
4. **Cheapest is highlighted only within the same group**, and labelled "Cheapest reported" — never "best price guaranteed". Prices are reports, not promises; users confirm in the market.
5. **Prices expire.** Default `expires_at` is 14 days after submission; expired prices must not be shown as current. (🟡 column exists; the job that flips status to `expired` is ⏳.)
6. **Sponsored ≠ cheapest.** Paid placements are labelled "Sponsored" and never disguised in the verified ranking.

### Price lifecycle (target)
```
User submits ──► pending ──admin approves──► verified ──14 days──► expired
                    │                            ▲
                    ├──admin rejects──► rejected │
                    └──community threshold ⏳────┘ (community_reported)
Any user can flag ──► user_reports ──► admin investigates ──► audit_logs
```
The community-threshold path (e.g. several independent matching reports → `community_reported`) is ⏳ designed, not implemented; until it exists, only admin action moves a price out of `pending` in production.

---

## 6. Roles

| Role | Can do (target) | Status |
|---|---|---|
| Guest (not signed in) | Browse markets/products, see community/verified prices | 🟡 prototype allows browsing; Supabase public-read policy ✅ written |
| User | Submit prices (starts `pending`), save products, report wrong prices, manage own profile, delete own account | 🟡 policies for submit/saved/profile ✅ written; UI ⏳ |
| Moderator | Review pending queue, verify/reject with reason | ⏳ policies + UI |
| Admin (owner) | Everything moderator can, plus manage markets/products/users, view audit logs | ⏳ policies + UI |

Role is stored in `user_profiles.role`. **Users must never be able to set their own role** — the profile policy must exclude `role` from user updates (⏳ enforce; see `SECURITY_PRIVACY.md`).

---

## 7. Security architecture (summary — full detail in `SECURITY_PRIVACY.md`)

- The app/web only ever holds the **anon (publishable) key**. The **`service_role` / secret key never goes in the app, the web page, or GitHub** — it bypasses RLS.
- RLS is the real security boundary: every table, least-privilege policies, tested as anon / user / moderator / admin (see `TESTING.md` §5).
- `.gitignore` already excludes `.env` files, `.dart_tool/`, and `build/`. Keys are passed to Flutter via `--dart-define` (✅ in `main.dart`), and to Vercel via environment variables when the web version is wired (⏳ — note: the current static page reads no environment variables, so adding them in Vercel changes nothing until the code is updated).
- Account deletion runs server-side (Edge Function with service role) so a user can delete their auth account without the secret key ever reaching a phone. ⏳

---

## 8. Repository layout

```
naija-daily/
├── README.md                  ← owner-friendly start page
├── index.html                 ← web prototype (deployable root page) ✅
├── web-prototype/index.html   ← identical copy of the prototype ✅
├── vercel.json                ← cleanUrls only ✅
├── .gitignore                 ← .env, build artefacts ✅
├── docs/
│   ├── ARCHITECTURE.md        ← this file
│   ├── DEPLOYMENT.md          ← GitHub / Vercel / Supabase / Flutter / stores
│   ├── SECURITY_PRIVACY.md    ← NDPA, RLS, deletion
│   ├── ADMOB_REVENUE.md       ← ads plan, no fake earnings
│   ├── TESTING.md             ← test plan + checklists
│   └── ROADMAP.md             ← phases and exit criteria
├── supabase/
│   └── schema.sql             ← database schema + seed structure + partial RLS 🟡
└── flutter/
    ├── pubspec.yaml           ← dependencies declared 🟡
    └── lib/main.dart          ← app shell only 🟡 (no android/ ios/ yet)
```

> ⚠️ `index.html` and `web-prototype/index.html` are duplicates. Until they are merged into one source, **any fix must be applied to both**, or the deployed page and the prototype will drift apart. Recommended: keep root `index.html` as the single source and delete the copy once the repo is on GitHub (owner decision).

---

## 9. Later modules (⏳ planned, not built)

| Module | Idea | Guardrails |
|---|---|---|
| Jobs | Local job listings | Verify posters; no fee-to-apply scams; report button. |
| Services | Artisans/professionals | Link out to Oracle OG Pro Connect rather than duplicating it. |
| Marketplace | Buy/sell listings | Sponsored labelled; fraud warnings; no payment handling until properly designed. |
| My Budget | Private income/expense tracker | Owner-only RLS (`user_id = auth.uid()`), never public, export + delete. |
| AI assistant | Help in en/yo/ig/ha | AI answers clearly labelled as AI, never presented as verified prices/facts. |

Each module ships only after PriceCheck is stable with real users (see `ROADMAP.md`).
