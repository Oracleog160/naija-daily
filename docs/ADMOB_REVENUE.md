# NAIJA DAILY — AdMob & Revenue Plan

Owner: **ORACLE OG PROCONNECT HUB**.

> **No fake earnings.** NAIJA DAILY has no AdMob account wired, no ads SDK in the code, no store listing, and no users yet — so it has **₦0 ad revenue** today. This document explains how ads *would* work and how to judge real numbers later. Any figure below marked "illustrative" is arithmetic to show the formula, **not a forecast or a promise**. Ad income depends on real users, countries, advertiser demand, ad formats, and Google's policies — nobody can guarantee it.

> Status key: ✅ done in files · 🟡 partial · ⏳ planned · 🔑 needs owner account/keys · 💳 paid / ID.

---

## 1. Current state

| Item | Status |
|---|---|
| AdMob account | ⏳ not created/wired in this project 🔑 |
| Ads SDK (`google_mobile_ads`) in `flutter/pubspec.yaml` | ❌ not present |
| Ad unit IDs / app IDs in code | ❌ none |
| `app-ads.txt` on a developer website | ⏳ not published |
| Sponsored-listings table (`advertisements`) | 🟡 table exists in schema; no UI, no advertisers |
| Revenue | **₦0** — nothing is monetised |

Ads come **after** the app works and is listed in a store. Putting ads into an empty or broken app earns nothing and annoys the first users you need for price submissions.

---

## 2. How AdMob works (plain language)

1. You create an AdMob account and register your app.
2. You create **ad units** (banner, interstitial, rewarded, native) and put their IDs in the app via the Google Mobile Ads SDK.
3. Advertisers bid to show ads to your users; Google serves the ads and keeps a share.
4. You earn based on impressions/clicks and advertiser demand — commonly summarised as **eCPM** (effective earnings per 1,000 impressions).
5. Google finalises earnings monthly and pays by bank transfer **only after** identity/address/tax verification and after your balance reaches the payment threshold.

