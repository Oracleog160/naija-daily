# NAIJA DAILY — Security & Privacy

Owner: **ORACLE OG PROCONNECT HUB**. This document is a practical plan, **not legal advice**. Before public launch, have the privacy policy and terms reviewed by a qualified Nigerian lawyer / data protection professional, and confirm current requirements with the Nigeria Data Protection Commission (NDPC).

> Status key: ✅ done in files · 🟡 partial · ⏳ planned · 🔑 needs owner account/keys · 💳 paid / ID.
> Current reality: the web prototype stores data **only on the visitor's device**; the Flutter app is a shell; Supabase is **not yet connected**. Most controls below are ⏳ to implement before real users' data is collected.

---

## 1. What personal data NAIJA DAILY will handle (target)

Collect the minimum needed to run PriceCheck. Nothing more.

| Data | Why | Where | Status |
|---|---|---|---|
| Name / display name | Show who submitted a price; profile | Supabase Auth + `user_profiles` | 🟡 table exists; auth ⏳ |
| Email and/or phone | Sign-in, password reset, important notices | Supabase Auth | ⏳ |
| State / city preference, language | Show nearby markets; en/yo/ig/ha | `user_profiles` | 🟡 columns exist |
| Price submissions (product, market, price, note, date, contributor) | The core service; verification; abuse control | `price_reports` | 🟡 table exists |
| Saved products | Bookmarks/alerts | `saved_products` | 🟡 table exists |
| Reports of wrong prices | Moderation | `user_reports` | 🟡 table exists |
| Notifications | Price alerts, moderation outcomes | `notifications` | 🟡 table exists |
| Admin audit trail | Accountability for verify/reject actions | `audit_logs` | 🟡 table exists; writing ⏳ |
| Device/ad identifiers (AdMob) | Serving and measuring ads | Google AdMob SDK | ⏳ only when ads launch |
| Crash diagnostics (optional) | Fix crashes | e.g. Firebase Crashlytics | ⏳ only if added; disclose first |
| Precise GPS location | **Not needed for Phase 1** — state/market choice is enough | — | ❌ do not collect in Phase 1 |

**Never collect:** BVN, NIN, bank/card details (no payments in Phase 1), contacts, photos of users, or children's data. The app is not directed at children; set store target-audience declarations accordingly and do not knowingly register children below the age your terms set (get legal advice on the age threshold).

Prototype note ✅: the demo sign-in form stores name/email-or-phone/state in `localStorage` on that device only and does **not** store the typed password. That is demo behaviour, not production authentication.

---

## 2. Nigeria Data Protection Act 2023 (NDPA) — how we will comply

ORACLE OG PROCONNECT HUB will be the **data controller**; Supabase, Vercel, Google (Play/AdMob) and Apple are **processors/service providers** whose terms and data-processing addenda must be accepted and recorded.

Principles to build in from day one:
- **Lawful basis & transparency:** tell users, in plain language (and in yo/ig/ha when translations are ready), what is collected, why, who sees it, how long it is kept, and how to exercise rights — in a public **Privacy Policy** linked from the app, the web page, and both store listings. ⏳ publish before launch; the prototype's short in-app privacy text is **not** a substitute.
- **Purpose limitation & minimisation:** use account data only to run the service, verify prices, prevent abuse, and (only with the required consent) serve ads. No selling personal data. No using price contributors' contacts for unrelated marketing without a lawful basis/consent.
- **Accuracy:** users can correct profile data; prices carry status/date so stale or wrong reports are not presented as fact.
- **Storage limitation:** apply the retention table in §6; delete/anonymise on schedule.
- **Security:** RLS, least-privilege keys, HTTPS everywhere, strong admin passwords + two-factor authentication on Supabase/GitHub/Vercel/Google/Apple accounts. 🔑 owner to enable 2FA on every account.
- **Accountability:** keep records of processing, this document, RLS test results, moderation/audit logs, and data-subject request handling. Consider whether NDPC registration / a Data Protection Officer / annual compliance audit applies to the business as it grows — confirm with a professional; do not assume an exemption.
- **Cross-border transfers:** Supabase/Vercel/Google/Apple may process data outside Nigeria. Disclose this in the privacy policy and rely on the providers' contractual safeguards; confirm NDPA transfer requirements with your adviser.

### User rights to support (NDPA)
Provide a clear route (in-app + a monitored privacy contact email published in the policy) for:
- **Access** — confirm what data is held and get a copy.
- **Rectification** — correct wrong profile data.
- **Erasure** — delete account and personal data (see §7), subject to lawful retention exceptions explained to the user.
- **Restriction / objection** — e.g. object to marketing or certain processing.
- **Portability** — export their data in a common electronic format where applicable.
- **Withdraw consent** — as easy as giving it (e.g. ads consent, notifications).
- **Complain to the NDPC** — state this right in the privacy policy.

