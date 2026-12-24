-- Wood Chipper Tracker: run once in Supabase > SQL Editor.

create table public.members (
  email text primary key check (email = lower(email)),
  role  text not null check (role in ('editor','viewer'))
);

create table public.logs (
  id            uuid primary key default gen_random_uuid(),
  log_date      date not null,
  farmer_name   text not null check (length(trim(farmer_name)) between 1 and 100),
  aadhaar_last4 text not null check (aadhaar_last4 ~ '^[0-9]{4}$'),
  village       text not null check (length(trim(village)) between 1 and 100),
  extent_acres  numeric(8,3)  not null check (extent_acres > 0),
  crop          text not null check (length(trim(crop)) between 1 and 60),
  hours         numeric(5,2)  not null check (hours > 0 and hours <= 24),
  amount        numeric(10,2) not null check (amount >= 0),
  created_by    text default (auth.jwt() ->> 'email'),
  created_at    timestamptz not null default now()
);

alter table public.members enable row level security;
alter table public.logs    enable row level security;

-- Role of the signed-in user (null if not on the members list).
create function public.my_role() returns text
language sql stable security definer set search_path = '' as
$$ select role from public.members where email = lower(auth.jwt() ->> 'email') $$;

create policy "members read logs"  on public.logs for select to authenticated using (public.my_role() is not null);
create policy "editors add logs"   on public.logs for insert to authenticated with check (public.my_role() = 'editor');
create policy "editors edit logs"  on public.logs for update to authenticated using (public.my_role() = 'editor') with check (public.my_role() = 'editor');
create policy "editors delete logs" on public.logs for delete to authenticated using (public.my_role() = 'editor');

revoke all on public.logs, public.members from anon;
grant select, insert, update, delete on public.logs to authenticated;

-- Add your people (lower-case emails), then create the same users in Authentication > Users.
-- insert into public.members values ('sangha@example.com','editor'), ('rotary@example.com','viewer');
