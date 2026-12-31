-- =====================================================================
-- NAIJA DAILY — Supabase schema (PostgreSQL + Row Level Security)
-- Owner: ORACLE OG PROCONNECT HUB
--
-- HOW TO RUN: Supabase dashboard -> SQL Editor -> paste this whole file
-- -> Run. It is idempotent: running it again does not duplicate seeds
-- or break existing tables. See supabase/README.md for phone steps.
--
-- GOLDEN RULE: no fake data. This file seeds ONLY structure: states,
-- categories and product names/units. It seeds NO prices, NO jobs,
-- NO services, NO listings, NO vendors and NO markets. Real prices
-- appear only from community submissions (labelled) or admin-verified
-- reports; real markets/jobs/listings are added and verified by people.
--
-- SECURITY: the app uses only the anon/publishable key. RLS is enabled
-- on every table. The service_role key bypasses RLS and must never be
-- put in the app, a website, or GitHub.
-- =====================================================================

create extension if not exists pgcrypto;
create extension if not exists pg_trgm;   -- fast name/title search

-- ---------------------------------------------------------------- enums
do $$ begin
  create type public.price_status as enum
    ('pending','community_reported','verified','rejected','expired');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.listing_status as enum
    ('draft','pending','approved','rejected','expired','closed');
exception when duplicate_object then null; end $$;

-- ============================================================ geography
create table if not exists public.states (
  id   int primary key,
  name text unique not null,
  code text unique
);

create table if not exists public.cities (
  id       uuid primary key default gen_random_uuid(),
  state_id int not null references public.states(id),
  name     text not null,
  is_active boolean not null default true,
  unique (state_id, name)
);

-- Market categories are structure only (e.g. "Foodstuff market").
create table if not exists public.market_categories (
  id   uuid primary key default gen_random_uuid(),
  name text unique not null,
  icon text
);

-- Real markets are added by admins, or suggested by signed-in users
-- (is_active=false until an admin verifies the market exists).
create table if not exists public.markets (
  id          uuid primary key default gen_random_uuid(),
  category_id uuid references public.market_categories(id),
  city_id     uuid references public.cities(id),
  state_id    int references public.states(id),
  name        text not null,
  address     text,
  lat         double precision check (lat between -90 and 90),
  lng         double precision check (lng between -180 and 180),
  is_active   boolean not null default false,
  created_by  uuid references auth.users(id) on delete set null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- =============================================================== catalog
create table if not exists public.product_categories (
  id   uuid primary key default gen_random_uuid(),
  name text unique not null,
  icon text,
  sort_order int not null default 0
);

create table if not exists public.products (
  id          uuid primary key default gen_random_uuid(),
  category_id uuid references public.product_categories(id),
  name        text not null,
  default_unit text not null,          -- e.g. 'paint bucket', 'derica', 'kg'
  image_url   text,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  unique (name, default_unit)
);

-- ================================================================= users
-- One row per auth.users account, created by trigger on signup.
create table if not exists public.user_profiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  phone        text,
  avatar_url   text,
  state_id     int references public.states(id),
  city_id      uuid references public.cities(id),
  language     text not null default 'en'
               check (language in ('en','yo','ig','ha')),
  role         text not null default 'user'
               check (role in ('user','vendor','moderator','admin')),
  is_active    boolean not null default true,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

-- ============================================================ PriceCheck
create table if not exists public.price_reports (
  id             uuid primary key default gen_random_uuid(),
  product_id     uuid not null references public.products(id),
  market_id      uuid not null references public.markets(id),
  price_ngn      numeric(12,2) not null check (price_ngn > 0),
  quantity       numeric(10,2) not null default 1 check (quantity > 0),
  unit           text not null,
  status         public.price_status not null default 'pending',
  contributor_id uuid references auth.users(id) on delete set null,
  note           text,
  photo_url      text,
  submitted_at   timestamptz not null default now(),
  expires_at     timestamptz not null default now() + interval '14 days',
  updated_at     timestamptz not null default now()
);

create table if not exists public.price_verifications (
  id              uuid primary key default gen_random_uuid(),
  price_report_id uuid not null references public.price_reports(id) on delete cascade,
  verifier_id     uuid references auth.users(id) on delete set null,
  decision        public.price_status not null,
  reason          text,
  created_at      timestamptz not null default now(),
  unique (price_report_id, verifier_id)
);

create table if not exists public.saved_products (
  user_id    uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, product_id)
);

create table if not exists public.saved_markets (
  user_id    uuid not null references auth.users(id) on delete cascade,
  market_id  uuid not null references public.markets(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, market_id)
);

-- "Tell me when garri in Mile 12 changes" — owner-only.
create table if not exists public.price_alerts (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  market_id  uuid references public.markets(id) on delete cascade,
  is_active  boolean not null default true,
  created_at timestamptz not null default now(),
  unique (user_id, product_id, market_id)
);

-- ================================================================== jobs
create table if not exists public.job_categories (
  id   uuid primary key default gen_random_uuid(),
  name text unique not null,
  icon text
);

-- No seeded jobs. Employers post; status starts pending; an admin
-- approves before a job is public. Salary stays NULL = "Not stated".
create table if not exists public.jobs (
  id             uuid primary key default gen_random_uuid(),
  category_id    uuid references public.job_categories(id),
  employer_id    uuid references auth.users(id) on delete set null,
  company_name   text,
  title          text not null,
  description    text,
  location_text  text,
  state_id       int references public.states(id),
  city_id        uuid references public.cities(id),
  job_type       text check (job_type in
                   ('full_time','part_time','contract','internship','remote','gig')),
  salary_min_ngn numeric(14,2) check (salary_min_ngn >= 0),
  salary_max_ngn numeric(14,2) check (salary_max_ngn >= 0),
  application_url text,
  contact_email  text,
  status         public.listing_status not null default 'pending',
  expires_at     timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  check (salary_max_ngn is null or salary_min_ngn is null
         or salary_max_ngn >= salary_min_ngn)
);