Adopt an internal service target (e.g. acknowledge within a few business days, resolve without undue delay) and log every request. Confirm exact statutory timelines with your adviser rather than copying numbers from blogs.

---

## 3. Consent and store declarations

- **Account creation:** show Terms + Privacy Policy before sign-up completes; record acceptance (version + date) ⏳.
- **Notifications:** ask permission in context; respect OS settings; price alerts only for saved products the user chose.
- **Ads (AdMob):** use Google's consent flow (UMP) where required, honour consent choices, and never use personal data for ad targeting beyond what consent/law allows. See `ADMOB_REVENUE.md`.
- **Google Play Data safety** and **Apple privacy labels** must match reality: account data, user content (price submissions), identifiers for ads (when live), diagnostics (if added). Update them whenever collection changes. False declarations risk store removal.
- **Account deletion:** both stores expect in-app account deletion when accounts exist, plus a web route for users who deleted the app. ⏳ build before submission (see §7).

---

## 4. Keys and secrets

| Secret | Where it lives | Never |
|---|---|---|
| Supabase anon / publishable key | App + web code (public by design, protected by RLS) | — |
| Supabase `service_role` / secret key | Supabase dashboard + server-side Edge Functions only | App, web page, GitHub, chat, screenshots |
| Supabase database password | Owner's password manager | Repo, chat |
| Android upload keystore + passwords | CI secret store + password manager backup | GitHub |
| Play / Apple / AdMob credentials | Owner accounts with 2FA | Shared in chat |
| GitHub / Vercel tokens | Provider settings, least privilege | Repo files |

`.gitignore` ✅ already excludes `.env`/`*.env`, `.dart_tool/`, `build/`. If any secret leaks (commit, screenshot, log), **rotate it immediately** and treat the old value as public. Never ask users or helpers to send passwords, PINs, OTP codes, or secret keys in chat.

---

## 5. Row Level Security (RLS) — current state and target

### Current state in `supabase/schema.sql` 🟡
RLS is enabled, with policies, on only three tables:
- `price_reports`: public can read `community_reported`/`verified`; authenticated users can insert their own `pending` reports.
- `user_profiles`: users can access only their own row (`id = auth.uid()`).
- `saved_products`: users can access only their own rows.

**Gap:** `states`, `cities`, `markets`, `product_categories`, `products`, `price_verifications`, `notifications`, `user_reports`, `advertisements`, `audit_logs` have **no RLS yet**. Do not connect real users until every table has RLS enabled and tested — without it, API access depends on table grants and can expose or allow changes to data.

### Target policy matrix ⏳ (implement + test before launch)

| Table | Guest (anon) | Signed-in user | Moderator | Admin |
|---|---|---|---|---|
| `states`, `cities`, `product_categories` | Read | Read | Read | Read/write |
| `markets`, `products` | Read active only | Read active only | Read; suggest edits | Read/write |
| `price_reports` | Read `community_reported`/`verified` only | Read public + own (any status); insert own `pending`; **cannot** update status | Read all; update status with reason | Full |
| `price_verifications` | None | Read own submissions' outcomes (optional) | Insert decisions | Full |
| `user_profiles` | None | Read/update own, **excluding `role`** | Read limited fields | Full (role changes admin-only) |
| `saved_products` | None | Own rows only | Own rows only | Own rows only |
| `notifications` | None | Own rows; mark read | Send via server function | Send via server function |
| `user_reports` | None | Insert own; read own | Read/update status | Full |
| `advertisements` | Read active, labelled sponsored | Read active | Read | Read/write |
| `audit_logs` | None | None | Insert via server/admin actions; read own actions (optional) | Read all |

Implementation notes ⏳:
- Add a `security definer` role-check helper (e.g. `is_moderator()`, `is_admin()`) reading `user_profiles.role`, with `search_path` locked down; avoid recursive RLS on `user_profiles`.
- Prevent self-promotion: profile update policy/trigger must reject `role` changes by non-admins; new profiles default to `user` via sign-up trigger; only the owner (via dashboard/server) grants the first admin.
- Add foreign keys: `user_profiles.id → auth.users.id`, `price_reports.contributor_id → auth.users.id`, similarly verifier/reporter/user ids, with deliberate `on delete` behaviour (see §7).
- Validate in the database, not just the UI: `price_ngn > 0` ✅, `quantity > 0` ✅, plus sane upper bounds, unit allow-list, note length limit, and rate limits on submissions/reports (server-side) to slow spam and fake-price flooding.
- Storage buckets (product/market images later): public-read only for approved images; uploads restricted to admin/moderator; scan/limit file type and size.

RLS test cases are in `TESTING.md` §5 — they are a launch gate, not optional.

---

## 6. Retention (proposed — confirm with adviser, then publish in the policy)

