-- ACHEI Marketplace — Supabase schema
-- Execute in Supabase Dashboard > SQL Editor.
-- This script is designed for a fresh project.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  whatsapp text not null default '',
  city text not null default 'Santarém, PA',
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles add column if not exists whatsapp text not null default '';

create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(title) between 3 and 90),
  description text not null default '',
  price numeric(12,2) not null default 0 check (price >= 0),
  category text not null,
  condition text not null default 'Usado' check (condition in ('Novo','Usado')),
  city text not null,
  whatsapp text not null default '',
  status text not null default 'published' check (status in ('draft','published','sold','hidden')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists listings_public_created_idx
  on public.listings(status, created_at desc);
create index if not exists listings_owner_idx
  on public.listings(owner_id, created_at desc);
create index if not exists listings_category_idx
  on public.listings(category);

create table if not exists public.listing_images (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  image_path text not null,
  position smallint not null default 0 check (position between 0 and 4),
  created_at timestamptz not null default now(),
  unique (listing_id, position)
);

create table if not exists public.favorites (
  user_id uuid not null references public.profiles(id) on delete cascade,
  listing_id uuid not null references public.listings(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, whatsapp, city)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', ''),
    coalesce(new.raw_user_meta_data ->> 'whatsapp', ''),
    coalesce(new.raw_user_meta_data ->> 'city', 'Santarém, PA')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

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

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at before update on public.profiles
for each row execute procedure public.set_updated_at();

drop trigger if exists listings_set_updated_at on public.listings;
create trigger listings_set_updated_at before update on public.listings
for each row execute procedure public.set_updated_at();

alter table public.profiles enable row level security;
alter table public.listings enable row level security;
alter table public.listing_images enable row level security;
alter table public.favorites enable row level security;

drop policy if exists "Public profiles are viewable" on public.profiles;
create policy "Users view own profile"
on public.profiles for select to authenticated using (auth.uid() = id);

drop policy if exists "Users insert own profile" on public.profiles;
create policy "Users insert own profile"
on public.profiles for insert to authenticated with check (auth.uid() = id);

drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile"
on public.profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "Published listings or own listings are viewable" on public.listings;
create policy "Published listings or own listings are viewable"
on public.listings for select to anon, authenticated
using (status = 'published' or auth.uid() = owner_id);

drop policy if exists "Authenticated users create own listings" on public.listings;
create policy "Authenticated users create own listings"
on public.listings for insert to authenticated
with check (auth.uid() = owner_id);

drop policy if exists "Owners update own listings" on public.listings;
create policy "Owners update own listings"
on public.listings for update to authenticated
using (auth.uid() = owner_id) with check (auth.uid() = owner_id);

drop policy if exists "Owners delete own listings" on public.listings;
create policy "Owners delete own listings"
on public.listings for delete to authenticated
using (auth.uid() = owner_id);

drop policy if exists "Listing images are publicly readable" on public.listing_images;
create policy "Listing images are publicly readable"
on public.listing_images for select to anon, authenticated using (true);

drop policy if exists "Owners add images to own listings" on public.listing_images;
create policy "Owners add images to own listings"
on public.listing_images for insert to authenticated
with check (
  auth.uid() = owner_id and exists (
    select 1 from public.listings l
    where l.id = listing_id and l.owner_id = auth.uid()
  )
);

drop policy if exists "Owners remove images from own listings" on public.listing_images;
create policy "Owners remove images from own listings"
on public.listing_images for delete to authenticated
using (auth.uid() = owner_id);

drop policy if exists "Users view own favorites" on public.favorites;
create policy "Users view own favorites"
on public.favorites for select to authenticated using (auth.uid() = user_id);

drop policy if exists "Users add own favorites" on public.favorites;
create policy "Users add own favorites"
on public.favorites for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists "Users remove own favorites" on public.favorites;
create policy "Users remove own favorites"
on public.favorites for delete to authenticated using (auth.uid() = user_id);

-- Public image bucket. Only authenticated owners may upload under their own UID folder.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('listing-images', 'listing-images', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set
  public = true,
  file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists "Public can view listing images" on storage.objects;
create policy "Public can view listing images"
on storage.objects for select to anon, authenticated
using (bucket_id = 'listing-images');

drop policy if exists "Authenticated users upload to own folder" on storage.objects;
create policy "Authenticated users upload to own folder"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'listing-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "Users update files in own folder" on storage.objects;
create policy "Users update files in own folder"
on storage.objects for update to authenticated
using (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text)
with check (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "Users delete files in own folder" on storage.objects;
create policy "Users delete files in own folder"
on storage.objects for delete to authenticated
using (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text);
