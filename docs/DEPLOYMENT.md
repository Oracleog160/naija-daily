# NAIJA DAILY — Deployment Guide (phone-only friendly)

Owner: **ORACLE OG PROCONNECT HUB**. This guide assumes **no laptop** — every step can be done from a phone browser, except where it clearly says a build service or a Mac/cloud builder is needed (iOS).

> Status key: ✅ done in files · 🟡 partial · ⏳ planned · 🔑 needs owner account/keys · 💳 paid / ID.
> **Nothing in this guide has been deployed yet.** Creating the accounts below is the owner's job; never send passwords, secret keys, PINs, or sign-in codes to anyone in chat — type them only into the official site/app yourself.

## 0. The order to do things (do not skip ahead)

1. **Supabase** — create the free project, run the schema. 🔑
2. **GitHub** — put this folder in `Oracleog160/naija-daily`. 🔑
3. **Vercel** — publish the web prototype from GitHub (account `ademolaakinboye`). 🔑
4. **Wire the web page to Supabase** — code change ⏳ (until then the live page is the on-device demo).
5. **Flutter** — generate Android/iOS folders, build the real screens. ⏳
6. **Google Play** 💳 $25 one-time + ID → closed test → production.
7. **Apple App Store** 💳 $99/year + ID → TestFlight → App Store (needs a Mac or cloud builder).
8. **AdMob** 💳/ID (no joining fee, but identity/bank verification) — only after a store listing exists. See `ADMOB_REVENUE.md`.

You do **not** need Play, Apple, or AdMob to test Phase 1. Spend that money only when the app is ready for testers.

### Cost summary (check current prices on the official pages before paying — fees change)

| Item | Cost | When needed |
|---|---|---|
| Supabase | Free tier to start (limits apply; check current plan page) | Step 1 |
| GitHub | Free for this repo size | Step 2 |
| Vercel | Free/Hobby tier to start (limits apply) | Step 3 |
| Google Play Console | **US$25 one-time** registration + government ID verification | Step 6 💳 |
| Apple Developer Program | **US$99 per membership year** + identity verification | Step 7 💳 |
| AdMob | No joining fee; identity, address (PIN letter), tax and bank verification before payout; payout threshold applies | Step 8 💳/ID |
| Domain name (optional) | Varies by registrar/year | Only if you want e.g. a custom web address + `app-ads.txt` on your own domain |

---

## 1. Supabase 🔑 (free to start)

**You need:** an email address you control, a strong password, and ~15 minutes.

1. On your phone browser, go to **supabase.com** → **Start your project** → sign up (GitHub sign-in is convenient once Step 2 is done, or use email).
2. **New project** → name it `naija-daily`, set a **strong database password** and save it in your password manager (not in chat, not in the repo). Choose the region closest to Nigeria offered at sign-up.
3. Wait for the project to finish provisioning.
4. Open **SQL Editor** → **New query** → paste the whole of `supabase/schema.sql` → **Run**.
   - ⚠️ Run it **once on a fresh project**. The script is not re-runnable (`create type`/`create table` error if they already exist). If it errors halfway, fix the cause before re-running only the missing parts — do not keep pressing Run blindly.
   - This creates tables, seeds 36 states + FCT and 6 product categories, and enables RLS on 3 tables. **It does not seed products, markets, or any prices** — by design, there are no fake prices.
5. Before inviting real users, apply the production hardening in `SECURITY_PRIVACY.md` §5: **RLS + policies on every table**, admin/moderator role policies, foreign keys to auth users, and seed the 18 products + 15 starter markets as data. ⏳ (code/SQL still to be written)
6. Go to **Project Settings → API** and note two values:
   - **Project URL** → this becomes `SUPABASE_URL`.
   - **anon / publishable key** → this becomes `SUPABASE_ANON_KEY`. This key is safe in the app **only because RLS protects the data**.
   - **service_role / secret key** → **NEVER** put this in the app, web page, GitHub, or chat. It bypasses all security. It lives only in Supabase and in server-side functions.
