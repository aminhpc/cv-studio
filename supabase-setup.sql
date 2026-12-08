-- CV Studio: one row per user holding all of their CVs.
create table if not exists public.cv_store (
  user_id uuid primary key references auth.users(id) on delete cascade,
  docs jsonb not null default '[]'::jsonb,
  custom jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.cv_store enable row level security;
drop policy if exists "Users manage their own CVs" on public.cv_store;
create policy "Users manage their own CVs" on public.cv_store
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
