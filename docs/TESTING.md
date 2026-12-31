# NAIJA DAILY — Testing Plan

Owner: **ORACLE OG PROCONNECT HUB**.

> Status key: ✅ done in files · 🟡 partial · ⏳ planned · 🔑 needs owner account/keys · 💳 paid / ID.
> **Current state: there are no automated tests yet** (no `test/` folder; `flutter_test` is only a declared dev dependency) and the Flutter app is a shell. This plan covers (a) testing the web prototype today, (b) the tests that must exist before Supabase wiring and store submission, and (c) real-user testing. Do not claim a feature "works" until its checklist here passes on a real phone.

---

## 1. Test principles

1. **Test on the owner's phone and a low-end Android** — that is the real user device, not a flagship emulator.
2. **No fake prices in production data.** Use a separate Supabase test project (or clearly marked test accounts) for seeded test prices; production `price_reports` starts empty and only real submissions enter it.
3. **Every price shown must have status + date**, and pending/rejected prices must never be public.
4. **Security tests are launch gates** (§5), not nice-to-haves.
5. **Record results**: date, build/version, device, tester, pass/fail, screenshots for failures. "It worked on my phone once" is not a test record.
6. Fix the **whole flow** the user tapped, then re-test that flow end-to-end before saying "fixed".

---

## 2. What can be tested today

| Area | Status | How |
|---|---|---|
| Web prototype screens/flows | ✅ testable | Open `index.html` (or the Vercel preview once deployed) on a phone; run §3. |
| Prototype data persistence | ✅ testable | Submit a price, close/reopen the browser — data remains on that device only. Clear site data — it is gone. That proves it is a demo, not a backend. |
| Supabase schema | 🟡 after owner creates project 🔑 | Run `schema.sql` once on a fresh/test project; verify tables, seeds, RLS (§5). |
| Flutter shell | 🟡 barely | Needs platform folders + `--dart-define` keys before it can even run (`DEPLOYMENT.md` §5). |
| Real auth, admin roles, ads, notifications | ⏳ not built | Test cases written below for when they exist. |

---

## 3. Web prototype smoke checklist (run on a phone, ~10 minutes)

