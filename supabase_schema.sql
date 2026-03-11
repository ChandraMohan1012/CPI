-- ============================================================
-- Suzhi — Supabase Database Schema
-- Run this in Supabase → SQL Editor → New Query
-- Safe to re-run: uses IF NOT EXISTS and DROP POLICY IF EXISTS
-- ============================================================

-- ============================================================
-- 1. PROFILES (extends Supabase Auth users)
-- ============================================================
create table if not exists public.profiles (
  id         uuid        primary key references auth.users(id) on delete cascade,
  name       text        not null,
  email      text        not null unique,
  mobile     text        not null default '',
  role       text        not null check (role in (
    'admin',
    'new_godown_supervisor',
    'volga_supervisor',
    'alpine_supervisor',
    'bkp_supervisor',
    'cpi_supervisor',
    'cp_godown_supervisor'
  )),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Each user can read and update their own profile
drop policy if exists "own profile" on public.profiles;
create policy "own profile" on public.profiles
  for all using ((select auth.uid()) = id);

-- Remove recursive admin policy (caused infinite recursion)
drop policy if exists "admin read all profiles" on public.profiles;


-- ============================================================
-- 2. STOCK (current material balances per unit)
-- ============================================================
create table if not exists public.stock (
  id            text        primary key,
  unit_type     text        not null,
  material_name text        not null,
  material_unit text        not null,
  quantity      numeric     not null default 0,
  updated_at    timestamptz not null default now(),
  unique (unit_type, material_name)
);

alter table public.stock enable row level security;

drop policy if exists "authenticated read stock" on public.stock;
create policy "authenticated read stock" on public.stock
  for select using (auth.role() = 'authenticated');

drop policy if exists "authenticated write stock" on public.stock;
create policy "authenticated write stock" on public.stock
  for all using (auth.role() = 'authenticated');


-- ============================================================
-- 3. TRANSACTIONS
-- ============================================================
create table if not exists public.transactions (
  id               text        primary key,
  date             date        not null,
  unit_type        text        not null,
  transaction_type text        not null check (transaction_type in ('inward', 'outward')),
  material_name    text        not null,
  quantity         numeric     not null,
  material_unit    text        not null,
  counterpart_unit text,
  external_party   text,
  notes            text,
  created_at       timestamptz not null default now()
);

alter table public.transactions enable row level security;

drop policy if exists "authenticated read transactions" on public.transactions;
create policy "authenticated read transactions" on public.transactions
  for select using (auth.role() = 'authenticated');

drop policy if exists "authenticated insert transactions" on public.transactions;
create policy "authenticated insert transactions" on public.transactions
  for insert with check (auth.role() = 'authenticated');

drop policy if exists "authenticated delete transactions" on public.transactions;
create policy "authenticated delete transactions" on public.transactions
  for delete using (auth.role() = 'authenticated');


-- ============================================================
-- 4. PRODUCTION ENTRIES
-- ============================================================
create table if not exists public.production_entries (
  id             text        primary key,
  date           date        not null,
  unit_type      text        not null,
  product_type   text        not null,
  total_produced integer     not null,
  damaged        integer     not null default 0,
  product_unit   text        not null,
  notes          text,
  created_at     timestamptz not null default now()
);

alter table public.production_entries enable row level security;

drop policy if exists "authenticated read production" on public.production_entries;
create policy "authenticated read production" on public.production_entries
  for select using (auth.role() = 'authenticated');

drop policy if exists "authenticated insert production" on public.production_entries;
create policy "authenticated insert production" on public.production_entries
  for insert with check (auth.role() = 'authenticated');

drop policy if exists "authenticated delete production" on public.production_entries;
create policy "authenticated delete production" on public.production_entries
  for delete using (auth.role() = 'authenticated');


-- ============================================================
-- 5. MATERIALS USED (per production entry)
-- ============================================================
create table if not exists public.materials_used (
  id             bigserial   primary key,
  production_id  text        not null references public.production_entries(id) on delete cascade,
  material_name  text        not null,
  quantity       numeric     not null,
  material_unit  text        not null
);

alter table public.materials_used enable row level security;

drop policy if exists "authenticated read materials_used" on public.materials_used;
create policy "authenticated read materials_used" on public.materials_used
  for select using (auth.role() = 'authenticated');

drop policy if exists "authenticated insert materials_used" on public.materials_used;
create policy "authenticated insert materials_used" on public.materials_used
  for insert with check (auth.role() = 'authenticated');


-- ============================================================
-- TRIGGER FUNCTION (safety net for new user signups)
-- ============================================================
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer as $$
begin
  -- Profile row is inserted from the app after signUp.
  -- This function exists as a safety net only.
  return new;
end;
$$;


-- ============================================================
-- ADMIN SETUP
-- After running this schema:
--   1. Go to Authentication → Users → Add user
--      Email: admin@suzhi.com   (set any password)
--      Copy the UUID shown for that user
--   2. Run this insert (replace <uuid> with the copied UUID):
--
-- insert into public.profiles (id, name, email, mobile, role)
-- values ('<uuid>', 'Admin', 'admin@suzhi.com', '0000000000', 'admin');
--
-- ============================================================
