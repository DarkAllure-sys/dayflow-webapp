-- DayFlow Supabase schema
-- Run this entire file once in Supabase: SQL Editor -> New query -> Run

create table if not exists public.dayflow_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  name text not null default 'DayFlow User',
  role text not null default 'Student',
  motto text not null default 'Small wins add up every single day.',
  avatar_color text not null default '#2563eb',
  avatar_image text,
  avatar_emoji text,
  updated_at timestamptz not null default now()
);

create table if not exists public.dayflow_app_data (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.dayflow_profiles enable row level security;
alter table public.dayflow_app_data enable row level security;

create policy "Profiles can be read by their owner"
  on public.dayflow_profiles for select
  using (auth.uid() = id);

create policy "Profiles can be created by their owner"
  on public.dayflow_profiles for insert
  with check (auth.uid() = id);

create policy "Profiles can be updated by their owner"
  on public.dayflow_profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

create policy "Profiles can be deleted by their owner"
  on public.dayflow_profiles for delete
  using (auth.uid() = id);

create policy "App data can be read by its owner"
  on public.dayflow_app_data for select
  using (auth.uid() = user_id);

create policy "App data can be created by its owner"
  on public.dayflow_app_data for insert
  with check (auth.uid() = user_id);

create policy "App data can be updated by its owner"
  on public.dayflow_app_data for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "App data can be deleted by its owner"
  on public.dayflow_app_data for delete
  using (auth.uid() = user_id);

create or replace function public.handle_new_dayflow_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.dayflow_profiles (id, email, name, role, motto)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'name', split_part(coalesce(new.email, 'DayFlow User'), '@', 1)),
    coalesce(new.raw_user_meta_data ->> 'role', 'Student'),
    'Stay focused and build daily momentum.'
  )
  on conflict (id) do nothing;

  insert into public.dayflow_app_data (user_id, data)
  values (new.id, '{}'::jsonb)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

create or replace trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_dayflow_user();
