-- Placio : base de données Supabase
-- À coller une fois dans Supabase > SQL Editor > New query > Run.
-- Sécurité : les visiteurs (clé anon) peuvent lire et proposer, jamais valider
-- une annonce ni s'offrir une mise en avant : seul le paiement (webhook) ou
-- l'administrateur le fait.

-- 1. Prix signalés par la communauté
create table if not exists public.price_reports (
  id         bigint generated always as identity primary key,
  osm_id     text not null check (char_length(osm_id) <= 40),
  lat        double precision not null check (lat between -90 and 90),
  lon        double precision not null check (lon between -180 and 180),
  ph         numeric check (ph is null or (ph >= 0 and ph < 100)),
  day        numeric check (day is null or (day >= 0 and day < 500)),
  cur        text not null default 'EUR' check (char_length(cur) = 3),
  vehicle    text not null default 'car' check (vehicle in ('car', 'moto')),
  created_at timestamptz not null default now(),
  check (ph is not null or day is not null)
);
create index if not exists price_reports_geo on public.price_reports (lat, lon);
alter table public.price_reports enable row level security;
create policy "lecture publique des prix" on public.price_reports
  for select using (created_at > now() - interval '180 days');
create policy "signalement anonyme" on public.price_reports
  for insert with check (created_at > now() - interval '1 minute');

-- 2. Annonces (places, box, places moto)
create table if not exists public.listings (
  id            uuid primary key,
  kind          text not null check (kind in ('place', 'box', 'moto')),
  owner_type    text not null check (owner_type in ('part', 'pro')),
  title         text not null check (char_length(title) between 3 and 80),
  description   text check (char_length(description) <= 1000),
  lat           double precision not null,
  lon           double precision not null,
  address       text check (char_length(address) <= 200),
  price_hour    numeric check (price_hour is null or price_hour >= 0),
  price_day     numeric check (price_day is null or price_day >= 0),
  price_month   numeric check (price_month is null or price_month >= 0),
  cur           text not null default 'EUR',
  contact_phone text check (char_length(contact_phone) <= 30),
  contact_email text check (char_length(contact_email) <= 120),
  plan          text not null,
  status        text not null default 'pending' check (status in ('pending', 'active', 'expired', 'rejected')),
  expires_at    timestamptz,
  boost_until   timestamptz,
  created_at    timestamptz not null default now()
);
create index if not exists listings_geo on public.listings (lat, lon);
alter table public.listings enable row level security;
create policy "lecture des annonces en ligne" on public.listings
  for select using (status = 'active' and expires_at > now());
create policy "dépôt d'annonce en attente de paiement" on public.listings
  for insert with check (status = 'pending' and expires_at is null and boost_until is null);

-- 3. Activation après paiement (appelée par la fonction webhook Stripe, clé service)
create or replace function public.activate_listing(p_id uuid, p_plan text)
returns void language plpgsql security definer set search_path = public as $$
declare d int; b int;
begin
  d := case when p_plan like 'pro_%' then 30 else 60 end;
  b := nullif(split_part(p_plan, '_', 2), '')::int;
  update listings
     set status = 'active',
         expires_at = greatest(coalesce(expires_at, now()), now()) + make_interval(days => d),
         boost_until = case when coalesce(b, 0) > 0 then greatest(coalesce(boost_until, now()), now()) + make_interval(days => b) else boost_until end
   where id = p_id;
end $$;

create or replace function public.boost_listing(p_id uuid, p_days int)
returns void language plpgsql security definer set search_path = public as $$
begin
  update listings
     set boost_until = greatest(coalesce(boost_until, now()), now()) + make_interval(days => p_days)
   where id = p_id and status = 'active';
end $$;

revoke all on function public.activate_listing(uuid, text) from anon, authenticated;
revoke all on function public.boost_listing(uuid, int) from anon, authenticated;