7. In **Authentication → Providers**, enable Email (and Phone only if you accept SMS costs). Set the site URL / redirect URLs once the Vercel address exists (Step 3).
8. Turn on the protections your plan offers (e.g. leaked-password protection, captcha on auth if abuse appears). Check **Database → Backups** so you know what recovery you actually have on the free tier — do not assume daily backups exist.

**Done when:** Table Editor shows the tables, `states` has 37 rows, `price_reports` has **0 rows**, and you have stored the URL + anon key somewhere safe for Step 4/5.

---

## 2. GitHub — `Oracleog160/naija-daily` 🔑

Target repo named in the brief: **`Oracleog160/naija-daily`** (not created/verified by this docs task).

Phone-only options, easiest first:

**Option A — GitHub website upload (small folder, fine for now)**
1. Sign in at **github.com** on your phone → **+** → **New repository** → owner `Oracleog160`, name `naija-daily`. Choose **Private** while keys/admin details are being sorted (you can make it public later; never commit secrets either way).
2. **Uploading an existing file** → upload the contents of this `naija-daily` folder. Keep the folder structure (`docs/`, `flutter/`, `supabase/`, root `index.html`, `vercel.json`, `README.md`, `.gitignore`).
   - Phone browsers can struggle with many files at once — upload in batches per folder if needed.
3. Confirm on the repo page that `index.html` is at the **root** (Vercel needs it there) and that **no `.env` file** was uploaded.

**Option B — GitHub Codespaces / github.dev (browser editor)**
- On the repo page, press **`.`** (or open Codespaces) for a full editor in the browser. Good for editing docs/SQL from the phone; a Bluetooth keyboard helps but is not required. Codespaces has free monthly hours with limits — check your allowance before long sessions.

**Rules:** `.gitignore` already excludes `.env`, `*.env`, `.dart_tool/`, `build/`. Never commit the Supabase `service_role` key, Play/Apple credentials, signing keystores, or passwords. If a secret is ever committed, rotate it immediately — deleting the file later does not un-leak it.

---

## 3. Vercel — publish the web prototype 🔑

Target Vercel account named in the brief: **`ademolaakinboye`** (not deployed by this docs task).

1. Sign in at **vercel.com** (sign in with GitHub to make Step 2 connect easily).
2. **Add New → Project** → import `Oracleog160/naija-daily`.
3. Framework preset: **Other**. Root directory: **`.`** (repo root, where `index.html` lives). No build command, no output directory — it is a static site. `vercel.json` (`cleanUrls`) is picked up automatically.
4. **Environment variables:** you may add `SUPABASE_URL` and `SUPABASE_ANON_KEY` now for later, but understand: **the current page reads no environment variables**, so they change nothing until the wiring code (Step 4) exists. Never add the `service_role` key to a static site.
5. **Deploy** → open the generated `*.vercel.app` address on your phone and run the smoke checklist in `TESTING.md` §3.
6. Every future push to the main branch redeploys automatically. To roll back: Vercel → Deployments → previous deployment → **Promote to Production**.

**Custom domain (optional, later):** Vercel → Project → Settings → Domains. A domain you own is also where `app-ads.txt` must live for AdMob (see `ADMOB_REVENUE.md`) and where the public Privacy Policy / Terms / account-deletion pages should live for the stores. Do not disturb DNS records of your existing live sites when adding anything — use a fresh subdomain for NAIJA DAILY.

**What the live page is at this stage:** the prototype demo. Each visitor's prices/saved items live only in their own browser. Label it honestly if you share the link (e.g. "preview — prices you enter stay on your phone until the full version launches"). Do not present demo submissions as real market data.

---

## 4. Wire the web version to Supabase ⏳ 🔑

Not built yet. When built, it must:

