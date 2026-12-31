# NAIJA DAILY — Roadmap

Owner: **ORACLE OG PROCONNECT HUB**. Vision: *One App. Everyday Solutions.* — starting with trustworthy market prices, then growing module by module only when the previous one works for real users.

> Status key: ✅ done in files · 🟡 partial · ⏳ planned · 🔑 needs owner account/keys · 💳 paid / ID.
> **No dates are promised.** Timelines depend on owner account setup, verification queues at Google/Apple, tester availability, and fixing what testing finds. Phases below use **exit criteria** ("done when…") instead of calendar promises. Indicative effort is relative (small/medium/large), not a delivery date.

---

## Where we are now (honest snapshot)

- ✅ Web prototype (single HTML file): PriceCheck screens, 18 starter products, 15 starter markets, 36 states + FCT, honest empty states, status labels, on-device demo data.
- 🟡 Flutter shell: theme + 5-tab bar + Supabase init code; no real screens, no android/ios folders.
- 🟡 Supabase schema written (tables, state/category seeds, RLS on 3 tables); no live project/keys in the folder. 🔑
- ⏳ No GitHub repo/Vercel deployment created by the docs task; no store accounts, no AdMob, no users, no prices, ₦0 revenue.
- Known gaps are listed in `ARCHITECTURE.md` §1 and `TESTING.md` §8. The roadmap closes them in order.

---

## Phase 0 — Foundations (small) 🔑

**Goal:** accounts and source control exist; nothing public yet.

- [ ] Owner creates Supabase project; runs `schema.sql` once; stores URL + anon key safely; enables 2FA everywhere. (`DEPLOYMENT.md` §1)
- [ ] Create GitHub repo `Oracleog160/naija-daily` (private to start); upload this folder; confirm no secrets committed.
- [ ] Connect Vercel (account `ademolaakinboye`); deploy web prototype as a clearly-labelled preview.
- [ ] Decide single source for the web page (root `index.html`) and remove/retire the duplicate copy.
- [ ] Choose final Android application ID / iOS bundle ID and app icon direction.

**Done when:** prototype opens from the Vercel preview link on the owner's phone; Supabase tables exist with 37 states, 6 categories, **0 prices**; repo is the source of truth.

---

## Phase 1 — PriceCheck backend hardening (medium) ⏳

**Goal:** a backend safe enough for real users' data.

- [ ] Complete schema: RLS + policies on **every** table (matrix in `SECURITY_PRIVACY.md` §5), role-check functions, sign-up trigger creating profiles, FKs to auth users, role self-promotion blocked.
- [ ] Seed catalogue data: 18 products, 15 starter markets (+ cities), units allow-list. **Still zero prices.**
- [ ] Validation & anti-spam: price caps, note limits, submission/report rate limits.
- [ ] Expiry job (14-day) + cleanup of old pending/rejected per retention policy.
- [ ] Account deletion Edge Function + data export process.
- [ ] Privacy Policy + Terms drafted, professionally reviewed, published at public URLs. 💳 (advice)
- [ ] RLS test suite (`TESTING.md` §5) written as repeatable scripts and passing.

**Done when:** §5 security tests pass as anon/user/moderator/admin; deletion works on a dummy account; policy URLs are live.

---

## Phase 2 — Web PriceCheck live (medium) ⏳

**Goal:** the public web version uses real accounts and real submissions.

- [ ] Wire web page to Supabase Auth + queries (replace `localStorage` demo); public sees only community/verified; pending hidden; admin queue role-gated.
- [ ] Compare by product + unit + quantity; cheapest-reported highlight; status + date on every price.
- [ ] Full en/yo/ig/ha translations for web UI, human-reviewed.
- [ ] Moderation routine: owner/moderators verify queue daily; measure accuracy and time-to-verify.
- [ ] Recruit first contributors in 2–3 markets; seed **activity, not prices** — real submissions only.

**Done when:** a stranger can sign up, submit a real price, a moderator verifies it, and another visitor sees it labelled Verified with its date — on a phone, end-to-end.

**Success measures:** submissions/day, % verified, markets with fresh (<14-day) prices, repeat contributors, report rate. If submissions stay near zero, fix contributor recruitment/incentives before building more features.

---

## Phase 3 — Flutter app MVP (large) ⏳

**Goal:** installable Android app (iOS build prepared) with the same PriceCheck core.

- [ ] Generate android/ios platform folders; app name/icon/splash; signing keystore secured in CI secrets.
- [ ] Build screens: onboarding, auth, home, explore/compare, markets, submit, saved, profile, settings/language, notifications, admin queue (role-gated), help/privacy/terms, delete account.
- [ ] Riverpod state, go_router navigation, Hive cache + offline submission queue, low-bandwidth pagination.
- [ ] Full en/yo/ig/ha via ARB files, native-speaker review.
- [ ] Automated tests + CI (`flutter analyze`, unit/widget/integration) per `TESTING.md` §6.
- [ ] Test on owner's phone + low-end Android; fix whole flows; UAT with traders/shoppers.

**Done when:** release `.aab` installs and passes `TESTING.md` §4/§5/§9 on real devices; iOS build compiles via cloud/CI ready for TestFlight.

