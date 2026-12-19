-- Inventory Management System — Supabase schema
-- Tables are prefixed inv_ so this system can share one Supabase project
-- with the other management systems (clinic_, lib_, pos_, hr_).
-- Run this whole file once in the Supabase SQL Editor.

create extension if not exists pgcrypto;

create table if not exists public.inv_categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  color text not null default '#4F46E5',
  created_at timestamptz not null default now()
);

create table if not exists public.inv_suppliers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  contact_person text not null default '',
  email text not null default '',
  phone text not null default '',
  city text not null default '',
  lead_time_days int not null default 3 check (lead_time_days >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.inv_products (
  id uuid primary key default gen_random_uuid(),
  sku text not null unique,
  name text not null,
  category_id uuid references public.inv_categories (id) on delete set null,
  supplier_id uuid references public.inv_suppliers (id) on delete set null,
  unit text not null default 'pcs',
  cost_price numeric(12, 2) not null default 0 check (cost_price >= 0),
  sale_price numeric(12, 2) not null default 0 check (sale_price >= 0),
  stock int not null default 0 check (stock >= 0),
  reorder_level int not null default 10 check (reorder_level >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.inv_stock_movements (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.inv_products (id) on delete cascade,
  type text not null check (type in ('in', 'out', 'adjustment')),
  -- Signed quantity: positive adds stock, negative removes it.
  quantity int not null check (quantity <> 0),
  reason text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists inv_products_category_idx on public.inv_products (category_id);
create index if not exists inv_products_supplier_idx on public.inv_products (supplier_id);
create index if not exists inv_movements_product_idx on public.inv_stock_movements (product_id, created_at desc);

-- Keep product stock in sync with movements, atomically.
create or replace function public.inv_apply_movement()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.inv_products
     set stock = stock + new.quantity,
         updated_at = now()
   where id = new.product_id;
  if (select stock from public.inv_products where id = new.product_id) < 0 then
    raise exception 'Stock cannot go below zero';
  end if;
  return new;
end;
$$;

drop trigger if exists inv_movements_apply on public.inv_stock_movements;
create trigger inv_movements_apply
  after insert on public.inv_stock_movements
  for each row execute function public.inv_apply_movement();

-- Row Level Security -------------------------------------------------------
-- Demo-friendly starter policies: anyone with the anon key can read, and
-- signed-in users can write. Tighten these (e.g. an admin role check)
-- before using the system with real business data.

alter table public.inv_categories enable row level security;
alter table public.inv_suppliers enable row level security;
alter table public.inv_products enable row level security;
alter table public.inv_stock_movements enable row level security;

drop policy if exists inv_categories_read on public.inv_categories;
create policy inv_categories_read on public.inv_categories
  for select using (true);
drop policy if exists inv_categories_write on public.inv_categories;
create policy inv_categories_write on public.inv_categories
  for all to authenticated using (true) with check (true);

drop policy if exists inv_suppliers_read on public.inv_suppliers;
create policy inv_suppliers_read on public.inv_suppliers
  for select using (true);
drop policy if exists inv_suppliers_write on public.inv_suppliers;
create policy inv_suppliers_write on public.inv_suppliers
  for all to authenticated using (true) with check (true);

drop policy if exists inv_products_read on public.inv_products;
create policy inv_products_read on public.inv_products
  for select using (true);
drop policy if exists inv_products_write on public.inv_products;
create policy inv_products_write on public.inv_products
  for all to authenticated using (true) with check (true);

drop policy if exists inv_movements_read on public.inv_stock_movements;
create policy inv_movements_read on public.inv_stock_movements
  for select using (true);
drop policy if exists inv_movements_write on public.inv_stock_movements;
create policy inv_movements_write on public.inv_stock_movements
  for all to authenticated using (true) with check (true);

-- Seed data ----------------------------------------------------------------
insert into public.inv_categories (name, color) values
  ('Electronics', '#4F46E5'),
  ('Grocery', '#16A34A'),
  ('Stationery', '#F59E0B'),
  ('Home & Kitchen', '#0EA5A4'),
  ('Personal Care', '#DB2777')
on conflict (name) do nothing;

insert into public.inv_suppliers (name, contact_person, email, phone, city, lead_time_days)
select * from (values
  ('TechZone Distributors', 'Ali Hassan', 'orders@techzone.example', '0300-1234567', 'Lahore', 3),
  ('FreshMart Wholesale', 'Sara Khan', 'sales@freshmart.example', '0321-7654321', 'Karachi', 2),
  ('OfficePro Supplies', 'Usman Tariq', 'hello@officepro.example', '0333-4567890', 'Islamabad', 4),
  ('HomeStyle Traders', 'Fatima Noor', 'info@homestyle.example', '0345-9876543', 'Faisalabad', 5),
  ('GlowCare Distribution', 'Hira Shahid', 'orders@glowcare.example', '0312-3456789', 'Rawalpindi', 3)
) as seed (name, contact_person, email, phone, city, lead_time_days)
where not exists (select 1 from public.inv_suppliers);

insert into public.inv_products (sku, name, category_id, supplier_id, unit, cost_price, sale_price, stock, reorder_level)
select seed.sku, seed.name, c.id, s.id, seed.unit, seed.cost_price, seed.sale_price, seed.stock, seed.reorder_level
from (values
  ('ELEC-1001', 'Wireless Mouse', 'Electronics', 'TechZone Distributors', 'pcs', 1450, 2199, 84, 20),
  ('ELEC-1002', 'USB-C Fast Charger 25W', 'Electronics', 'TechZone Distributors', 'pcs', 980, 1499, 12, 25),
  ('GROC-2001', 'Basmati Rice 5kg', 'Grocery', 'FreshMart Wholesale', 'bag', 2100, 2650, 120, 30),
  ('STAT-3001', 'A4 Paper Ream (500 sheets)', 'Stationery', 'OfficePro Supplies', 'ream', 1150, 1450, 210, 50),
  ('HOME-4001', 'Non-Stick Frying Pan 28cm', 'Home & Kitchen', 'HomeStyle Traders', 'pcs', 2300, 3499, 44, 12),
  ('CARE-5001', 'Herbal Shampoo 400ml', 'Personal Care', 'GlowCare Distribution', 'bottle', 540, 850, 96, 30)
) as seed (sku, name, category_name, supplier_name, unit, cost_price, sale_price, stock, reorder_level)
join public.inv_categories c on c.name = seed.category_name
join public.inv_suppliers s on s.name = seed.supplier_name
on conflict (sku) do nothing;

-- Purchase orders ------------------------------------------------------------
create table if not exists public.inv_purchase_orders (
  id uuid primary key default gen_random_uuid(),
  number text unique not null,
  supplier_id uuid not null references public.inv_suppliers (id),
  status text not null default 'ordered'
    check (status in ('ordered', 'received', 'cancelled')),
  expected_at timestamptz not null,
  received_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.inv_purchase_order_items (
  id uuid primary key default gen_random_uuid(),
  purchase_order_id uuid not null
    references public.inv_purchase_orders (id) on delete cascade,
  product_id uuid not null references public.inv_products (id),
  quantity integer not null check (quantity > 0),
  unit_cost numeric(12, 2) not null check (unit_cost >= 0)
);

alter table public.inv_purchase_orders enable row level security;
alter table public.inv_purchase_order_items enable row level security;

drop policy if exists inv_purchase_orders_read on public.inv_purchase_orders;
create policy inv_purchase_orders_read on public.inv_purchase_orders
  for select using (true);
drop policy if exists inv_purchase_orders_write on public.inv_purchase_orders;
create policy inv_purchase_orders_write on public.inv_purchase_orders
  for all to authenticated using (true) with check (true);

drop policy if exists inv_po_items_read on public.inv_purchase_order_items;
create policy inv_po_items_read on public.inv_purchase_order_items
  for select using (true);
drop policy if exists inv_po_items_write on public.inv_purchase_order_items;
create policy inv_po_items_write on public.inv_purchase_order_items
  for all to authenticated using (true) with check (true);

-- Sales orders ---------------------------------------------------------------
-- Selling counterpart to purchase orders. Stock leaves the shelf exactly
-- once, when an order ships: the app inserts stock-out movements (reason
-- "Sales order SO-xxxx shipped") and sets stock_deducted, which guards
-- against any second deduction. Cancellation is only allowed before
-- shipping, so no stock ever needs restoring.
create table if not exists public.inv_sales_orders (
  id uuid primary key default gen_random_uuid(),
  number text unique not null,
  customer_name text not null,
  status text not null default 'confirmed'
    check (status in ('confirmed', 'packed', 'shipped', 'delivered', 'cancelled')),
  due_at timestamptz not null,
  shipped_at timestamptz,
  delivered_at timestamptz,
  stock_deducted boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.inv_sales_order_items (
  id uuid primary key default gen_random_uuid(),
  sales_order_id uuid not null
    references public.inv_sales_orders (id) on delete cascade,
  product_id uuid not null references public.inv_products (id),
  quantity integer not null check (quantity > 0),
  unit_price numeric(12, 2) not null check (unit_price >= 0)
);

create index if not exists inv_so_items_order_idx
  on public.inv_sales_order_items (sales_order_id);
create index if not exists inv_sales_orders_status_idx
  on public.inv_sales_orders (status, due_at);

alter table public.inv_sales_orders enable row level security;
alter table public.inv_sales_order_items enable row level security;

drop policy if exists inv_sales_orders_read on public.inv_sales_orders;
create policy inv_sales_orders_read on public.inv_sales_orders
  for select using (true);
drop policy if exists inv_sales_orders_write on public.inv_sales_orders;
create policy inv_sales_orders_write on public.inv_sales_orders
  for all to authenticated using (true) with check (true);

drop policy if exists inv_so_items_read on public.inv_sales_order_items;
create policy inv_so_items_read on public.inv_sales_order_items
  for select using (true);
drop policy if exists inv_so_items_write on public.inv_sales_order_items;
create policy inv_so_items_write on public.inv_sales_order_items
  for all to authenticated using (true) with check (true);

-- Customers ------------------------------------------------------------------
-- The buying side of the sales cycle. Sales orders link here through
-- customer_id (added below); customer_name stays on the order as a
-- snapshot so walk-in orders still display without a customer record.
create table if not exists public.inv_customers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  contact_person text not null default '',
  email text not null default '',
  phone text not null default '',
  city text not null default '',
  segment text not null default 'retail'
    check (segment in ('retail', 'wholesale', 'corporate', 'online')),
  credit_limit numeric(14, 2) not null default 0 check (credit_limit >= 0),
  created_at timestamptz not null default now()
);

create unique index if not exists inv_customers_email_idx
  on public.inv_customers (lower(email)) where email <> '';

alter table public.inv_sales_orders
  add column if not exists customer_id uuid
    references public.inv_customers (id) on delete set null;

create index if not exists inv_sales_orders_customer_idx
  on public.inv_sales_orders (customer_id);

alter table public.inv_customers enable row level security;

drop policy if exists inv_customers_read on public.inv_customers;
create policy inv_customers_read on public.inv_customers
  for select using (true);
drop policy if exists inv_customers_write on public.inv_customers;
create policy inv_customers_write on public.inv_customers
  for all to authenticated using (true) with check (true);

insert into public.inv_customers (name, contact_person, email, phone, city, segment, credit_limit)
select * from (values
  ('City Mart Retail', 'Imran Sheikh', 'orders@citymart.example', '0301-2345678', 'Lahore', 'retail', 500000),
  ('Bright Office Solutions', 'Ayesha Malik', 'procurement@brightoffice.example', '0322-8765432', 'Islamabad', 'corporate', 300000),
  ('Home Essentials Store', 'Bilal Ahmed', 'sales@homeessentials.example', '0334-1122334', 'Faisalabad', 'retail', 250000),
  ('Al-Noor General Store', 'Muhammad Ramzan', 'alnoor.store@example.com', '0346-5566778', 'Gujrat', 'wholesale', 400000),
  ('StyleHub Online', 'Mahnoor Fatima', 'hello@stylehub.example', '0315-9988776', 'Karachi', 'online', 150000),
  ('Green Valley Grocers', 'Shahid Mehmood', 'orders@greenvalley.example', '0300-4455667', 'Rawalpindi', 'wholesale', 350000)
) as seed (name, contact_person, email, phone, city, segment, credit_limit)
where not exists (select 1 from public.inv_customers);

-- Returns --------------------------------------------------------------------
-- A return is raised against a shipped/delivered sales order and flows
-- requested -> approved -> received -> restocked (resellable) or closed
-- (damaged). Resellable units restock exactly once: the app inserts
-- stock-in movements (reason "Return RT-xxxx restocked (SO-xxxx)") and
-- sets restocked, which guards against any second restock. Damaged
-- returns never touch stock. Quantities are validated in the app
-- against what was sold minus earlier non-rejected returns, so a
-- customer can never return more than they bought.
create table if not exists public.inv_returns (
  id uuid primary key default gen_random_uuid(),
  number text unique not null,
  sales_order_id uuid not null
    references public.inv_sales_orders (id) on delete cascade,
  customer_id uuid references public.inv_customers (id) on delete set null,
  customer_name text not null default '',
  reason text not null default 'other'
    check (reason in ('damaged_item', 'wrong_item', 'quality_issue',
                      'changed_mind', 'expired', 'other')),
  condition text not null default 'resellable'
    check (condition in ('resellable', 'damaged')),
  status text not null default 'requested'
    check (status in ('requested', 'approved', 'received',
                      'restocked', 'closed', 'rejected')),
  note text not null default '',
  restocked boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.inv_return_items (
  id uuid primary key default gen_random_uuid(),
  return_id uuid not null
    references public.inv_returns (id) on delete cascade,
  product_id uuid not null references public.inv_products (id),
  quantity integer not null check (quantity > 0),
  unit_price numeric(12, 2) not null check (unit_price >= 0)
);

create index if not exists inv_return_items_return_idx
  on public.inv_return_items (return_id);
create index if not exists inv_returns_order_idx
  on public.inv_returns (sales_order_id);
create index if not exists inv_returns_customer_idx
  on public.inv_returns (customer_id);
create index if not exists inv_returns_status_idx
  on public.inv_returns (status, created_at desc);

alter table public.inv_returns enable row level security;
alter table public.inv_return_items enable row level security;

drop policy if exists inv_returns_read on public.inv_returns;
create policy inv_returns_read on public.inv_returns
  for select using (true);
drop policy if exists inv_returns_write on public.inv_returns;
create policy inv_returns_write on public.inv_returns
  for all to authenticated using (true) with check (true);

drop policy if exists inv_return_items_read on public.inv_return_items;
create policy inv_return_items_read on public.inv_return_items
  for select using (true);
drop policy if exists inv_return_items_write on public.inv_return_items;
create policy inv_return_items_write on public.inv_return_items
  for all to authenticated using (true) with check (true);