- Load Supabase JS client with `SUPABASE_URL` + anon key (public values, protected by RLS).
- Replace `localStorage` reads/writes with queries: public reads only `community_reported`/`verified`; signed-in users insert `pending` reports; saved products per user.
- Use real Supabase Auth (sign up, sign in, password reset, email confirmation) — replacing the demo form.
- Show the admin queue **only** to `moderator`/`admin` roles, enforced by RLS, not just hidden buttons.
- Keep the honest empty states and status/date labels from the prototype.

Until this step is done and RLS-tested (`TESTING.md` §5), do not invite the public to submit "real" prices on the web version.

---

## 5. Flutter app (Android + iOS) 🟡 → ⏳

**Current state:** `flutter/pubspec.yaml` + `flutter/lib/main.dart` shell only. No `android/` or `ios/` folders, no real screens, tabs don't switch content yet. Dependencies declared: `supabase_flutter`, `go_router`, `flutter_riverpod`, `hive_flutter`, `intl`.

### 5.1 Phone-only development options
- **Browser IDEs** (e.g. FlutLab, Zapp.run, GitHub Codespaces with Flutter installed): check each service's current free limits and whether it can produce a signed Android App Bundle (`.aab`) — some only preview. Availability/terms change; verify before relying on one.
- **Cloud CI builders** (e.g. GitHub Actions, Codemagic): build Android (and iOS, on macOS runners) from your GitHub repo without owning a computer. This is the realistic phone-only route to store builds, especially for iOS.
- **Android Studio on a computer** remains the standard route if a laptop becomes available later. iOS builds always require macOS/Xcode somewhere in the chain — your phone alone cannot compile an iOS app.

### 5.2 First build steps (whoever runs them — browser IDE, CI, or computer)
```bash
cd flutter
# Generate the missing platform folders WITHOUT losing the existing code:
# copy lib/main.dart and pubspec.yaml aside first, run create, then restore them.
flutter create --platforms=android,ios --org <your.reverse.domain> .
flutter pub get
flutter analyze
flutter run --dart-define=SUPABASE_URL=<project-url> --dart-define=SUPABASE_ANON_KEY=<anon-key>
```
- Choose the application/bundle ID once and carefully (e.g. `com.oracleogproconnect.naijadaily` style) — it is very hard to change after store release. Confirm the exact ID with the owner before first upload.
- `main.dart` already reads the two `--dart-define` values; with empty values Supabase initialisation will fail, so always pass real ones (anon key only — never `service_role`).
- Set app name "NAIJA DAILY", icon, splash, version in `pubspec.yaml` (`version: 0.1.0+1` currently; bump for every store upload).
- Add Android signing: create an upload keystore, store it + passwords in the CI secret store / password manager — **never in GitHub**. Losing it complicates future updates (Play App Signing helps; enrol in it).

### 5.3 Android release build
```bash
flutter build appbundle --release \
  --dart-define=SUPABASE_URL=<project-url> \
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
# output: build/app/outputs/bundle/release/app-release.aab
```
Test the release build on a real low-end Android phone before uploading (checklist in `TESTING.md`).

### 5.4 iOS release build
Requires macOS + Xcode (your own Mac, a cloud builder, or CI macOS runner):
```bash
flutter build ipa --release \
  --dart-define=SUPABASE_URL=<project-url> \
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
```
Signing uses your Apple Developer team certificates/profiles. Upload via Transporter/Xcode/CI to App Store Connect, then TestFlight.

---

## 6. Google Play 💳 (US$25 one-time + ID)

