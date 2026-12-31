-- NAIJA DAILY Phase1 schema. No price seed data.
create extension if not exists pgcrypto;
create type price_status as enum ('pending','community_reported','verified','rejected','expired');
create table states(id int primary key, name text unique not null);
create table cities(id uuid primary key default gen_random_uuid(), state_id int references states, name text not null, unique(state_id,name));
create table markets(id uuid primary key default gen_random_uuid(), city_id uuid references cities, name text not null, address text, lat double precision, lng double precision, is_active bool default true, created_at timestamptz default now());
create table product_categories(id uuid primary key default gen_random_uuid(), name text unique not null);
create table products(id uuid primary key default gen_random_uuid(), category_id uuid references product_categories, name text not null, default_unit text not null, image_url text, is_active bool default true, unique(name,default_unit));
create table user_profiles(id uuid primary key, display_name text, state_id int references states, city_id uuid references cities, language text default 'en' check(language in('en','yo','ig','ha')), role text default 'user' check(role in('user','moderator','admin')), created_at timestamptz default now());
create table price_reports(id uuid primary key default gen_random_uuid(), product_id uuid references products not null, market_id uuid references markets not null, price_ngn numeric(12,2) not null check(price_ngn>0), quantity numeric not null default 1 check(quantity>0), unit text not null, status price_status default 'pending', contributor_id uuid, note text, submitted_at timestamptz default now(), expires_at timestamptz default now()+interval '14 days');
create index on price_reports(product_id,unit,quantity,status,submitted_at desc);
create table price_verifications(id uuid primary key default gen_random_uuid(), price_report_id uuid references price_reports, verifier_id uuid, decision price_status, reason text, created_at timestamptz default now());
create table saved_products(user_id uuid, product_id uuid references products, primary key(user_id,product_id));
create table notifications(id uuid primary key default gen_random_uuid(), user_id uuid, title text, body text, is_read bool default false, created_at timestamptz default now());
create table user_reports(id uuid primary key default gen_random_uuid(), reporter_id uuid, price_report_id uuid references price_reports, reason text, status text default 'open', created_at timestamptz default now());
create table advertisements(id uuid primary key default gen_random_uuid(), title text, image_url text, link_url text, placement text, is_sponsored bool default true, starts_at timestamptz, ends_at timestamptz);
create table audit_logs(id uuid primary key default gen_random_uuid(), actor_id uuid, action text, entity text, entity_id uuid, created_at timestamptz default now());
-- seed structure only
insert into states values (1,'Abia'),(2,'Adamawa'),(3,'Akwa Ibom'),(4,'Anambra'),(5,'Bauchi'),(6,'Bayelsa'),(7,'Benue'),(8,'Borno'),(9,'Cross River'),(10,'Delta'),(11,'Ebonyi'),(12,'Edo'),(13,'Ekiti'),(14,'Enugu'),(15,'FCT'),(16,'Gombe'),(17,'Imo'),(18,'Jigawa'),(19,'Kaduna'),(20,'Kano'),(21,'Katsina'),(22,'Kebbi'),(23,'Kogi'),(24,'Kwara'),(25,'Lagos'),(26,'Nasarawa'),(27,'Niger'),(28,'Ogun'),(29,'Ondo'),(30,'Osun'),(31,'Oyo'),(32,'Plateau'),(33,'Rivers'),(34,'Sokoto'),(35,'Taraba'),(36,'Yobe'),(37,'Zamfara') on conflict do nothing;
insert into product_categories(name) values('Grains'),('Tubers'),('Vegetables'),('Oils'),('Protein'),('Household') on conflict do nothing;
-- RLS
alter table price_reports enable row level security;
alter table user_profiles enable row level security;
alter table saved_products enable row level security;
create policy "public read non-pending prices" on price_reports for select using(status in('community_reported','verified'));
create policy "auth submit pending" on price_reports for insert to authenticated with check(contributor_id=auth.uid() and status='pending');
create policy "own profile" on user_profiles for all using(id=auth.uid()) with check(id=auth.uid());
create policy "own saved" on saved_products for all using(user_id=auth.uid()) with check(user_id=auth.uid());
-- Admin policies: add via role check function in Supabase dashboard; never expose service_role.
