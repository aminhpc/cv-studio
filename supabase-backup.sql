-- CV Studio safety net: keep the previous copy every time a user's CVs change.
create table if not exists public.cv_store_history (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  docs jsonb not null,
  custom jsonb not null default '[]'::jsonb,
  saved_at timestamptz not null default now()
);
alter table public.cv_store_history enable row level security;
drop policy if exists "Users read their own history" on public.cv_store_history;
create policy "Users read their own history" on public.cv_store_history
  for select using (auth.uid() = user_id);

create or replace function public.cv_store_keep_old() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if old.docs is distinct from new.docs then
    insert into public.cv_store_history(user_id, docs, custom) values (old.user_id, old.docs, old.custom);
    -- keep the 30 newest copies per user
    delete from public.cv_store_history h
     where h.user_id = old.user_id
       and h.id not in (select id from public.cv_store_history where user_id = old.user_id order by id desc limit 30);
  end if;
  return new;
end $$;

drop trigger if exists cv_store_keep_old on public.cv_store;
create trigger cv_store_keep_old before update on public.cv_store
  for each row execute function public.cv_store_keep_old();
