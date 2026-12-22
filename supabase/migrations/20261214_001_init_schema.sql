-- =====================================================================
-- DompetSync: skema awal database
-- Jalankan sekali di Supabase Dashboard > SQL Editor > New query > Run.
-- Aman dijalankan ulang (idempotent).
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- Tabel kategori (milik masing-masing pengguna)
-- ---------------------------------------------------------------------
create table if not exists public.categories (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid()
                  references auth.users (id) on delete cascade,
  name          text not null check (char_length(name) between 1 and 40),
  type          text not null check (type in ('income', 'expense')),
  icon          text not null default 'category',
  color         text not null default '#6366F1',
  monthly_limit numeric(14, 2) check (monthly_limit is null or monthly_limit >= 0),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (user_id, name, type)
);

create index if not exists categories_user_idx on public.categories (user_id);

-- ---------------------------------------------------------------------
-- Tabel transaksi
-- source  : manual (diinput pengguna) atau gmail (diimpor dari email BCA)
-- channel : metode pembayaran
-- reference_no dipakai untuk mencegah email yang sama tercatat dua kali
-- ---------------------------------------------------------------------
create table if not exists public.transactions (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid()
                  references auth.users (id) on delete cascade,
  category_id   uuid references public.categories (id) on delete set null,
  type          text not null check (type in ('income', 'expense')),
  amount        numeric(14, 2) not null check (amount > 0),
  title         text not null check (char_length(title) between 1 and 120),
  note          text,
  merchant      text,
  channel       text not null default 'manual'
                  check (channel in ('manual', 'qris', 'transfer', 'virtual_account', 'other')),
  source        text not null default 'manual'
                  check (source in ('manual', 'gmail')),
  reference_no  text,
  occurred_at   timestamptz not null default now(),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (user_id, reference_no)
);

create index if not exists transactions_user_date_idx
  on public.transactions (user_id, occurred_at desc);
create index if not exists transactions_category_idx
  on public.transactions (category_id);

-- ---------------------------------------------------------------------
-- updated_at otomatis
-- ---------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists categories_set_updated_at on public.categories;
create trigger categories_set_updated_at
  before update on public.categories
  for each row execute function public.set_updated_at();

drop trigger if exists transactions_set_updated_at on public.transactions;
create trigger transactions_set_updated_at
  before update on public.transactions
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------
-- Row Level Security: setiap pengguna hanya bisa mengakses datanya sendiri
-- ---------------------------------------------------------------------
alter table public.categories enable row level security;
alter table public.transactions enable row level security;

-- Akun yang sudah login boleh memakai tabel ini lewat REST API. Baris yang
-- terlihat tetap dibatasi policy di bawah. Pengunjung tanpa login ditolak.
grant select, insert, update, delete
  on public.categories, public.transactions to authenticated;

drop policy if exists "categories_select_own" on public.categories;
drop policy if exists "categories_insert_own" on public.categories;
drop policy if exists "categories_update_own" on public.categories;
drop policy if exists "categories_delete_own" on public.categories;

create policy "categories_select_own" on public.categories
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "categories_insert_own" on public.categories
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "categories_update_own" on public.categories
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "categories_delete_own" on public.categories
  for delete to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "transactions_select_own" on public.transactions;
drop policy if exists "transactions_insert_own" on public.transactions;
drop policy if exists "transactions_update_own" on public.transactions;
drop policy if exists "transactions_delete_own" on public.transactions;

create policy "transactions_select_own" on public.transactions
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "transactions_insert_own" on public.transactions
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "transactions_update_own" on public.transactions
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "transactions_delete_own" on public.transactions
  for delete to authenticated using ((select auth.uid()) = user_id);