create table if not exists public.job_applications (
  id         uuid primary key default gen_random_uuid(),
  job_id     uuid not null references public.jobs(id) on delete cascade,
  applicant_id uuid not null references auth.users(id) on delete cascade,
  cover_note text,
  status     text not null default 'submitted'
             check (status in ('submitted','reviewed','shortlisted','rejected','hired')),
  created_at timestamptz not null default now(),
  unique (job_id, applicant_id)
);

create table if not exists public.saved_jobs (
  user_id    uuid not null references auth.users(id) on delete cascade,
  job_id     uuid not null references public.jobs(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, job_id)
);

-- ================================================ vendors/services/market
-- One vendor profile powers both Services and Marketplace listings.
create table if not exists public.vendors (
  id            uuid primary key default gen_random_uuid(),
  owner_id      uuid not null references auth.users(id) on delete cascade,
  business_name text not null,
  description   text,
  phone         text,
  whatsapp      text,
  location_text text,
  state_id      int references public.states(id),
  city_id       uuid references public.cities(id),
  logo_url      text,
  is_verified   boolean not null default false,  -- admin sets this only
  is_active     boolean not null default true,
  rating_avg    numeric(3,2) check (rating_avg between 0 and 5),
  review_count  int not null default 0,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (owner_id, business_name)
);

create table if not exists public.service_categories (
  id   uuid primary key default gen_random_uuid(),
  name text unique not null,
  icon text
);

