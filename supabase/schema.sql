-- ============================================================
-- MediaPOS - Supabase Database Schema
-- Run this in Supabase SQL Editor
-- ============================================================

-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- ============================================================
-- BUSINESSES TABLE
-- ============================================================
create table businesses (
  id uuid primary key default uuid_generate_v4(),
  name text not null,
  owner_id uuid,
  low_stock_threshold integer not null default 10,
  currency text not null default 'USD',
  created_at timestamptz not null default now()
);

-- ============================================================
-- PROFILES TABLE (extends auth.users)
-- ============================================================
create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text not null,
  role text not null check (role in ('owner', 'cashier')),
  business_id uuid references businesses(id) on delete set null,
  avatar_url text,
  created_at timestamptz not null default now()
);

-- Add owner_id FK after profiles is created
alter table businesses
  add constraint businesses_owner_id_fkey
  foreign key (owner_id) references profiles(id) on delete set null;

-- ============================================================
-- PRODUCTS TABLE
-- ============================================================
create table products (
  id uuid primary key default uuid_generate_v4(),
  business_id uuid not null references businesses(id) on delete cascade,
  name text not null,
  barcode text,
  description text,
  price decimal(10, 2) not null default 0.00,
  cost_price decimal(10, 2) not null default 0.00,
  category text,
  image_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index products_barcode_idx on products(barcode);
create index products_business_id_idx on products(business_id);

-- ============================================================
-- INVENTORY TABLE
-- ============================================================
create table inventory (
  id uuid primary key default uuid_generate_v4(),
  product_id uuid not null unique references products(id) on delete cascade,
  business_id uuid not null references businesses(id) on delete cascade,
  quantity integer not null default 0,
  low_stock_threshold integer,  -- overrides business default if set
  updated_at timestamptz not null default now()
);

create index inventory_business_id_idx on inventory(business_id);
create index inventory_product_id_idx on inventory(product_id);

-- ============================================================
-- SALES TABLE
-- ============================================================
create table sales (
  id uuid primary key default uuid_generate_v4(),
  business_id uuid not null references businesses(id) on delete cascade,
  cashier_id uuid not null references profiles(id),
  subtotal decimal(10, 2) not null default 0.00,
  discount decimal(10, 2) not null default 0.00,
  total decimal(10, 2) not null default 0.00,
  payment_method text not null default 'cash' check (payment_method in ('cash', 'card', 'mobile')),
  notes text,
  created_at timestamptz not null default now()
);

create index sales_business_id_idx on sales(business_id);
create index sales_cashier_id_idx on sales(cashier_id);
create index sales_created_at_idx on sales(created_at);

-- ============================================================
-- SALE ITEMS TABLE
-- ============================================================
create table sale_items (
  id uuid primary key default uuid_generate_v4(),
  sale_id uuid not null references sales(id) on delete cascade,
  product_id uuid not null references products(id),
  product_name text not null,  -- snapshot of name at time of sale
  quantity integer not null default 1,
  unit_price decimal(10, 2) not null,
  discount decimal(10, 2) not null default 0.00,
  subtotal decimal(10, 2) not null
);

create index sale_items_sale_id_idx on sale_items(sale_id);

-- ============================================================
-- CASHIER PERMISSIONS TABLE
-- ============================================================
create table cashier_permissions (
  id uuid primary key default uuid_generate_v4(),
  business_id uuid not null references businesses(id) on delete cascade,
  cashier_id uuid not null references profiles(id) on delete cascade,
  can_add_products boolean not null default false,
  can_edit_products boolean not null default false,
  can_delete_products boolean not null default false,
  can_view_reports boolean not null default false,
  can_apply_discounts boolean not null default false,
  can_manage_inventory boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(business_id, cashier_id)
);

-- ============================================================
-- INVENTORY ALERTS TABLE
-- ============================================================
create table inventory_alerts (
  id uuid primary key default uuid_generate_v4(),
  business_id uuid not null references businesses(id) on delete cascade,
  product_id uuid not null references products(id) on delete cascade,
  current_quantity integer not null,
  threshold integer not null,
  is_resolved boolean not null default false,
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);

-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================

alter table businesses enable row level security;
alter table profiles enable row level security;
alter table products enable row level security;
alter table inventory enable row level security;
alter table sales enable row level security;
alter table sale_items enable row level security;
alter table cashier_permissions enable row level security;
alter table inventory_alerts enable row level security;

-- Profiles: users can read/update their own profile
create policy "Users can view own profile"
  on profiles for select
  using (auth.uid() = id);

create policy "Users can update own profile"
  on profiles for update
  using (auth.uid() = id);

create policy "Users can insert own profile"
  on profiles for insert
  with check (auth.uid() = id);

-- Businesses: members can read, only owner can write
create policy "Business members can view their business"
  on businesses for select
  using (
    id in (select business_id from profiles where id = auth.uid())
  );

create policy "Owner can update their business"
  on businesses for update
  using (owner_id = auth.uid());

create policy "Users can create a business"
  on businesses for insert
  with check (owner_id = auth.uid());

-- Products: business members can view; only owners or permitted cashiers can write
create policy "Business members can view products"
  on products for select
  using (
    business_id in (select business_id from profiles where id = auth.uid())
  );

create policy "Owner can manage products"
  on products for all
  using (
    business_id in (
      select business_id from profiles where id = auth.uid() and role = 'owner'
    )
  );

create policy "Cashier can add products if permitted"
  on products for insert
  with check (
    business_id in (
      select cp.business_id from cashier_permissions cp
      where cp.cashier_id = auth.uid() and cp.can_add_products = true
    )
  );

create policy "Cashier can edit products if permitted"
  on products for update
  using (
    business_id in (
      select cp.business_id from cashier_permissions cp
      where cp.cashier_id = auth.uid() and cp.can_edit_products = true
    )
  );

-- Inventory: business members can view; owners and permitted cashiers can write
create policy "Business members can view inventory"
  on inventory for select
  using (
    business_id in (select business_id from profiles where id = auth.uid())
  );

create policy "Owner can manage inventory"
  on inventory for all
  using (
    business_id in (
      select business_id from profiles where id = auth.uid() and role = 'owner'
    )
  );

create policy "Cashier can manage inventory if permitted"
  on inventory for update
  using (
    business_id in (
      select cp.business_id from cashier_permissions cp
      where cp.cashier_id = auth.uid() and cp.can_manage_inventory = true
    )
  );

-- Sales: all business members can view and create; only owner can delete
create policy "Business members can view sales"
  on sales for select
  using (
    business_id in (select business_id from profiles where id = auth.uid())
  );

create policy "Business members can create sales"
  on sales for insert
  with check (
    business_id in (select business_id from profiles where id = auth.uid())
    and cashier_id = auth.uid()
  );

-- Sale items follow sale access
create policy "Business members can view sale items"
  on sale_items for select
  using (
    sale_id in (
      select id from sales
      where business_id in (select business_id from profiles where id = auth.uid())
    )
  );

create policy "Business members can create sale items"
  on sale_items for insert
  with check (
    sale_id in (
      select id from sales where cashier_id = auth.uid()
    )
  );

-- Cashier permissions: only owners can manage
create policy "Business members can view permissions"
  on cashier_permissions for select
  using (
    business_id in (select business_id from profiles where id = auth.uid())
    or cashier_id = auth.uid()
  );

create policy "Owner can manage cashier permissions"
  on cashier_permissions for all
  using (
    business_id in (
      select business_id from profiles where id = auth.uid() and role = 'owner'
    )
  );

-- Inventory alerts: business members can view
create policy "Business members can view alerts"
  on inventory_alerts for select
  using (
    business_id in (select business_id from profiles where id = auth.uid())
  );

-- ============================================================
-- TRIGGERS & FUNCTIONS
-- ============================================================

-- Auto-create profile on signup
create or replace function handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, full_name, role)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    coalesce(new.raw_user_meta_data->>'role', 'cashier')
  );
  return new;
