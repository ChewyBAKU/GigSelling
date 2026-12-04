-- Run once in a fresh Supabase project as database owner.
create table public.admins (user_id uuid primary key references auth.users(id) on delete cascade);
create table public.listings (
 id bigint generated always as identity primary key, owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
 title text not null check(char_length(btrim(title)) between 10 and 80),
 category text not null check(category in ('PC Parts','Gaming PCs','Laptops','Accessories')),
 price integer not null check(price between 1 and 1000000),
 condition text not null check(condition in ('Used — excellent','Used — good','Like new','Brand new')),
 trade boolean not null default false, description text not null check(char_length(btrim(description)) between 30 and 240),
 status text not null default 'pending' check(status in ('pending','approved','rejected')),
 created_at timestamptz not null default now()
);
create table public.reports (id bigint generated always as identity primary key, listing_id bigint not null references public.listings(id) on delete cascade, reporter uuid not null default auth.uid() references auth.users(id) on delete cascade, reason text not null check(reason in ('fake','offensive','spam','scam','other')), created_at timestamptz not null default now(), unique(listing_id,reporter));
alter table public.admins enable row level security;
alter table public.listings enable row level security;
alter table public.reports enable row level security;
revoke all on public.admins, public.listings, public.reports from public, anon, authenticated;
create function public.is_admin() returns boolean language sql stable security definer set search_path = '' as $$ select exists(select 1 from public.admins where user_id=auth.uid()) $$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated;
grant select on public.listings to anon, authenticated;
grant insert(title,category,price,condition,trade,description) on public.listings to authenticated;
grant update(status) on public.listings to authenticated;
grant select, delete on public.reports to authenticated;
grant insert(listing_id,reason) on public.reports to authenticated;
create policy listing_read on public.listings for select using(status='approved' or owner=auth.uid() or public.is_admin());
create policy listing_submit on public.listings for insert to authenticated with check(owner=auth.uid() and status='pending');
create policy listing_moderate on public.listings for update to authenticated using(public.is_admin()) with check(public.is_admin());
create policy report_submit on public.reports for insert to authenticated with check(reporter=auth.uid() and exists(select 1 from public.listings l where l.id=listing_id and l.status='approved'));
create policy report_read on public.reports for select to authenticated using(public.is_admin());
create policy report_delete on public.reports for delete to authenticated using(public.is_admin());
-- Serialize submissions per user, enforce rate limit even via direct API.
create function public.limit_listing() returns trigger language plpgsql security definer set search_path='' as $$ begin
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(new.owner::text,0));
 if (select count(*) from public.listings where owner=new.owner and created_at > now()-interval '24 hours') >= 5 then raise exception 'Daily listing limit reached'; end if;
 return new; end $$;
revoke all on function public.limit_listing() from public;
create trigger listing_limit before insert on public.listings for each row execute function public.limit_listing();
-- After registering your own verified account, run separately (replace UUID):
-- insert into public.admins(user_id) values ('YOUR-USER-UUID');
create function public.is_verified() returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from auth.users where id=auth.uid() and email_confirmed_at is not null) $$;
revoke all on function public.is_verified() from public;
grant execute on function public.is_verified() to authenticated;
create policy verified_listing on public.listings as restrictive for insert to authenticated with check(public.is_verified());
create policy verified_report on public.reports as restrictive for insert to authenticated with check(public.is_verified());