---

## Phase 4 — Google Play launch (medium) 💳

**Goal:** public Android listing, honestly described.

- [ ] Play Console account: US$25 one-time, ID/device verification, personal-vs-organisation decision. 💳
- [ ] Listing: real screenshots, description claiming only live features, privacy policy URL, Data safety, content rating, ads declaration (no ads yet if AdMob not integrated).
- [ ] Closed test: ≥12 testers, 14 continuous days (personal accounts created after 13 Nov 2023), feedback acted on.
- [ ] Production access application → staged rollout → monitor crashes/reviews/submissions.

**Done when:** app is live on Play, installs cleanly, first real users submit prices, and support/moderation routine holds.

---

## Phase 5 — AdMob + sustainability (small–medium) 💳/ID

**Goal:** ads supplement running costs without harming trust.

- [ ] AdMob account, payment profile, app linked to Play listing, app readiness review. 🔑
- [ ] `app-ads.txt` published/verified; SDK + consent flow integrated; test IDs in test builds.
- [ ] Placements per `ADMOB_REVENUE.md` §5 (labelled, capped, never in price ranking); store declarations + privacy policy updated.
- [ ] Identity/address (PIN)/tax verification completed before payout threshold becomes an issue.
- [ ] Monthly review: revenue vs costs, retention impact, eCPM by format. Adjust ad load from evidence.

**Done when:** ads serve in production, consent choices are honoured, and the first payout path is verified — with expectations kept honest (supplement, not salary, until proven).

---

## Phase 6 — iOS launch (medium) 💳

**Goal:** App Store listing for iPhone users.

- [ ] Apple Developer Program: US$99/year, individual-vs-organisation decision, identity verification. 💳
- [ ] App Store Connect record, privacy labels, screenshots, demo account for reviewers, in-app deletion confirmed.
- [ ] TestFlight (internal → external) via Mac/cloud/CI build; fix iOS-specific issues.
- [ ] App Review submission → release; yearly renewal diarised.

**Done when:** app is live on the App Store and parity with Android PriceCheck is maintained each release.

*Phases 5 and 6 can swap order depending on money and audience; do not start either until Phase 4 is stable.*

---

## Phase 7 — Grow PriceCheck depth (medium, ongoing) ⏳

Only with evidence from real usage:

- [ ] More markets/products/states coverage driven by contributor demand; market pages with location (OpenStreetMap) and directions.
- [ ] Price history charts (verified data only), "price changed" alerts for saved products.
- [ ] Community-reported threshold tuned from moderation data; contributor reputation/badges.
- [ ] Photo evidence for submissions (moderated, compressed, privacy-checked).
- [ ] Direct sponsored listings (`advertisements`) with labelled placement and published rates — only once traffic justifies it.

**Done when:** fresh verified coverage exists in the launch markets and users return weekly without prompting.

---

## Phase 8 — New modules (large each; one at a time) ⏳

Each module needs its own design, privacy review, moderation plan, and exit criteria before building. Order is indicative — choose by user demand and owner capacity:

1. **Services** — link to Oracle OG Pro Connect (avoid duplicating the existing platform).
2. **Jobs** — verified posters, anti-scam rules, report flow.
3. **My Budget** — private owner-only tracker (RLS `user_id = auth.uid()`), export/delete, no ads targeting from budget data.
4. **Marketplace** — listings with fraud warnings; payments only with a properly designed, compliant flow.
5. **AI assistant** — en/yo/ig/ha help, clearly labelled AI, never presented as verified prices/facts; cost controls.

**Rule:** a new module never launches by weakening PriceCheck moderation, privacy, or the no-fake-prices rule.

---

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| No submissions → empty app | Start in few markets, recruit traders personally, verify fast, show honest empty states, celebrate first contributors |
| Fake/manipulated prices | Pending-first, moderation, rate limits, reputation, reports, bans, audit logs |
| Owner time/money limits | Free tiers first; pay store fees only when ready; one module at a time; phone-only workflows + CI |
| Store rejection (Play/Apple) | Honest listing, privacy/deletion ready, demo account, closed-test feedback, no seeded fake data |
| AdMob ban (invalid traffic) | Never click/incentivise ads; test IDs in testing; monitor invalid-traffic reports |
| Data breach / NDPA complaint | RLS everywhere, least-privilege keys, 2FA, retention/deletion, incident plan (`SECURITY_PRIVACY.md`) |
| Keystore/account loss | Password manager + CI secrets + recovery methods tested; Play App Signing |
| Translation errors | Native-speaker review; keep price/unit terms precise in every language |

## Decision log (fill in as owner decides)

| Date | Decision | By |
|---|---|---|
| — | Android application ID / iOS bundle ID: _pending_ | Owner |
| — | Play account type (personal/organisation): _pending_ | Owner |
| — | Apple enrolment type (individual/organisation): _pending_ | Owner |
| — | Price-report handling on account deletion (delete vs anonymise): _pending_ | Owner + adviser |
| — | Custom domain for web/`app-ads.txt`/privacy pages: _pending_ | Owner |