- [ ] Splash shows NAIJA DAILY / "One App. Everyday Solutions." then hides.
- [ ] First visit shows onboarding (3 steps, Skip works); returning visit goes to Home.
- [ ] Home: hero, service tiles, "Latest market updates" honest empty state when no prices, verification explainer.
- [ ] Jobs / Services / Budget tiles show "coming soon" (not a broken page).
- [ ] Search "rice" opens Compare for Rice; search nonsense shows a helpful message.
- [ ] Explore: product + unit + state filters work; empty result says no prices yet and offers Submit — **no invented price appears**.
- [ ] Submit: empty price is rejected; valid price submits as **Pending** with date; it appears in My submissions.
- [ ] Compare with 2+ submitted prices (same product/unit): sorted cheapest first, cheapest highlighted "Cheapest reported", each shows market, state, date, status.
- [ ] Different units are not mixed (submit Rice per kg and per bag; each compare view shows only its unit).
- [ ] Markets: search filters the 15 starter markets; "Use" sets location label.
- [ ] Save product → appears in Saved; tap again removes it.
- [ ] Report button on a price increments the report count and thanks the user.
- [ ] Admin screen counts (pending/verified/markets/products) match submissions; Verify/Community/Reject change status labels everywhere.
- [ ] Language selector changes bottom-nav + home headline (en/yo/ig/ha) — note as 🟡 partial translation.
- [ ] Settings → Delete my local data → confirm → app resets to first-visit state.
- [ ] Layout: no horizontal scrolling, bottom nav reachable, text readable in sunlight, tap targets not tiny; test with phone font size increased.
- [ ] Works with data off after first load? (Single file, but browser cache behaviour varies — record actual result, don't assume offline support.)

**Known prototype defects to confirm and log (fix on Supabase wiring, §8):** pending prices visible publicly; admin open to anyone; demo sign-in not real auth; compare groups by unit only, not quantity; some settings not persisted.

---

## 4. Functional test cases (production behaviour — ⏳ build, then pass)

### 4.1 Price submission & verification
| # | Case | Expected |
|---|---|---|
| P1 | Guest tries to submit | Prompted to sign in; nothing inserted |
| P2 | User submits valid price | Row created `pending`, `contributor_id` = user, `expires_at` ≈ +14 days; not visible to public |
| P3 | Price ≤ 0, missing product/market/unit, absurd price (above agreed cap), over-long note | Rejected with clear message; nothing inserted |
| P4 | Rapid duplicate submissions | Rate-limited/flagged; no flooding of queue |
| P5 | Moderator verifies with reason | Status `verified`; public sees it with date + Verified label; `price_verifications` + `audit_logs` rows written |
| P6 | Moderator rejects with reason | Status `rejected`; never public; contributor can see outcome |
| P7 | Community threshold met (when built) | Status `community_reported`; labelled as community, not verified |
| P8 | Price passes `expires_at` | Expiry job marks `expired`; removed from current compare; not shown as current |
| P9 | User reports a wrong price | `user_reports` row created; moderator queue shows it; reporter cannot report-spam |
| P10 | Compare same product+unit+quantity across markets | Only that group ranked; cheapest highlighted; ties handled sensibly |
| P11 | Compare where only different quantities exist | No false ranking; message explains same-quantity comparison |
| P12 | State filter with no prices | Honest empty state + submit invitation |

### 4.2 Accounts & profile
| # | Case | Expected |
|---|---|---|
| A1 | Sign up with email, confirm, sign in | Profile row created with role `user`, chosen state/language |
| A2 | Wrong password / unconfirmed email | Clear error, no session |
| A3 | Password reset flow | Email link works once, expires, old password invalid |
| A4 | Edit display name/state/language | Saved; reflected across devices after re-login |
| A5 | User tries to set own role to admin (API/UI tampering) | Rejected by RLS/trigger; role unchanged |
| A6 | Save/unsave product; alerts on saved product | Only own saved list changes; alert only when a new verified price lands |
| A7 | Delete account (in-app) | Re-auth required; personal data deleted/anonymised per policy; cannot sign in again; price history handled as policy states |
| A8 | Export my data | Copy provided in common format within the promised timeframe |

### 4.3 App quality
- Cold start time and screen transitions on a low-end Android (record seconds; set a budget, e.g. usable home within a few seconds on 3G).
- Slow/no network: cached last-viewed prices labelled with date; submission queues offline and syncs once (no duplicates) when data returns. ⏳
- Rotation, back button, deep links, notification tap routing.
- Accessibility: screen-reader labels on buttons/prices, contrast, scalable text, touch targets ≥ ~48dp.
- Languages en/yo/ig/ha: full UI translated and **reviewed by native speakers**; prices/dates formatted for Nigeria (₦, en-NG) in every language; no clipped text.
- Images (when added): compressed, lazy-loaded, alt text; app size kept small for data-conscious users.

---

## 5. Security / RLS tests (launch gate) ⏳

Run against a test Supabase project with four test accounts: guest (anon key only), user A, user B, moderator, admin. Use the API directly (not just the UI) — hiding a button is not security.

- [ ] Anon can read `community_reported`/`verified` prices; **cannot** read `pending`/`rejected`/`expired` (except expired handling as designed), profiles, saved, notifications, reports, audit logs.
- [ ] Anon cannot insert/update/delete anything.
- [ ] User A cannot read/edit User B's profile, saved products, or notifications.
- [ ] User can insert own `pending` price; cannot insert as `verified`, cannot set `contributor_id` to someone else, cannot update own price status.
- [ ] User cannot change own `role`; cannot write `markets`/`products`/`advertisements`/`audit_logs`.
- [ ] Moderator can read pending queue and change status with reason; cannot grant admin or read audit logs beyond policy.
- [ ] Admin can manage catalogue/roles; every admin action writes `audit_logs`.
- [ ] Every table has RLS enabled (query `pg_tables`/`pg_policies` and eyeball the list — no table left open).
- [ ] `service_role` key appears nowhere in app/web/repo/build artefacts/logs (search the repo and the built app strings).
- [ ] Auth rate limits/captcha (if enabled) trigger under repeated failed logins; password reset cannot enumerate accounts.
- [ ] Account deletion by User A cannot delete User B (token checked server-side).
- [ ] Storage (when added): anon cannot upload; only admin/moderator can upload product/market images; file type/size limits enforced.

Any failure here blocks public launch until fixed and re-tested.

---

## 6. Automated tests to add ⏳

| Layer | Tool | First tests |
|---|---|---|
| Flutter unit | `flutter_test` | Price grouping/sorting (same product+unit+quantity), ₦ formatting, expiry logic, status label mapping |
| Flutter widget | `flutter_test` | Empty states, compare list, submit form validation, language switch |
| Integration | `integration_test` | Sign-in → submit → (moderator verifies) → public compare, against test Supabase project |
| Database | SQL scripts in repo | RLS matrix (§5) as repeatable queries with test users |
| Web | Manual §3 now; add lightweight checks when wired | Smoke script against Vercel preview |

CI (GitHub Actions) should run `flutter analyze` + tests on every push once the Flutter project is complete. A red CI blocks release.

---

## 7. Real-user & store testing

- **Trader/user UAT:** recruit market traders and shoppers in 2–3 starter markets (e.g. from the 15 listed). Watch them (in person or screen-share) find a price and submit one without help. Record where they hesitate, wrong-unit mistakes, and language issues. Fix, then re-test.
- **Data quality trial:** for 2 weeks, moderators verify every submission; measure % accurate, time-to-verify, duplicates, fake attempts. Tune caps/rate limits from evidence.
- **Google Play closed test:** personal accounts created after 13 Nov 2023 need **≥12 testers opted in for 14 continuous days** before production access. Recruit real testers early, give them tasks (install, sign up, submit a real price, save a product), collect feedback in the Play Console, and keep them opted in for the full period.
- **Apple TestFlight:** internal testers first, then external group; test on at least one older iPhone model if possible.
- **Reviewer readiness:** demo account for store reviewers, honest empty states, privacy policy URL live, deletion flow working, no "coming soon" features claimed in listing text/screenshots.

### Bug report template (for testers)
```
Device + Android/iOS version:
App version:
What I tapped (steps):
What I expected:
What happened (screenshot/video):
Network (Wi-Fi / mobile data / offline):
```

---

## 8. Known issues list (carry until fixed & re-tested)

1. Prototype shows pending prices publicly → hide until `community_reported`/`verified` when wired.
2. Prototype admin is unauthenticated → role-gate via Supabase RLS.
3. Prototype sign-in is a local demo (password not stored/verified) → real Supabase Auth.
4. Prototype compare groups by product+unit only → production product+unit+quantity.
5. Prototype settings (state/alerts) not persisted; notifications are local cards → persist + real notification pipeline.
6. Flutter tabs don't switch screens; no android/ios folders; dependencies declared but unused → build screens + generate platforms.
7. Schema RLS covers 3 tables only; no admin policies/FKs/expiry job → complete per `SECURITY_PRIVACY.md` §5.
8. Duplicate `index.html` / `web-prototype/index.html` can drift → single source of truth.
9. Partial translations (nav + headline) → full human-reviewed en/yo/ig/ha.
10. No automated tests/CI → add per §6.

## 9. Release gates (all must pass)

- [ ] §3 smoke (web) and/or app equivalent on owner's phone + low-end Android.
- [ ] §4 cases for features in the release; §5 RLS suite fully green.
- [ ] Automated tests + `flutter analyze` green in CI.
- [ ] Privacy/deletion flows tested with a dummy account.
- [ ] Store listing assets match the build; Data safety/privacy labels accurate.
- [ ] Rollback plan and support contact ready; known-issues list updated honestly.