1. Create the developer account at **Play Console** with the Google account you will keep long-term. Pay the **US$25 one-time** registration fee with a card in your legal name (prepaid cards are generally not accepted).
2. **Identity verification:** government-issued ID matching your payments profile name/address; verify contact email/phone; new personal accounts may also need to verify a physical Android device with the Play Console app. Enter details exactly as on your ID — invalid details can mean the fee is not refunded.
3. **Personal vs organisation account:** decide deliberately. Organisation accounts need a D-U-N-S number and organisation documents; the seller name shown differs. If publishing as the business, confirm the registered name first.
4. **Closed testing requirement:** personal accounts created after 13 Nov 2023 must run a closed test with **at least 12 testers opted in for 14 continuous days** and apply for production access before public release. Plan tester recruitment early (real people, real devices — see `TESTING.md` §7).
5. Create the app listing: name, descriptions, icon, screenshots (real app screens only), category, contact email, **privacy policy URL** (public page — ⏳ to publish), Data safety form (declare Supabase/AdMob data honestly), content rating questionnaire, target audience, ads declaration (yes, once AdMob is in).
6. Upload the signed `.aab` to the closed track → fix tester feedback → apply for production → staged rollout.

Approval is Google's decision; no one can guarantee it or its timing.

---

## 7. Apple App Store 💳 (US$99/year + ID)

1. Enrol in the **Apple Developer Program** — **US$99 per membership year** (local currency where available). You need an Apple Account with two-factor authentication and to be of legal age. Official pages: [Become a member](https://developer.apple.com/programs/enroll/) and [Enrollment help](https://developer.apple.com/help/account/membership/program-enrollment/).
2. **Individual vs organisation:** individual = your personal legal name is the seller; organisation = legal entity name, requires D-U-N-S number, domain email, public website, and authority to bind the organisation. Choose before enrolling.
3. Identity verification during enrolment (government photo ID may be requested, e.g. in the Apple Developer app where available).
4. In **App Store Connect**: create the app record (bundle ID must match the Flutter build), fill privacy labels (declare Supabase/AdMob data), age rating, screenshots for required device sizes, privacy policy URL, support URL, and **account deletion** must be available in-app if accounts can be created (see `SECURITY_PRIVACY.md` §7).
5. Upload the build (Mac/cloud/CI) → **TestFlight** internal/external testing → submit for App Review. Reviewers must be able to use the app: provide a demo account if sign-in gates features, and ensure prices shown in review are real submissions or honest empty states — never seeded fake prices.
6. Membership must stay renewed yearly or the app can be removed from sale/download.

Approval is Apple's decision; no one can guarantee it or its timing.

---

## 8. AdMob 💳/ID (after a store listing)

Summary only — full plan in `ADMOB_REVENUE.md`. Create the AdMob account with the same long-term Google account, add payment details (legal name/address/bank), link the published app, complete app readiness review, publish `app-ads.txt` on your developer website, use **test ad IDs** until release, and never click your own ads. Identity/address verification (including a mailed PIN) and tax information are required before payout; earnings must reach the payment threshold (commonly US$100 or local equivalent) before money is sent.

---

## 9. Release checklist (every release)

- [ ] Version bumped (`pubspec.yaml` version + build number).
- [ ] `flutter analyze` clean; tests pass (`TESTING.md`).
- [ ] Release build tested on a real low-end Android phone (and iPhone via TestFlight for iOS).
- [ ] Supabase keys in the build are the **anon** key only; no secrets in repo or build logs.
- [ ] RLS tests pass as anon / user / moderator / admin.
- [ ] Privacy policy, Data safety / privacy labels updated if data collection changed.
- [ ] Store screenshots/descriptions match the actual build (no features claimed that are "coming soon").
- [ ] Rollback plan known (Vercel promote previous; Play staged rollout halt; Supabase backup point noted).

## 10. What not to do

- ❌ Don't put the Supabase `service_role` key, keystore, or store passwords in GitHub, the app, or chat.
- ❌ Don't seed fake prices to make the app "look full" for stores or users.
- ❌ Don't pay for Play/Apple/AdMob steps before the app passes `TESTING.md` on real devices.
- ❌ Don't share the demo web link as if submissions were live market data.
- ❌ Don't change DNS on your existing live sites for this project — use a separate subdomain.
