-- Wood Chipper Tracker: run once in Supabase > SQL Editor.

create table public.members (
  login text primary key check (login = lower(login) and (login ~ '^[0-9]{11,15}$' or login like '%_@_%')),  -- email, or country code + number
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
  created_by    text default (coalesce(nullif(auth.jwt() ->> 'phone', ''), lower(auth.jwt() ->> 'email'))),
  created_at    timestamptz not null default now()
);

alter table public.members enable row level security;
alter table public.logs    enable row level security;

-- Role of the signed-in user (null if not on the members list).
create function public.my_role() returns text
language sql stable security definer set search_path = '' as
$$ select role from public.members where login = coalesce(nullif(auth.jwt() ->> 'phone', ''), lower(auth.jwt() ->> 'email')) $$;

grant execute on function public.my_role() to authenticated;

create policy "members read logs"  on public.logs for select to authenticated using (public.my_role() is not null);
create policy "editors add logs"   on public.logs for insert to authenticated with check (public.my_role() = 'editor');
create policy "editors edit logs"  on public.logs for update to authenticated using (public.my_role() = 'editor') with check (public.my_role() = 'editor');
create policy "editors delete logs" on public.logs for delete to authenticated using (public.my_role() = 'editor');

revoke all on public.logs, public.members from anon;
grant select, insert, update, delete on public.logs to authenticated;

-- Public dashboard: totals only, never farmer names or Aadhaar digits.
create function public.public_stats(p_from date default null, p_to date default null, p_village text default null, p_crop text default null)
returns jsonb language sql stable security definer set search_path = '' as $$
with f as (
  select * from public.logs
  where (p_from is null or log_date >= p_from) and (p_to is null or log_date <= p_to)
    and (p_village is null or lower(village) = p_village) and (p_crop is null or lower(crop) = p_crop)
),
m as (select to_char(log_date,'YYYY-MM') k, sum(hours) h, sum(amount) a from f group by 1),
v as (select lower(village) k, min(village) l, sum(hours) v from f group by 1),
c as (select lower(crop) k, min(crop) l, sum(extent_acres) v from f group by 1)
select jsonb_build_object(
  'farmers',  (select count(distinct lower(farmer_name || '|' || village || '|' || aadhaar_last4)) from f),
  'sessions', (select count(*) from f),
  'hours',    (select coalesce(sum(hours),0) from f),
  'acres',    (select coalesce(sum(extent_acres),0) from f),
  'amount',   (select coalesce(sum(amount),0) from f),
  'month_hours',   (select coalesce(jsonb_agg(jsonb_build_object('key',k,'label',k,'v',h)),'[]') from m),
  'month_amount',  (select coalesce(jsonb_agg(jsonb_build_object('key',k,'label',k,'v',a)),'[]') from m),
  'village_hours', (select coalesce(jsonb_agg(jsonb_build_object('key',k,'label',l,'v',v)),'[]') from v),
  'crop_acres',    (select coalesce(jsonb_agg(jsonb_build_object('key',k,'label',l,'v',v)),'[]') from c),
  'villages', (select coalesce(jsonb_agg(l order by k),'[]') from (select lower(village) k, min(village) l from public.logs group by 1) x),
  'crops',    (select coalesce(jsonb_agg(l order by k),'[]') from (select lower(crop) k, min(crop) l from public.logs group by 1) y)
) $$;
grant execute on function public.public_stats(date, date, text, text) to anon, authenticated;

-- Stops SMS sign-up for numbers not on the list (enable under Authentication > Hooks > Before User Created).
create function public.allow_listed_phone(event jsonb) returns jsonb
language sql stable security definer set search_path = '' as $$
select case when exists (select 1 from public.members where login = coalesce(nullif(event -> 'user' ->> 'phone', ''), lower(event -> 'user' ->> 'email')))
  then '{}'::jsonb
  else jsonb_build_object('error', jsonb_build_object('http_code', 403, 'message', 'This account has not been given access.'))
end $$;
revoke execute on function public.allow_listed_phone(jsonb) from public, anon, authenticated;
grant usage on schema public to supabase_auth_admin;
grant execute on function public.allow_listed_phone(jsonb) to supabase_auth_admin;

-- Add your people (lower-case email, or country code + number with no + or spaces):
-- insert into public.members values ('sangha@example.com','editor'), ('919800000001','viewer');