Official starting points: [AdMob getting started guide](https://support.google.com/admob/answer/15948559) and [Steps to getting paid](https://support.google.com/admob/answer/3001017). Always follow the current official pages over any blog (including this doc) if they differ.

---

## 3. Setup steps (owner, phone-friendly) 🔑 💳/ID

Do these only when the app is near store release:

1. **Use the long-term Google account** (the same one that owns Play Console, ideally) at **admob.google.com**. Choose your real country of residence (Nigeria) and account type carefully — the payments country generally cannot be changed later.
2. **Add payment details early:** legal name, address, and bank account in the **same name**. Google states your account is not ready to monetise, and the app won't be reviewed for monetisation eligibility, until payment information is added.
3. **Add the app** in AdMob and link it to the Google Play (and later App Store) listing. The app must pass Google's **app readiness review** and be linked to a supported store before ads fully serve.
4. **Create ad units** (start with one banner + maybe one interstitial; see §5). Keep IDs out of public screenshots; they are not passwords, but treat account access as sensitive.
5. **Publish `app-ads.txt`:** AdMob gives you a line containing your publisher ID. Publish it as a plain-text file at the **root of the developer website** named in your store listing (e.g. `https://your-domain/app-ads.txt`). Without verified `app-ads.txt`, ad serving can be limited and revenue put at risk. This needs a website/domain you control (the Vercel site can host the file once the domain/developer-website setup is decided — confirm the exact URL AdMob expects).
6. **Integrate the SDK** ⏳ (developer task): add `google_mobile_ads`, initialise at app start, add the AdMob app ID to Android/iOS config, implement consent (UMP) flow, and use **Google test ad IDs** in all test builds. Real IDs only in release builds.
7. **Declare ads honestly** in Play Console (ads declaration + Data safety) and App Store Connect (privacy labels). Update the Privacy Policy to name Google AdMob as a processor/partner.
8. **Verify identity/address/tax** when prompted (see §6) so payout is not blocked later.

---

## 4. Revenue maths (illustrative only)

Formula:

```
Estimated earnings ≈ (ad impressions ÷ 1,000) × eCPM
```

Illustrative arithmetic — **not** expected earnings for NAIJA DAILY:

| Impressions in a month | If eCPM were $0.50 | If eCPM were $1.00 | If eCPM were $3.00 |
|---:|---:|---:|---:|
| 10,000 | $5 | $10 | $30 |
| 100,000 | $50 | $100 | $300 |
| 1,000,000 | $500 | $1,000 | $3,000 |

Reality checks:
- eCPM varies widely by country, season, format, placement, and advertiser demand; Nigerian traffic often earns lower eCPMs than US/EU traffic. Do not budget on the highest column.
- Impressions require **active users opening the app repeatedly**. Downloads alone earn nothing.
- Earnings shown in AdMob during the month are **estimates**; invalid traffic is deducted at finalisation.
- Naira received depends on the exchange rate and bank charges on the day of payment.
- Until the balance reaches the payment threshold, earnings simply roll over — $10 of earnings is not $10 in the bank.

**Sensible expectation setting:** treat AdMob as a small, slow supplement that only matters after PriceCheck has daily users. The first financial goal is covering running costs (store fees, domain, data), not salary-level income.

---

## 5. Ad formats and placement rules

| Format | Use in NAIJA DAILY | Rules |
|---|---|---|
| Banner | Bottom of browse/compare screens | Never cover prices, buttons, or the submit form; leave safe spacing. |
| Interstitial (full-screen) | Rarely — e.g. after completing a submission, with frequency cap | Never on app open, never mid-task, never more than the cap; easy to close. |
| Rewarded | Optional future extra (e.g. unlock a price-history view) | User chooses to watch; reward must actually be granted; never gate core prices behind ads. |
| Native | In feed-style lists, styled to match | Must still be clearly labelled as an ad. |

**Trust rules (non-negotiable):**
- Ads and sponsored listings are **labelled** and never inserted into the verified price ranking as if they were cheapest prices.
- No ads that imitate system warnings, fake download buttons, or misleading price claims; block sensitive categories in AdMob controls where appropriate for a family/general audience.
- Never encourage clicks ("tap the ad to support us" is prohibited), never click your own ads, never use bots/fake traffic — **invalid traffic can get the account banned and earnings withheld**.
- Respect consent choices; users who decline personalised ads still get a working app.
- Keep ads light for low-end phones and expensive data: limit formats, avoid heavy auto-playing placements on data screens.

---

## 6. Getting paid (thresholds and verification)

Based on Google's published process (confirm current values in your account — thresholds are in USD or local equivalent):

1. **~US$10 earnings:** identity/address verification begins; you may be asked for government ID and Google mails a **PIN letter** to your payment address to enter in AdMob. Use an address where you can actually receive post, and act within the deadlines Google sets.
2. **Tax information:** complete the tax form Google requests for your situation; incomplete tax info can hold payments.
3. **Payment method:** add bank details; the bank account name should match the payee name exactly. Confirm which payment methods Google offers for Nigeria in your own payments profile rather than assuming.
4. **US$100 payment threshold:** if your finalised balance reaches the threshold and there are no holds, payment is issued in the monthly cycle (around the 21st of the following month). Below the threshold, the balance rolls over.
5. **Bank charges / FX:** intermediary or receiving-bank fees and conversion rates can reduce the naira amount. Record gross earnings, fees, and net received for your accounts/tax.

Keep records for tax purposes and take advice on Nigerian tax treatment of foreign ad income as amounts grow. Do not use another person's bank account or identity for AdMob — mismatches cause holds and bans.

---

## 7. Other revenue options (⏳ later, in order of fit)

| Option | Fit | Guardrails |
|---|---|---|
| Direct sponsored listings (`advertisements` table 🟡) | Local businesses pay for labelled placement | Label "Sponsored"; never alter verified rankings; written rates; no fake scarcity |
| Featured market/vendor profiles | Markets/shops pay for richer profile | Clearly marked; prices still verified the same way |
| Premium user features | e.g. price-history charts, multi-market alerts | Core price checking stays free; store billing rules apply (Play/Apple fees) |
| Partnerships (e.g. Oracle OG Pro Connect services) | Cross-promote own services | Label own promotions; don't disguise as independent results |
| Selling user data | ❌ Never | Breaks trust and NDPA duties (see `SECURITY_PRIVACY.md`) |

None of these exist yet. Do not sell sponsorships against traffic you do not have; first prove daily users and verified-price coverage in a few markets.

---

## 8. Metrics to watch (once live)

- Daily/weekly active users, submissions per day, % verified, markets with fresh prices (product health first).
- Ad impressions per active user, eCPM by format/country, fill rate, invalid-traffic deductions.
- Retention after ads launch (if retention drops, reduce ad load).
- Revenue vs costs monthly: store fees amortised, domain, Supabase/Vercel plan, data/transport for verification, tax.

Review monthly; change one placement at a time so you can see cause and effect.

## 9. Launch checklist for ads

- [ ] App listed on Play (and App Store when ready); AdMob app linked to the store listing.
- [ ] Payment profile complete with matching legal/bank names. 🔑
- [ ] `app-ads.txt` published and verified in AdMob.
- [ ] SDK integrated with consent flow; test IDs in test builds, real IDs only in release. ⏳
- [ ] Privacy Policy, Play Data safety, Apple privacy labels updated for ads.
- [ ] Placements follow §5 trust rules; frequency caps set.
- [ ] Owner and helpers briefed: never click own ads, never incentivise clicks.
- [ ] Earnings expectations set honestly — supplement, not salary, until proven otherwise.