end;
$$ language plpgsql security definer set search_path = public;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure handle_new_user();

-- Update updated_at timestamp
create or replace function update_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger products_updated_at
  before update on products
  for each row execute procedure update_updated_at();

create trigger inventory_updated_at
  before update on inventory
  for each row execute procedure update_updated_at();

create trigger cashier_permissions_updated_at
  before update on cashier_permissions
  for each row execute procedure update_updated_at();

-- Auto-create inventory record when product is added
create or replace function create_inventory_for_product()
returns trigger as $$
begin
  insert into public.inventory (product_id, business_id, quantity)
  values (new.id, new.business_id, 0);
  return new;
end;
$$ language plpgsql security definer set search_path = public;

create trigger on_product_created
  after insert on products
  for each row execute procedure create_inventory_for_product();

-- Deduct inventory on sale
create or replace function deduct_inventory_on_sale_item()
returns trigger as $$
declare
  v_business_id uuid;
  v_threshold integer;
  v_current_qty integer;
begin
  -- Get current inventory
  select i.quantity, coalesce(i.low_stock_threshold, b.low_stock_threshold), s.business_id
  into v_current_qty, v_threshold, v_business_id
  from sale_items si
  join sales s on s.id = si.sale_id
  join inventory i on i.product_id = si.product_id
  join businesses b on b.id = s.business_id
  where si.id = new.id;

  -- Deduct quantity
  update inventory
  set quantity = quantity - new.quantity
  where product_id = new.product_id;

  -- Check for low stock
  v_current_qty := v_current_qty - new.quantity;
  if v_current_qty <= v_threshold then
    insert into inventory_alerts (business_id, product_id, current_quantity, threshold)
    values (v_business_id, new.product_id, v_current_qty, v_threshold)
    on conflict do nothing;
  end if;

  return new;
end;
$$ language plpgsql security definer set search_path = public;

create trigger on_sale_item_created
  after insert on sale_items
  for each row execute procedure deduct_inventory_on_sale_item();
