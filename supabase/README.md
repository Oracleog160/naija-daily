# NAIJA DAILY — Supabase setup (phone-friendly)

You can do all of this from your phone browser. No laptop needed.
Free tier is enough to start; no card is needed for the free plan.
Nothing here publishes anything — it only creates your private backend.

## 1. Create the project (about 3 minutes)

1. Open **supabase.com** in your phone browser and sign in (GitHub or email).
2. Tap **New project**.
3. Name: `naija-daily`. Choose a strong database password and save it
   somewhere safe (you will rarely need it, but do not lose it).
4. Region: pick the closest to Nigeria offered (e.g. EU West / London).
5. Plan: **Free**. Tap **Create new project** and wait ~2 minutes.

## 2. Create all the tables

1. In your project, tap the **SQL Editor** icon (left menu; on a phone it
   may be under the ☰ menu).
2. Tap **New query**.
3. Open `schema.sql` from this folder, copy **the whole file**, and paste
   it into the editor.
   - Tip: if pasting the whole file is hard on your phone, upload this
     folder to GitHub first, open `schema.sql` there, tap **Raw**, then
     select-all/copy. Or paste it in 3–4 chunks, top to bottom — the file
     is written so chunks run in order.
4. Tap **Run**. You should see “Success. No rows returned”.
5. Running it again is safe — it will not duplicate anything.

What you just created: states, categories and product names (structure
only), plus tables for prices, jobs, services, vendors, marketplace,
private budget, AI chats, notifications, reports, ads and audit logs —
all protected by Row Level Security.

**No fake data:** there are zero prices, zero jobs, zero listings and
zero markets until real people add them and an admin verifies them.

## 3. Check it worked

In SQL Editor, run each of these and check the numbers:

```sql
select count(*) from public.states;    -- expect 37
select count(*) from public.products;  -- expect 52 (names/units only)
select count(*) from public.price_reports; -- expect 0 (no fake prices)
select count(*) from public.jobs;          -- expect 0 (no fake jobs)
```

Then open **Table Editor** — you should see all the tables listed.

## 4. Turn on email sign-in

1. Go to **Authentication → Providers → Email**: make sure it is enabled.
2. For testing, you may turn **off** “Confirm email” so sign-ups work
   instantly. Turn it back **on** before public launch.
3. Optional later: Google sign-in under the same Providers page (needs a
   Google Cloud OAuth client — do this when you have a laptop session).

## 5. Get your two app keys

1. Go to **Project Settings → API** (or **Data API**).
2. Copy the **Project URL** — looks like `https://abcdefgh.supabase.co`.
3. Copy the **anon / publishable key** (the long one labelled `anon`).

> ⚠️ Never copy the **service_role** key into the app, a website, GitHub
> or a chat. It bypasses all security rules. The app only ever needs the
> Project URL + anon key.

## 6. Connect the Flutter app

The keys are passed at build/run time, never saved in code:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
```

No laptop? Use a browser Flutter environment (FlutLab, Zapp.run or GitHub
Codespaces), open the `flutter/` folder, and put the same two
`--dart-define` values in its run/build settings. Without them the app
still opens and shows honest empty states with a “backend not configured”
banner — it never invents prices.

## 7. Make yourself admin

1. Run the app (or use Authentication → Users → Add user) and sign up
   once with your own email.
2. Back in **SQL Editor**, run this with your email:

```sql
update public.user_profiles set role = 'admin'
where id = (select id from auth.users where email = 'YOU@example.com');
```

3. Sign out and back in in the app. The **Admin** screen will now show
   the pending-price moderation queue. (Budget and AI tables stay
   private even from admins — by design.)

## 8. Add your first real market

Prices need a verified market. Either:

- **In the app:** sign in, Submit a price, choose “Market not listed?
  Suggest it”, type the real market name. It stays hidden until you
  activate it, or
- **In SQL Editor** (replace with the real market you have verified):

```sql
insert into public.markets (name, state_id, is_active)
values ('REAL MARKET NAME', 25, true);  -- 25 = Lagos; see states table
```

Then submit a real price you personally saw, approve it in the Admin
screen, and it appears publicly labelled **Verified**. Community prices
need 3 different people confirming before they show as
**Community reported**. Prices expire after 14 days.

## 9. Optional extras (later)

- **Price expiry job:** Database → Extensions → enable `pg_cron`, then run
  the commented `cron.schedule(...)` line near
  `expire_old_price_reports()` in `schema.sql`.
- **Image uploads:** uncomment the storage-bucket block at the end of
  `schema.sql`, then set upload policies in Storage → Policies.
- **AI assistant:** needs a Supabase Edge Function holding the AI API key
  server-side. Do not put an AI key in the app.

## Troubleshooting

| Problem | Fix |
|---|---|
| “relation … does not exist” | You ran only part of the file. Run it again from the top, in order. |
| Sign-up does nothing | Check Authentication → Providers → Email is enabled; check “Confirm email” setting (step 4). |
| App shows empty lists | Keys missing/wrong (step 6), or simply no real data yet — that is correct at the start. |
| “Only an admin can change roles” | Run the step-7 update in the SQL Editor, not from the app. |
| Price submitted but not public | It is **pending**. Approve it in the app Admin screen or wait for 3 community confirmations. |
