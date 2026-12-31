# NAIJA DAILY — One App. Everyday Solutions. 🇳🇬

**Owner:** ORACLE OG PROCONNECT HUB

NAIJA DAILY will help Nigerians solve everyday problems from one phone app.
The first service is **NAIJA PRICECHECK**: compare food and household prices
market by market, so you know the price before you go.

**Our promise: no fake prices.** The app starts with no prices at all.
Every price you will ever see comes from a real person who submitted it,
shows the date it was reported, and is clearly labelled
**Pending**, **Community reported**, or **Verified**.
Old prices expire instead of pretending to be current.

---

## What works today ✅

- **Web app** (`index.html`, identical copy in `web-prototype/index.html`) —
  a phone-first preview you can open in a browser with all modules working
  on-device: PriceCheck (compare same product/same unit, market directory,
  submit price, Pending / Community reported / Verified / Rejected statuses),
  Jobs, Services & artisans, Marketplace & vendors (post → admin approval →
  public), private on-device Budget, a clearly labelled AI-assistant
  placeholder (not connected, not verified), auth screens, notifications,
  settings, profile, saved items, an admin moderation dashboard, and
  English / Yorùbá / Igbo / Hausa UI strings. It lists 20 starter products,
  18 well-known markets (directory only — no prices attached) and all
  36 states + FCT. No fake prices, jobs or listings: every list starts
  empty and fills only from user submissions in browser storage.
  - ⚠️ In this preview, anything you enter stays **only on your own phone**
    (browser storage). It is for testing the idea, not yet the live service.
- **Database design** (`supabase/schema.sql`) — the full table structure for
  states, markets, products, price reports, verification, saved products,
  notifications, reports, and admin audit logs, with security rules started.
- **Flutter app shell** (`flutter/`) — the starting point for the real
  Android/iPhone app: theme, bottom tabs, and database connection code.

## What is not ready yet ⏳ (honest list)

- The web preview is **not connected to a live database** yet, and its
  sign-in and admin screens are demos on your device only.
- The Flutter app has **no real screens yet** — tabs and placeholder only.
- Nothing is published: no live website deployment, no Google Play or
  App Store listing, no ads, no users, and no revenue yet.
- Jobs, Services, Marketplace and Budget work in the web preview on your
  device only; they are not yet connected to a live shared database, so
  posts are not visible to other people yet. The AI assistant is a labelled
  placeholder guide, not a connected AI.

## Your next steps (phone only, in order)

1. **Create the free Supabase project** and run `supabase/schema.sql`
   once in its SQL Editor. Keep the project URL and anon key safe;
   never share the `service_role` secret key with anyone.
2. **Put this folder on GitHub** as `Oracleog160/naija-daily`.
3. **Publish the web preview on Vercel** (account `ademolaakinboye`)
   from that GitHub repo, and test it on your phone.
4. **Connect the web version to Supabase** so real accounts and real
   price submissions work, with the security rules completed and tested.
5. **Build the Flutter screens**, test with real traders and shoppers,
   then prepare for the stores.

Full step-by-step instructions: [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md).

## Money and ID needed later 💳 (not needed to start)

| Item | Cost |
|---|---|
| Supabase, GitHub, Vercel | Free tiers to start |
| Google Play developer account | US$25 one-time + government ID |
| Apple Developer Program | US$99 per year + identity verification |
| AdMob (ads) | No joining fee; ID, address PIN, tax and bank verification before payout |

Pay these only when the app is ready for testers. Ad income is **not
guaranteed** — it depends on real daily users. See
[`docs/ADMOB_REVENUE.md`](docs/ADMOB_REVENUE.md) for honest expectations.

## Documents in this folder

| Document | What it covers |
|---|---|
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | How the system is built, what exists vs planned, price rules |
| [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md) | Phone-only setup: Supabase, GitHub, Vercel, Flutter, Play, Apple, AdMob |
| [`docs/SECURITY_PRIVACY.md`](docs/SECURITY_PRIVACY.md) | Nigerian data protection (NDPA), security rules, account deletion |
| [`docs/ADMOB_REVENUE.md`](docs/ADMOB_REVENUE.md) | How ads and revenue would work — no fake earnings |
| [`docs/TESTING.md`](docs/TESTING.md) | Checklists to prove each feature works on a real phone |
| [`docs/ROADMAP.md`](docs/ROADMAP.md) | Phases from preview to stores to new modules |

## Folder guide

```
naija-daily/
├── index.html          ← web prototype (open in a phone browser)
├── web-prototype/      ← identical copy of the prototype
├── vercel.json         ← website hosting settings
├── docs/               ← the documents above
├── supabase/
│   └── schema.sql      ← database structure (no prices inside, by design)
└── flutter/            ← Android/iPhone app starting point
```

## Rules we will not break

1. **No invented prices** — ever, including for demos and store screenshots.
2. **Compare like with like** — same product, same unit, same quantity.
3. **Sponsored is labelled** — paid placement never disguises itself as
   the cheapest verified price.
4. **User data stays private** — minimum collection, real deletion,
   security enforced in the database.
5. **Honest reporting** — done, partial, and planned are always labelled
   as such in these documents.