| Data | Keep | Then |
|---|---|---|
| Price reports | Public while `community_reported`/`verified` and within 14-day expiry | Mark `expired`; keep anonymised/aggregated history only if the policy says so |
| Rejected/pending reports | Short moderation window (e.g. 90 days) for abuse review | Delete or anonymise |
| Account/profile | While account is active | Delete on account deletion (§7) |
| Saved products, notifications | While account is active / until read + short window | Delete with account |
| User reports & audit logs | Defined moderation/accountability window (e.g. 12 months) | Delete/anonymise; keep only what law requires |
| Support/privacy requests | As needed to prove handling | Delete per schedule |
| Backups | Provider backup cycle | Deletions propagate as backups rotate; say so honestly in the policy |

Do not promise instant deletion from backups you do not control; promise the process and timeframe you can actually meet.

---

## 7. Account & data deletion ⏳ (build before store submission)

**In-app flow (target):** Profile → Settings → Delete account → explain what will be deleted vs anonymised → re-authenticate (password/OTP) → confirm → server-side deletion → sign out everywhere.

**Web flow (target):** a public page (on the Vercel site) explaining how to request deletion without the app, with identity verification proportionate to the risk.

**Server-side implementation:** a Supabase Edge Function using the `service_role` key (server-only) that:
1. Verifies the caller's auth token and that they are deleting **their own** account.
2. Deletes/anonymises personal rows: profile, saved products, notifications; for price reports, either delete them or strip `contributor_id`/note so market history is not tied to a person — choose one approach, state it in the privacy policy, and apply it consistently.
3. Deletes the Supabase Auth user.
4. Writes a minimal audit record (that a deletion occurred, without keeping the deleted personal data).
5. Returns confirmation; the app clears local cache (Hive/`localStorage`) and signs out.

Also handle: moderator/admin accounts (owner approval), users with open abuse investigations or legal holds (explain any delay/refusal and the NDPC complaint right), and export-before-delete (offer a copy of their data first).

Prototype ✅/🟡: "Delete my local data" clears the demo's `localStorage` on that device. That satisfies nobody's store or NDPA requirement by itself — it is only the demo equivalent.

---

## 8. Abuse, fake prices, and moderation security

- New submissions start `pending` and are invisible to the public until verified/community-approved (production rule; prototype currently shows pending locally — fix on wiring).
- Moderators verify against evidence (market visit, trusted reporter history, matching independent reports); record decision + reason in `price_verifications` and `audit_logs`.
- Rate-limit submissions/reports per account and device/IP at the server; flag duplicate product+market+price bursts; shadow-review repeat offenders; ban accounts that submit deliberate fake prices (terms must allow this).
- "Report wrong price" on every price ✅ (prototype) → `user_reports` queue ⏳ with SLA for review.
- Admin accounts: unique strong passwords, 2FA, least privilege (moderator ≠ admin), no shared logins, prompt removal when a helper leaves.
- Never seed fake prices for demos, screenshots, or store review. Use honest empty states or clearly labelled test data in a separate test project.

---

## 9. Incident response (simple plan)

1. **Contain:** rotate leaked keys/passwords, revoke sessions, disable compromised admin, pause sign-ups/submissions if needed.
2. **Assess:** what data, whose, how many, is it still exposed? Check Supabase/Auth/audit logs.
3. **Notify:** follow NDPA/NDPC breach-notification duties and timelines as advised by your professional; inform affected users in plain language when required; notify stores/providers if their rules require it.
4. **Fix & record:** patch RLS/code, re-run `TESTING.md` §5, write down cause and lessons, update this document.

Keep provider support contacts and account recovery methods up to date; test that the owner can regain Supabase/GitHub/Vercel/Google/Apple access without any single phone.

---

## 10. Launch privacy checklist

- [ ] Privacy Policy + Terms published at public URLs, linked in app/web/stores, with controller identity, purposes, lawful bases, retention, rights, NDPC complaint route, processor/cross-border disclosure, privacy contact.
- [ ] RLS on **every** table; matrix in §5 implemented and tested (`TESTING.md` §5).
- [ ] Role self-promotion impossible; first admin granted server-side only.
- [ ] 2FA on Supabase, GitHub, Vercel, Google, Apple, AdMob accounts. 🔑
- [ ] No `service_role` key or other secret in app/web/repo/logs.
- [ ] In-app + web account deletion working end-to-end on a test account.
- [ ] Data export/access request process tested with a dummy request.
- [ ] Play Data safety + Apple privacy labels match actual collection (including AdMob when live).
- [ ] Consent flows (notifications, ads) respect choices; withdrawal works.
- [ ] Retention jobs (price expiry, old pending/rejected cleanup) scheduled and monitored. ⏳
- [ ] Professional review of policy/terms and NDPC obligations completed. 💳 (advice may cost money — budget for it)