create table if not exists public.service_listings (
  id             uuid primary key default gen_random_uuid(),
  vendor_id      uuid not null references public.vendors(id) on delete cascade,
  category_id    uuid references public.service_categories(id),
  title          text not null,
  description    text,
  location_text  text,
  state_id       int references public.states(id),
  price_from_ngn numeric(14,2) check (price_from_ngn >= 0),  -- NULL = not stated
  image_url      text,
  status         public.listing_status not null default 'pending',
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create table if not exists public.service_requests (
  id           uuid primary key default gen_random_uuid(),
  listing_id   uuid references public.service_listings(id) on delete set null,
  vendor_id    uuid references public.vendors(id) on delete set null,
  requester_id uuid not null references auth.users(id) on delete cascade,
  message      text not null,
  status       text not null default 'open'
               check (status in ('open','accepted','declined','completed','cancelled')),
  created_at   timestamptz not null default now()
);

create table if not exists public.marketplace_categories (
  id   uuid primary key default gen_random_uuid(),
  name text unique not null,
  icon text
);

create table if not exists public.marketplace_listings (
  id            uuid primary key default gen_random_uuid(),
  vendor_id     uuid references public.vendors(id) on delete set null,
  seller_id     uuid references auth.users(id) on delete set null,
  category_id   uuid references public.marketplace_categories(id),
  title         text not null,
  description   text,
  price_ngn     numeric(14,2) check (price_ngn >= 0),  -- NULL = not stated
  condition     text check (condition in ('new','used')),
  location_text text,
  state_id      int references public.states(id),
  city_id       uuid references public.cities(id),
  image_url     text,
  status        public.listing_status not null default 'pending',
  expires_at    timestamptz,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create table if not exists public.listing_images (
  id         uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.marketplace_listings(id) on delete cascade,
  image_url  text not null,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.marketplace_enquiries (
  id         uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.marketplace_listings(id) on delete cascade,
  buyer_id   uuid not null references auth.users(id) on delete cascade,
  message    text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.saved_listings (
  user_id    uuid not null references auth.users(id) on delete cascade,
  listing_id uuid not null references public.marketplace_listings(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

-- Reviews for vendors (services + marketplace). One review per user/vendor.
create table if not exists public.reviews (
  id         uuid primary key default gen_random_uuid(),
  vendor_id  uuid not null references public.vendors(id) on delete cascade,
  reviewer_id uuid not null references auth.users(id) on delete cascade,
  rating     int not null check (rating between 1 and 5),
  comment    text,
  status     public.listing_status not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (vendor_id, reviewer_id)
);

-- ==================================================== budget (PRIVATE)
-- Owner-only by RLS. Nobody else — not other users, not the public —
-- can read these rows. Admin policy below deliberately EXCLUDES budget
-- and AI tables: the owner's money and chats stay the owner's.
create table if not exists public.budget_categories (
  id      uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name    text not null,
  kind    text not null check (kind in ('income','expense')),
  unique (user_id, name, kind)
);

create table if not exists public.budget_entries (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  category_id uuid references public.budget_categories(id) on delete set null,
  category    text,                       -- free-text label from the app
  kind        text not null check (kind in ('income','expense')),
  title       text not null,
  amount_ngn  numeric(14,2) not null check (amount_ngn > 0),
  entry_date  date not null default current_date,
  note        text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.budget_goals (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users(id) on delete cascade,
  title         text not null,
  target_ngn    numeric(14,2) not null check (target_ngn > 0),
  saved_ngn     numeric(14,2) not null default 0 check (saved_ngn >= 0),
  target_date   date,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- =========================================================== AI (PRIVATE)
-- AI answers are labelled AI in the app and must never invent prices.
-- Conversations/messages/logs are owner-only.
create table if not exists public.ai_conversations (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users(id) on delete cascade,
  title      text,
  language   text not null default 'en' check (language in ('en','yo','ig','ha')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.ai_messages (
  id              uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.ai_conversations(id) on delete cascade,
  role            text not null check (role in ('user','assistant','system')),
  content         text not null,
  created_at      timestamptz not null default now()
);

create table if not exists public.ai_usage_logs (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid references auth.users(id) on delete set null,
  model         text,
  prompt_tokens int,
  completion_tokens int,
  created_at    timestamptz not null default now()
);

-- ============================================ notifications/reports/ads
create table if not exists public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users(id) on delete cascade,
  title      text not null,
  body       text,
  data       jsonb not null default '{}'::jsonb,
  is_read    boolean not null default false,
  created_at timestamptz not null default now()
);

-- Abuse reports against any content type.
create table if not exists public.user_reports (
  id              uuid primary key default gen_random_uuid(),
  reporter_id     uuid references auth.users(id) on delete set null,
  target_type     text not null check (target_type in
                    ('price_report','job','service_listing',
                     'marketplace_listing','vendor','review','market')),
  target_id       uuid not null,
  price_report_id uuid references public.price_reports(id) on delete set null,
  reason          text not null,
  status          text not null default 'open'
                  check (status in ('open','reviewing','resolved','dismissed')),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

-- House ads / sponsored slots. The app labels these "Sponsored".
-- (AdMob, if added later, is separate and needs its own account.)
create table if not exists public.advertisements (
  id           uuid primary key default gen_random_uuid(),
  advertiser_id uuid references auth.users(id) on delete set null,
  title        text not null,
  body         text,
  image_url    text,
  link_url     text,
  placement    text not null default 'home'
               check (placement in ('home','explore','jobs','services','marketplace')),
  is_sponsored boolean not null default true,
  is_active    boolean not null default false,  -- admin activates
  starts_at    timestamptz,
  ends_at      timestamptz,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id         uuid primary key default gen_random_uuid(),
  actor_id   uuid references auth.users(id) on delete set null,
  action     text not null,
  entity     text not null,
  entity_id  uuid,
  details    jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- Feature flags / app settings an admin can flip without a release.
create table if not exists public.app_settings (
  key        text primary key,
  value      jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

-- ================================================================ indexes
create index if not exists idx_cities_state on public.cities(state_id);
create index if not exists idx_markets_city on public.markets(city_id) where is_active;
create index if not exists idx_markets_state on public.markets(state_id) where is_active;
create index if not exists idx_markets_name_trgm on public.markets using gin (name gin_trgm_ops);
create index if not exists idx_products_category on public.products(category_id) where is_active;
create index if not exists idx_products_name_trgm on public.products using gin (name gin_trgm_ops);
-- Comparison index: same product + unit + quantity, newest first.
create index if not exists idx_prices_compare
  on public.price_reports(product_id, unit, quantity, status, submitted_at desc);
create index if not exists idx_prices_market on public.price_reports(market_id, status);
create index if not exists idx_prices_pending
  on public.price_reports(submitted_at) where status = 'pending';
create index if not exists idx_prices_expiry
  on public.price_reports(expires_at) where status in ('community_reported','verified');
create index if not exists idx_verifications_report on public.price_verifications(price_report_id);
create index if not exists idx_jobs_public
  on public.jobs(created_at desc) where status = 'approved';
create index if not exists idx_jobs_title_trgm on public.jobs using gin (title gin_trgm_ops);
create index if not exists idx_jobs_employer on public.jobs(employer_id);
create index if not exists idx_applications_job on public.job_applications(job_id);
create index if not exists idx_applications_applicant on public.job_applications(applicant_id);
create index if not exists idx_vendors_owner on public.vendors(owner_id);
create index if not exists idx_vendors_name_trgm on public.vendors using gin (business_name gin_trgm_ops);
create index if not exists idx_services_public
  on public.service_listings(created_at desc) where status = 'approved';
create index if not exists idx_services_vendor on public.service_listings(vendor_id);
create index if not exists idx_services_title_trgm on public.service_listings using gin (title gin_trgm_ops);
create index if not exists idx_listings_public
  on public.marketplace_listings(created_at desc) where status = 'approved';
create index if not exists idx_listings_seller on public.marketplace_listings(seller_id);
create index if not exists idx_listings_title_trgm on public.marketplace_listings using gin (title gin_trgm_ops);
create index if not exists idx_listing_images_listing on public.listing_images(listing_id);
create index if not exists idx_reviews_vendor on public.reviews(vendor_id) where status = 'approved';
create index if not exists idx_budget_user_date on public.budget_entries(user_id, entry_date desc);
create index if not exists idx_ai_conversations_user on public.ai_conversations(user_id, updated_at desc);
create index if not exists idx_ai_messages_conversation on public.ai_messages(conversation_id, created_at);
create index if not exists idx_notifications_user
  on public.notifications(user_id, created_at desc) where not is_read;
create index if not exists idx_user_reports_open
  on public.user_reports(created_at) where status = 'open';
create index if not exists idx_ads_placement
  on public.advertisements(placement) where is_active;
create index if not exists idx_audit_entity on public.audit_logs(entity, entity_id, created_at desc);

-- ============================================================== functions
-- Role checks. SECURITY DEFINER so policies can read user_profiles
-- without recursive RLS. search_path is pinned for safety.
create or replace function public.app_role()
returns text language sql stable security definer set search_path = public as $$
  select role from public.user_profiles where id = auth.uid()
$$;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.app_role() = 'admin', false)
$$;

create or replace function public.is_moderator()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.app_role() in ('moderator','admin'), false)
$$;

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- Create a profile automatically when someone signs up.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.user_profiles (id, display_name)
  values (new.id, new.raw_user_meta_data ->> 'display_name')
  on conflict (id) do nothing;
  return new;
end $$;

-- Nobody promotes themselves: role changes need an admin (or the SQL
-- editor / service_role, where auth.uid() is null).
create or replace function public.guard_role_change()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.role is distinct from old.role
     and auth.uid() is not null
     and not public.is_admin() then
    raise exception 'Only an admin can change roles';
  end if;
  return new;
end $$;

-- Nobody approves their own content or verifies their own vendor/market:
-- privileged status/flag changes need a moderator/admin.
create or replace function public.guard_privileged_change()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  old_j jsonb := to_jsonb(old);
  new_j jsonb := to_jsonb(new);
begin
  if auth.uid() is null or public.is_moderator()
     or pg_trigger_depth() > 1 then  -- internal trigger updates
    return new;
  end if;
  if (new_j ->> 'status') is distinct from (old_j ->> 'status')
     and (new_j ->> 'status') in ('approved','verified','community_reported') then
    raise exception 'Only a moderator or admin can approve content';
  end if;
  if (new_j ->> 'is_verified') = 'true'
     and coalesce(old_j ->> 'is_verified','false') <> 'true' then
    raise exception 'Only a moderator or admin can verify';
  end if;
  if tg_table_name = 'markets'
     and (new_j ->> 'is_active') = 'true'
     and coalesce(old_j ->> 'is_active','false') <> 'true' then
    raise exception 'Only a moderator or admin can activate a market';
  end if;
  if tg_table_name = 'advertisements'
     and (new_j ->> 'is_active') = 'true'
     and coalesce(old_j ->> 'is_active','false') <> 'true' then
    raise exception 'Only a moderator or admin can activate an ad';
  end if;
  return new;
end $$;

-- Three distinct community confirmations promote a pending price to
-- community_reported (still labelled; only an admin marks verified).
create or replace function public.promote_community_price()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  confirmations int;
begin
  if new.decision <> 'community_reported' then
    return new;
  end if;
  select count(distinct verifier_id) into confirmations
  from public.price_verifications
  where price_report_id = new.price_report_id
    and decision = 'community_reported';
  if confirmations >= 3 then
    update public.price_reports
    set status = 'community_reported'
    where id = new.price_report_id and status = 'pending';
  end if;
  return new;
end $$;

-- Keep vendor rating in sync with approved reviews.
create or replace function public.sync_vendor_rating()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v uuid := coalesce(new.vendor_id, old.vendor_id);
begin
  update public.vendors set
    rating_avg = (select round(avg(rating)::numeric, 2)
                  from public.reviews
                  where vendor_id = v and status = 'approved'),
    review_count = (select count(*) from public.reviews
                    where vendor_id = v and status = 'approved')
  where id = v;
  return coalesce(new, old);
end $$;

-- Mark stale prices expired. Run manually, or schedule with pg_cron:
--   select cron.schedule('expire-prices','0 3 * * *',
--                        $$select public.expire_old_price_reports()$$);
-- (pg_cron must first be enabled in Database -> Extensions.)
create or replace function public.expire_old_price_reports()
returns int language plpgsql security definer set search_path = public as $$
declare
  n int;
begin
  update public.price_reports
  set status = 'expired'
  where status in ('community_reported','verified')
    and expires_at < now();
  get diagnostics n = row_count;
  return n;
end $$;

-- =============================================================== triggers
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

drop trigger if exists trg_guard_role on public.user_profiles;
create trigger trg_guard_role
  before update on public.user_profiles
  for each row execute function public.guard_role_change();

drop trigger if exists trg_promote_price on public.price_verifications;
create trigger trg_promote_price
  after insert on public.price_verifications
  for each row execute function public.promote_community_price();

drop trigger if exists trg_sync_rating on public.reviews;
create trigger trg_sync_rating
  after insert or update or delete on public.reviews
  for each row execute function public.sync_vendor_rating();

-- updated_at + privileged-change guard, applied table by table.
do $$
declare t text;
begin
  foreach t in array array[
    'markets','products','user_profiles','price_reports','jobs','vendors',
    'service_listings','marketplace_listings','reviews','budget_entries',
    'budget_goals','ai_conversations','user_reports','advertisements',
    'app_settings'
  ] loop
    execute format('drop trigger if exists trg_updated_at on public.%I', t);
    execute format(
      'create trigger trg_updated_at before update on public.%I
       for each row execute function public.set_updated_at()', t);
  end loop;

  foreach t in array array[
    'markets','price_reports','jobs','vendors','service_listings',
    'marketplace_listings','reviews','advertisements'
  ] loop
    execute format('drop trigger if exists trg_guard_privileged on public.%I', t);
    execute format(
      'create trigger trg_guard_privileged before update on public.%I
       for each row execute function public.guard_privileged_change()', t);
  end loop;
end $$;

-- ==================================================================== RLS
-- Enable Row Level Security on EVERY table. With RLS on and no policy,
-- access is denied — each policy below opens exactly one door.
do $$
declare t text;
begin
  foreach t in array array[
    'states','cities','market_categories','markets','product_categories',
    'products','user_profiles','price_reports','price_verifications',
    'saved_products','saved_markets','price_alerts','job_categories','jobs',
    'job_applications','saved_jobs','vendors','service_categories',
    'service_listings','service_requests','marketplace_categories',
    'marketplace_listings','listing_images','marketplace_enquiries',
    'saved_listings','reviews','budget_categories','budget_entries',
    'budget_goals','ai_conversations','ai_messages','ai_usage_logs',
    'notifications','user_reports','advertisements','audit_logs',
    'app_settings'
  ] loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end $$;

-- Admin full access — EXCEPT private budget/AI tables, on purpose.
do $$
declare t text;
begin
  foreach t in array array[
    'states','cities','market_categories','markets','product_categories',
    'products','user_profiles','price_reports','price_verifications',
    'job_categories','jobs','job_applications','vendors',
    'service_categories','service_listings','service_requests',
    'marketplace_categories','marketplace_listings','listing_images',
    'marketplace_enquiries','reviews','notifications','user_reports',
    'advertisements','audit_logs','app_settings'
  ] loop
    execute format('drop policy if exists admin_all on public.%I', t);
    execute format(
      'create policy admin_all on public.%I for all to authenticated
       using (public.is_admin()) with check (public.is_admin())', t);
  end loop;
end $$;

-- Moderators can moderate content tables (not users, not money).
do $$
declare t text;
begin
  foreach t in array array[
    'markets','price_reports','price_verifications','jobs',
    'service_listings','marketplace_listings','listing_images','reviews',
    'user_reports','advertisements'
  ] loop
    execute format('drop policy if exists moderator_all on public.%I', t);
    execute format(
      'create policy moderator_all on public.%I for all to authenticated
       using (public.is_moderator()) with check (public.is_moderator())', t);
  end loop;
end $$;

-- ---------------------------------------------------------- public reads
-- Structure/catalogue: anyone may read.
do $$
declare t text;
begin
  foreach t in array array[
    'states','market_categories','product_categories','job_categories',
    'service_categories','marketplace_categories','app_settings'
  ] loop
    execute format('drop policy if exists public_read on public.%I', t);
    execute format(
      'create policy public_read on public.%I for select using (true)', t);
  end loop;
end $$;

drop policy if exists public_read on public.cities;
create policy public_read on public.cities
  for select using (is_active);
drop policy if exists public_read on public.markets;
create policy public_read on public.markets
  for select using (is_active);
drop policy if exists public_read on public.products;
create policy public_read on public.products
  for select using (is_active);
drop policy if exists public_read on public.vendors;
create policy public_read on public.vendors
  for select using (is_active);
drop policy if exists public_read on public.jobs;
create policy public_read on public.jobs
  for select using (status = 'approved'
                    and (expires_at is null or expires_at > now()));
drop policy if exists public_read on public.service_listings;
create policy public_read on public.service_listings
  for select using (status = 'approved');
drop policy if exists public_read on public.marketplace_listings;
create policy public_read on public.marketplace_listings
  for select using (status = 'approved'
                    and (expires_at is null or expires_at > now()));
drop policy if exists public_read on public.reviews;
create policy public_read on public.reviews
  for select using (status = 'approved');
drop policy if exists public_read on public.listing_images;
create policy public_read on public.listing_images
  for select using (exists (
    select 1 from public.marketplace_listings l
    where l.id = listing_id and l.status = 'approved'));
drop policy if exists public_read on public.advertisements;
create policy public_read on public.advertisements
  for select using (is_active
                    and (starts_at is null or starts_at <= now())
                    and (ends_at is null or ends_at >= now()));
-- Public prices: labelled community/verified and not expired. Pending,
-- rejected and expired rows are invisible to the public.
drop policy if exists public_read on public.price_reports;
create policy public_read on public.price_reports
  for select using (status in ('community_reported','verified')
                    and expires_at > now());

-- ------------------------------------------------------------- own rows
drop policy if exists own_profile on public.user_profiles;
drop policy if exists own_profile_read on public.user_profiles;
create policy own_profile_read on public.user_profiles
  for select to authenticated using (id = auth.uid());
drop policy if exists own_profile_insert on public.user_profiles;
create policy own_profile_insert on public.user_profiles
  for insert to authenticated
  with check (id = auth.uid() and role = 'user');
drop policy if exists own_profile_update on public.user_profiles;
create policy own_profile_update on public.user_profiles
  for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- Private tables: owner only. No admin policy exists for these.
do $$
declare t text;
begin
  foreach t in array array[
    'saved_products','saved_markets','price_alerts','saved_jobs',
    'saved_listings','budget_categories','budget_entries','budget_goals',
    'ai_conversations'
  ] loop
    execute format('drop policy if exists own_rows on public.%I', t);
    execute format(
      'create policy own_rows on public.%I for all to authenticated
       using (user_id = auth.uid()) with check (user_id = auth.uid())', t);
  end loop;
end $$;

drop policy if exists own_messages on public.ai_messages;
create policy own_messages on public.ai_messages
  for all to authenticated
  using (exists (select 1 from public.ai_conversations c
                 where c.id = conversation_id and c.user_id = auth.uid()))
  with check (exists (select 1 from public.ai_conversations c
                      where c.id = conversation_id and c.user_id = auth.uid()));

drop policy if exists own_ai_logs on public.ai_usage_logs;
create policy own_ai_logs on public.ai_usage_logs
  for select to authenticated using (user_id = auth.uid());
drop policy if exists insert_ai_logs on public.ai_usage_logs;
create policy insert_ai_logs on public.ai_usage_logs
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists own_notifications_read on public.notifications;
create policy own_notifications_read on public.notifications
  for select to authenticated using (user_id = auth.uid());
drop policy if exists own_notifications_update on public.notifications;
create policy own_notifications_update on public.notifications
  for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ------------------------------------------------------- price submission
drop policy if exists contributor_read on public.price_reports;
create policy contributor_read on public.price_reports
  for select to authenticated using (contributor_id = auth.uid());
drop policy if exists contributor_insert on public.price_reports;
create policy contributor_insert on public.price_reports
  for insert to authenticated
  with check (contributor_id = auth.uid() and status = 'pending');
drop policy if exists contributor_update on public.price_reports;
create policy contributor_update on public.price_reports
  for update to authenticated
  using (contributor_id = auth.uid() and status = 'pending')
  with check (contributor_id = auth.uid() and status = 'pending');
drop policy if exists contributor_delete on public.price_reports;
create policy contributor_delete on public.price_reports
  for delete to authenticated
  using (contributor_id = auth.uid() and status = 'pending');

-- Community confirmations; moderators handled above.
drop policy if exists verifier_insert on public.price_verifications;
create policy verifier_insert on public.price_verifications
  for insert to authenticated
  with check (verifier_id = auth.uid()
              and decision = 'community_reported'
              and not exists (select 1 from public.price_reports pr
                              where pr.id = price_report_id
                                and pr.contributor_id = auth.uid()));
drop policy if exists verifier_read on public.price_verifications;
create policy verifier_read on public.price_verifications
  for select to authenticated using (verifier_id = auth.uid());

-- Suggest a market: stored inactive until an admin verifies it.
drop policy if exists suggest_market on public.markets;
create policy suggest_market on public.markets
  for insert to authenticated
  with check (created_by = auth.uid() and is_active = false);
drop policy if exists own_suggested_markets on public.markets;
create policy own_suggested_markets on public.markets
  for select to authenticated using (created_by = auth.uid());

-- --------------------------------------------------- jobs/services/market
drop policy if exists employer_insert on public.jobs;
create policy employer_insert on public.jobs
  for insert to authenticated
  with check (employer_id = auth.uid() and status in ('draft','pending'));
drop policy if exists employer_own on public.jobs;
create policy employer_own on public.jobs
  for select to authenticated using (employer_id = auth.uid());
drop policy if exists employer_update on public.jobs;
create policy employer_update on public.jobs
  for update to authenticated
  using (employer_id = auth.uid()) with check (employer_id = auth.uid());
drop policy if exists employer_delete on public.jobs;
create policy employer_delete on public.jobs
  for delete to authenticated using (employer_id = auth.uid());

drop policy if exists applicant_own on public.job_applications;
create policy applicant_own on public.job_applications
  for all to authenticated
  using (applicant_id = auth.uid()) with check (applicant_id = auth.uid());
drop policy if exists employer_applications on public.job_applications;
create policy employer_applications on public.job_applications
  for select to authenticated
  using (exists (select 1 from public.jobs j
                 where j.id = job_id and j.employer_id = auth.uid()));
drop policy if exists employer_application_update on public.job_applications;
create policy employer_application_update on public.job_applications
  for update to authenticated
  using (exists (select 1 from public.jobs j
                 where j.id = job_id and j.employer_id = auth.uid()))
  with check (exists (select 1 from public.jobs j
                      where j.id = job_id and j.employer_id = auth.uid()));

drop policy if exists vendor_owner_insert on public.vendors;
create policy vendor_owner_insert on public.vendors
  for insert to authenticated
  with check (owner_id = auth.uid() and is_verified = false);
drop policy if exists vendor_owner on public.vendors;
create policy vendor_owner on public.vendors
  for select to authenticated using (owner_id = auth.uid());
drop policy if exists vendor_owner_update on public.vendors;
create policy vendor_owner_update on public.vendors
  for update to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
drop policy if exists vendor_owner_delete on public.vendors;
create policy vendor_owner_delete on public.vendors
  for delete to authenticated using (owner_id = auth.uid());

drop policy if exists service_vendor_insert on public.service_listings;
create policy service_vendor_insert on public.service_listings
  for insert to authenticated
  with check (status in ('draft','pending') and exists (
    select 1 from public.vendors v
    where v.id = vendor_id and v.owner_id = auth.uid()));
drop policy if exists service_vendor_own on public.service_listings;
create policy service_vendor_own on public.service_listings
  for select to authenticated
  using (exists (select 1 from public.vendors v
                 where v.id = vendor_id and v.owner_id = auth.uid()));
drop policy if exists service_vendor_update on public.service_listings;
create policy service_vendor_update on public.service_listings
  for update to authenticated
  using (exists (select 1 from public.vendors v
                 where v.id = vendor_id and v.owner_id = auth.uid()))
  with check (exists (select 1 from public.vendors v
                      where v.id = vendor_id and v.owner_id = auth.uid()));
drop policy if exists service_vendor_delete on public.service_listings;
create policy service_vendor_delete on public.service_listings
  for delete to authenticated
  using (exists (select 1 from public.vendors v
                 where v.id = vendor_id and v.owner_id = auth.uid()));

drop policy if exists requester_own on public.service_requests;
create policy requester_own on public.service_requests
  for all to authenticated
  using (requester_id = auth.uid()) with check (requester_id = auth.uid());
drop policy if exists vendor_requests on public.service_requests;
create policy vendor_requests on public.service_requests
  for select to authenticated
  using (exists (select 1 from public.vendors v
                 where v.id = vendor_id and v.owner_id = auth.uid()));
drop policy if exists vendor_request_update on public.service_requests;
create policy vendor_request_update on public.service_requests
  for update to authenticated
  using (exists (select 1 from public.vendors v
                 where v.id = vendor_id and v.owner_id = auth.uid()))
  with check (exists (select 1 from public.vendors v
                      where v.id = vendor_id and v.owner_id = auth.uid()));

drop policy if exists seller_insert on public.marketplace_listings;
create policy seller_insert on public.marketplace_listings
  for insert to authenticated
  with check (seller_id = auth.uid() and status in ('draft','pending'));
drop policy if exists seller_own on public.marketplace_listings;
create policy seller_own on public.marketplace_listings
  for select to authenticated using (seller_id = auth.uid());
drop policy if exists seller_update on public.marketplace_listings;
create policy seller_update on public.marketplace_listings
  for update to authenticated
  using (seller_id = auth.uid()) with check (seller_id = auth.uid());
drop policy if exists seller_delete on public.marketplace_listings;
create policy seller_delete on public.marketplace_listings
  for delete to authenticated using (seller_id = auth.uid());

drop policy if exists seller_images on public.listing_images;
create policy seller_images on public.listing_images
  for all to authenticated
  using (exists (select 1 from public.marketplace_listings l
                 where l.id = listing_id and l.seller_id = auth.uid()))
  with check (exists (select 1 from public.marketplace_listings l
                      where l.id = listing_id and l.seller_id = auth.uid()));

drop policy if exists buyer_enquiries on public.marketplace_enquiries;
create policy buyer_enquiries on public.marketplace_enquiries
  for all to authenticated
  using (buyer_id = auth.uid()) with check (buyer_id = auth.uid());
drop policy if exists seller_enquiries on public.marketplace_enquiries;
create policy seller_enquiries on public.marketplace_enquiries
  for select to authenticated
  using (exists (select 1 from public.marketplace_listings l
                 where l.id = listing_id and l.seller_id = auth.uid()));

-- Reviews: signed-in users, never on their own vendor profile.
drop policy if exists reviewer_insert on public.reviews;
create policy reviewer_insert on public.reviews
  for insert to authenticated
  with check (reviewer_id = auth.uid() and status = 'pending' and not exists (
    select 1 from public.vendors v
    where v.id = vendor_id and v.owner_id = auth.uid()));
drop policy if exists reviewer_own on public.reviews;
create policy reviewer_own on public.reviews
  for select to authenticated using (reviewer_id = auth.uid());
drop policy if exists reviewer_update on public.reviews;
create policy reviewer_update on public.reviews
  for update to authenticated
  using (reviewer_id = auth.uid()) with check (reviewer_id = auth.uid());
drop policy if exists reviewer_delete on public.reviews;
create policy reviewer_delete on public.reviews
  for delete to authenticated using (reviewer_id = auth.uid());

-- Reports: anyone signed in may report; only moderators/admins resolve.
drop policy if exists reporter_insert on public.user_reports;
create policy reporter_insert on public.user_reports
  for insert to authenticated with check (reporter_id = auth.uid());
drop policy if exists reporter_read on public.user_reports;
create policy reporter_read on public.user_reports
  for select to authenticated using (reporter_id = auth.uid());

-- Ads: advertisers submit inactive; an admin activates (guard trigger).
drop policy if exists advertiser_insert on public.advertisements;
create policy advertiser_insert on public.advertisements
  for insert to authenticated
  with check (advertiser_id = auth.uid() and is_active = false);
drop policy if exists advertiser_own on public.advertisements;
create policy advertiser_own on public.advertisements
  for select to authenticated using (advertiser_id = auth.uid());
drop policy if exists advertiser_update on public.advertisements;
create policy advertiser_update on public.advertisements
  for update to authenticated
  using (advertiser_id = auth.uid()) with check (advertiser_id = auth.uid());

-- Audit log: moderators may write/read; admins covered above.
drop policy if exists moderator_audit on public.audit_logs;
create policy moderator_audit on public.audit_logs
  for select to authenticated using (public.is_moderator());
drop policy if exists moderator_audit_insert on public.audit_logs;
create policy moderator_audit_insert on public.audit_logs
  for insert to authenticated
  with check (public.is_moderator() and actor_id = auth.uid());

-- ================================================================ grants
-- RLS decides row access; grants decide table access. Anon gets read on
-- public structure only. Private tables are authenticated-only.
grant usage on schema public to anon, authenticated;
grant select on
  public.states, public.cities, public.market_categories, public.markets,
  public.product_categories, public.products, public.price_reports,
  public.job_categories, public.jobs, public.vendors,
  public.service_categories, public.service_listings,
  public.marketplace_categories, public.marketplace_listings,
  public.listing_images, public.reviews, public.advertisements,
  public.app_settings
to anon;
grant select, insert, update, delete on all tables in schema public
  to authenticated;

-- ================================================================= views
-- Latest labelled price per product+market+unit+quantity.
create or replace view public.latest_prices
with (security_invoker = true) as
select distinct on (pr.product_id, pr.market_id, pr.unit, pr.quantity)
  pr.id, pr.product_id, p.name as product_name,
  pr.market_id, m.name as market_name,
  pr.price_ngn, pr.quantity, pr.unit, pr.status,
  pr.submitted_at, pr.expires_at
from public.price_reports pr
join public.products p on p.id = pr.product_id
join public.markets m on m.id = pr.market_id
where pr.status in ('community_reported','verified')
  and pr.expires_at > now()
order by pr.product_id, pr.market_id, pr.unit, pr.quantity,
         pr.submitted_at desc;

grant select on public.latest_prices to anon, authenticated;

-- ================================================================== seed
-- STRUCTURE ONLY: states, categories, product names + units.
-- NO prices, NO jobs, NO services, NO listings, NO vendors, NO markets.
insert into public.states (id, name) values
  (1,'Abia'),(2,'Adamawa'),(3,'Akwa Ibom'),(4,'Anambra'),(5,'Bauchi'),
  (6,'Bayelsa'),(7,'Benue'),(8,'Borno'),(9,'Cross River'),(10,'Delta'),
  (11,'Ebonyi'),(12,'Edo'),(13,'Ekiti'),(14,'Enugu'),(15,'FCT'),
  (16,'Gombe'),(17,'Imo'),(18,'Jigawa'),(19,'Kaduna'),(20,'Kano'),
  (21,'Katsina'),(22,'Kebbi'),(23,'Kogi'),(24,'Kwara'),(25,'Lagos'),
  (26,'Nasarawa'),(27,'Niger'),(28,'Ogun'),(29,'Ondo'),(30,'Osun'),
  (31,'Oyo'),(32,'Plateau'),(33,'Rivers'),(34,'Sokoto'),(35,'Taraba'),
  (36,'Yobe'),(37,'Zamfara')
on conflict (id) do nothing;

insert into public.product_categories (name, sort_order) values
  ('Grains',1),('Tubers',2),('Vegetables',3),('Fruits',4),('Oils',5),
  ('Protein',6),('Spices & Seasoning',7),('Drinks',8),('Household',9),
  ('Building Materials',10),('Fuel & Energy',11)
on conflict (name) do nothing;

insert into public.market_categories (name) values
  ('Foodstuff market'),('General market'),('Livestock market'),
  ('Building materials market'),('Electronics market'),('Clothing market')
on conflict (name) do nothing;

insert into public.job_categories (name) values
  ('Artisan & Trades'),('Driving & Logistics'),('Sales & Marketing'),
  ('Office & Admin'),('Hospitality'),('Health'),('Education'),
  ('Technology'),('Domestic Work'),('Agriculture'),('Other')
on conflict (name) do nothing;

insert into public.service_categories (name) values
  ('Plumbing'),('Electrical'),('Carpentry'),('Painting'),('Tiling'),
  ('Cleaning'),('Generator Repair'),('AC & Fridge Repair'),('Tailoring'),
  ('Hair & Beauty'),('Catering'),('Dispatch & Delivery'),('Other')
on conflict (name) do nothing;

insert into public.marketplace_categories (name) values
  ('Phones & Accessories'),('Electronics'),('Furniture'),('Vehicles'),
  ('Clothing & Shoes'),('Home Appliances'),('Building Materials'),
  ('Foodstuff'),('Other')
on conflict (name) do nothing;

-- Product names + the unit people actually buy them in. No prices.
insert into public.products (name, default_unit, category_id)
select v.name, v.unit, c.id
from (values
  ('Rice (local)','paint bucket','Grains'),
  ('Rice (foreign)','paint bucket','Grains'),
  ('Rice','bag','Grains'),
  ('Beans (brown)','paint bucket','Grains'),
  ('Beans (white)','paint bucket','Grains'),
  ('Garri (white)','paint bucket','Grains'),
  ('Garri (yellow)','paint bucket','Grains'),
  ('Maize','paint bucket','Grains'),
  ('Millet','paint bucket','Grains'),
  ('Sorghum (guinea corn)','paint bucket','Grains'),
  ('Semovita','kg','Grains'),
  ('Wheat flour','kg','Grains'),
  ('Yam','tuber','Tubers'),
  ('Cassava','kg','Tubers'),
  ('Sweet potato','kg','Tubers'),
  ('Irish potato','kg','Tubers'),
  ('Cocoyam','kg','Tubers'),
  ('Plantain','bunch','Fruits'),
  ('Banana','bunch','Fruits'),
  ('Orange','piece','Fruits'),
  ('Mango','piece','Fruits'),
  ('Pineapple','piece','Fruits'),
  ('Watermelon','piece','Fruits'),
  ('Tomatoes','basket','Vegetables'),
  ('Pepper (fresh)','paint bucket','Vegetables'),
  ('Onions','paint bucket','Vegetables'),
  ('Okra','paint bucket','Vegetables'),
  ('Ugu leaves','bunch','Vegetables'),
  ('Cabbage','head','Vegetables'),
  ('Carrot','kg','Vegetables'),
  ('Palm oil','litre','Oils'),
  ('Groundnut oil','litre','Oils'),
  ('Vegetable oil','litre','Oils'),
  ('Eggs','crate','Protein'),
  ('Chicken (live)','piece','Protein'),
  ('Beef','kg','Protein'),
  ('Goat meat','kg','Protein'),
  ('Frozen fish (titus)','kg','Protein'),
  ('Crayfish','paint bucket','Protein'),
  ('Milk (powdered)','tin','Protein'),
  ('Sugar','kg','Spices & Seasoning'),
  ('Salt','kg','Spices & Seasoning'),
  ('Seasoning cubes','pack','Spices & Seasoning'),
  ('Bread','loaf','Household'),
  ('Detergent','pack','Household'),
  ('Bathing soap','piece','Household'),
  ('Toilet paper','pack','Household'),
  ('Cement','bag','Building Materials'),
  ('Petrol (PMS)','litre','Fuel & Energy'),
  ('Diesel (AGO)','litre','Fuel & Energy'),
  ('Kerosene','litre','Fuel & Energy'),
  ('Cooking gas (LPG)','kg','Fuel & Energy')
) as v(name, unit, category)
join public.product_categories c on c.name = v.category
on conflict (name, default_unit) do nothing;

insert into public.app_settings (key, value) values
  ('price_expiry_days', '14'::jsonb),
  ('community_confirmations_needed', '3'::jsonb),
  ('modules', '{"pricecheck":true,"jobs":true,"services":true,
                "marketplace":true,"budget":true,"ai":false}'::jsonb)
on conflict (key) do nothing;

-- ==================================================== storage (optional)
-- Run these only if you want image uploads. They create public-read
-- buckets; uploads still need storage policies in the dashboard
-- (Storage -> Policies): allow authenticated insert into own folder.
-- insert into storage.buckets (id, name, public) values
--   ('product-images','product-images',true),
--   ('listing-images','listing-images',true),
--   ('avatars','avatars',true)
-- on conflict (id) do nothing;

-- ============================================================ make admin
-- After YOU sign up in the app once, run this with your own email
-- (SQL editor runs as postgres, so the role guard allows it):
-- update public.user_profiles set role = 'admin'
-- where id = (select id from auth.users where email = 'YOU@example.com');
