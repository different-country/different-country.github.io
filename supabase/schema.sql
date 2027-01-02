-- Run in Supabase SQL Editor. Enable Auth before deploying the client.
create extension if not exists pgcrypto;

create table if not exists public.country_entries (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  capital text,
  gov text,
  motto text,
  description text,
  flag_path text,
  author_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
create table if not exists public.world_maps (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  owner_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

alter table public.country_entries enable row level security;
alter table public.world_maps enable row level security;
alter table public.admins enable row level security;

create policy "Anyone can read published countries"
on public.country_entries for select using (true);
create policy "Signed-in users can submit countries"
on public.country_entries for insert to authenticated
with check (auth.uid() = author_id);
-- Country articles are intentionally admin-editable only.
create policy "Only admins can edit country articles"
on public.country_entries for update to authenticated
using (exists(select 1 from public.admins a where a.user_id=auth.uid()))
with check (exists(select 1 from public.admins a where a.user_id=auth.uid()));
create policy "Only admins can delete country articles"
on public.country_entries for delete to authenticated
using (exists(select 1 from public.admins a where a.user_id=auth.uid()));

create policy "Anyone can read public maps"
on public.world_maps for select using (true);
create policy "Signed-in users can create maps"
on public.world_maps for insert to authenticated
with check (auth.uid() = owner_id);
create policy "Only map owner can update own map"
on public.world_maps for update to authenticated
using (auth.uid() = owner_id)
with check (auth.uid() = owner_id);
create policy "Only map owner can delete own map"
on public.world_maps for delete to authenticated
using (auth.uid() = owner_id);

-- Keep the admins table private: users can never grant themselves admin rights.
create policy "Users can read only their own admin status"
on public.admins for select to authenticated using (auth.uid() = user_id);

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('country-flags','country-flags',true,3145728,array['image/png','image/jpeg','image/webp','image/svg+xml'])
on conflict (id) do nothing;
create policy "Public can view country flags"
on storage.objects for select using (bucket_id='country-flags');
create policy "Authenticated users upload their own flags"
on storage.objects for insert to authenticated
with check (bucket_id='country-flags' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "Users can replace their own pending flag files"
on storage.objects for update to authenticated
using (bucket_id='country-flags' and (storage.foldername(name))[1]=auth.uid()::text)
with check (bucket_id='country-flags' and (storage.foldername(name))[1]=auth.uid()::text);

-- Territory ownership for the interactive map editor.
create table if not exists public.map_territories (
  map_id uuid not null references public.world_maps(id) on delete cascade,
  feature_key text not null,
  feature_level text not null check (feature_level in ('country','region')),
  feature_name text not null,
  owner_country text not null,
  updated_by uuid not null references auth.users(id) on delete cascade,
  updated_at timestamptz not null default now(),
  primary key (map_id, feature_key)
);
alter table public.map_territories enable row level security;
create policy "Anyone can read map territory colors"
on public.map_territories for select using (true);
create policy "Only map owner can assign territories"
on public.map_territories for insert to authenticated
with check (updated_by = auth.uid() and exists(select 1 from public.world_maps m where m.id=map_id and m.owner_id=auth.uid()));
create policy "Only map owner can update territory assignments"
on public.map_territories for update to authenticated
using (exists(select 1 from public.world_maps m where m.id=map_id and m.owner_id=auth.uid()))
with check (updated_by = auth.uid() and exists(select 1 from public.world_maps m where m.id=map_id and m.owner_id=auth.uid()));
create policy "Only map owner can remove territory assignments"
on public.map_territories for delete to authenticated
using (exists(select 1 from public.world_maps m where m.id=map_id and m.owner_id=auth.uid()));
