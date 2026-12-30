-- WARNING: OLD STARTER SCHEMA ONLY. DO NOT RUN THIS FILE on the existing Queen Store
-- Supabase project. The live schema uses different columns and enum types. See README.md.

-- Queen Store starter schema. Review and run in Supabase SQL Editor only after checking your existing project.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  phone text,
  role text not null default 'customer' check (role in ('customer','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique,
  created_at timestamptz not null default now()
);

create table if not exists public.brands (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  brand_id uuid references public.brands(id),
  category_id uuid references public.categories(id),
  description text,
  price numeric(12,3) not null check (price >= 0),
  condition text not null check (condition in ('Excellent','Très bon','Bon','Correct')),
  storage text,
  color text,
  stock integer not null default 0 check (stock >= 0),
  image_urls text[] not null default '{}',
  is_active boolean not null default true,
  is_featured boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text unique not null default ('QS-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,10))),
  user_id uuid references auth.users(id) on delete set null,
  customer_name text not null,
  phone text not null,
  email text,
  governorate text not null,
  city text not null,
  address text not null,
  notes text,
  subtotal numeric(12,3) not null check (subtotal >= 0),
  delivery_fee numeric(12,3) not null default 0 check (delivery_fee >= 0),
  total numeric(12,3) not null check (total >= 0),
  payment_method text not null default 'cash_on_delivery' check (payment_method='cash_on_delivery'),
  status text not null default 'pending' check (status in ('pending','confirmed','processing','shipped','delivered','cancelled')),
  created_at timestamptz not null default now()
);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  product_name text not null,
  unit_price numeric(12,3) not null check (unit_price >= 0),
  quantity integer not null check (quantity > 0),
  line_total numeric(12,3) not null check (line_total >= 0)
);

create table if not exists public.wishlist (
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(user_id,product_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  email text,
  phone text,
  subject text,
  message text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.site_settings (
  key text primary key,
  value jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.brands enable row level security;
alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.wishlist enable row level security;
alter table public.messages enable row level security;
alter table public.site_settings enable row level security;

-- Public catalogue: active products and public category/brand names.
create policy "public read categories" on public.categories for select using (true);
create policy "public read brands" on public.brands for select using (true);
create policy "public read active products" on public.products for select using (is_active = true);

-- Profile owner can read/update own non-role fields. Admin role must be assigned manually
-- by a trusted project owner in SQL; never allow customers to update their own role.
create policy "read own profile" on public.profiles for select to authenticated using (auth.uid() = id);
create policy "update own profile" on public.profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

create policy "read own orders" on public.orders for select to authenticated using (auth.uid() = user_id);
create policy "read own order items" on public.order_items for select to authenticated using (
  exists(select 1 from public.orders o where o.id = order_id and o.user_id = auth.uid())
);
create policy "manage own wishlist" on public.wishlist for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- IMPORTANT: do not allow anonymous clients to insert orders directly with arbitrary prices.
-- Create orders through a server-side Edge Function that validates stock and prices.
-- No public INSERT policy is intentionally added to orders/order_items/messages.
-- Admin CRUD policies should be added only after creating a secure is_admin() function
-- and setting a trusted admin profile. Do not expose the service_role key in browser code.

insert into public.brands(name,slug) values
('Apple','apple'),('Samsung','samsung'),('Xiaomi','xiaomi'),('Google','google'),('Huawei','huawei'),('OPPO','oppo')
on conflict (slug) do nothing;
insert into public.categories(name,slug) values
('Smartphones','smartphones'),('Accessoires','accessoires')
on conflict (slug) do nothing;
