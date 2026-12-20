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
-- Vérification du propriétaire : badge « Propriétaire vérifié » attribué uniquement par l'administrateur
alter table public.listings add column if not exists verified boolean not null default false;
alter table public.listings add column if not exists verification text not null default 'none'
  check (verification in ('none', 'pending', 'verified', 'rejected'));
alter table public.listings add column if not exists verified_at timestamptz;
create policy "dépôt d'annonce en attente de paiement" on public.listings
  for insert with check (status = 'pending' and expires_at is null and boost_until is null
                         and verified = false and verification in ('none', 'pending') and verified_at is null);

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

-- 4. Justificatifs de propriété (jamais lisibles par le public)
create table if not exists public.listing_proofs (
  id          bigint generated always as identity primary key,
  listing_id  uuid not null references public.listings(id) on delete cascade,
  proof_type  text not null check (proof_type in ('foncier', 'bail', 'copro', 'kbis')),
  holder_name text not null check (char_length(holder_name) between 2 and 120),
  proof_path  text not null check (char_length(proof_path) <= 200),
  id_path     text not null check (char_length(id_path) <= 200),
  created_at  timestamptz not null default now()
);
alter table public.listing_proofs enable row level security;
create policy "dépôt de justificatif" on public.listing_proofs
  for insert with check (created_at > now() - interval '1 minute');
-- aucune policy select : seuls l'administrateur et la clé service les lisent

-- Fichiers : bucket privé « proofs », dépôt autorisé, lecture interdite au public
insert into storage.buckets (id, name, public, file_size_limit)
values ('proofs', 'proofs', false, 10485760)
on conflict (id) do nothing;
create policy "dépôt des justificatifs" on storage.objects
  for insert to anon, authenticated with check (bucket_id = 'proofs');

-- Validation par l'administrateur (SQL Editor) après contrôle des pièces :
--   select public.verify_listing('<id de l''annonce>', true);   -- badge accordé
--   select public.verify_listing('<id de l''annonce>', false);  -- justificatif refusé
-- Contrôler : nom du justificatif = nom de la pièce d'identité, adresse du justificatif = adresse de l'annonce.
create or replace function public.verify_listing(p_id uuid, p_ok boolean)
returns void language plpgsql security definer set search_path = public as $$
begin
  update listings
     set verified = p_ok,
         verification = case when p_ok then 'verified' else 'rejected' end,
         verified_at = case when p_ok then now() else null end
   where id = p_id;
end $$;
revoke all on function public.verify_listing(uuid, boolean) from anon, authenticated;

-- 5. Demandes de réservation (lisibles seulement par l'administrateur ; le conducteur
--    envoie aussi sa demande directement au propriétaire par SMS ou e-mail depuis l'app)
create table if not exists public.bookings (
  id         uuid primary key,
  listing_id uuid not null references public.listings(id) on delete cascade,
  start      timestamptz not null,
  "end"      timestamptz not null check ("end" > start),
  hours      int not null check (hours between 1 and 8760),
  total      numeric check (total is null or total >= 0),
  cur        text not null default 'EUR',
  name       text check (char_length(name) <= 80),
  phone      text check (char_length(phone) <= 30),
  email      text check (char_length(email) <= 120),
  plate      text check (char_length(plate) <= 15),
  message    text check (char_length(message) <= 500),
  status     text not null default 'requested' check (status in ('requested', 'confirmed', 'cancelled')),
  created_at timestamptz not null default now(),
  check (phone is not null or email is not null)
);
alter table public.bookings enable row level security;
create policy "demande de réservation" on public.bookings
  for insert with check (status = 'requested' and created_at > now() - interval '1 minute');

-- =====================================================================
-- v5 : communauté, avis, historique d'occupation, partenaires, Premium
-- =====================================================================

-- 6. Signalements communautaires (place libre/occupée, complet, tarif faux, entrée
--    inaccessible, info erronée). "device" est un identifiant aléatoire généré sur le
--    téléphone (aucune donnée personnelle). Durée de vie gérée côté app (10 min à 30 j).
create table if not exists public.signals (
  id         uuid primary key,
  type       text not null check (type in ('free_spot','taken','avail','full','price','blocked','wrong')),
  osm_id     text check (char_length(osm_id) <= 40),
  lat        double precision not null check (lat between -90 and 90),
  lon        double precision not null check (lon between -180 and 180),
  note       text check (char_length(note) <= 200),
  device     text not null check (char_length(device) between 8 and 40),
  created_at timestamptz not null default now()
);
create index if not exists signals_geo on public.signals (lat, lon, created_at desc);
alter table public.signals enable row level security;
create policy "lecture publique des signalements" on public.signals
  for select using (created_at > now() - interval '31 days');
create policy "signalement anonyme" on public.signals
  for insert with check (created_at > now() - interval '1 minute');

-- 7. Votes de validation (un vote par appareil et par signalement)
create table if not exists public.signal_votes (
  signal_id  uuid not null references public.signals(id) on delete cascade,
  device     text not null check (char_length(device) between 8 and 40),
  up         boolean not null,
  created_at timestamptz not null default now(),
  primary key (signal_id, device)
);
alter table public.signal_votes enable row level security;
create policy "lecture des votes" on public.signal_votes for select using (true);
create policy "vote anonyme" on public.signal_votes
  for insert with check (created_at > now() - interval '1 minute');
-- l'identifiant d'appareil du votant n'est jamais lisible
revoke select on public.signal_votes from anon, authenticated;
grant select (signal_id, up, created_at) on public.signal_votes to anon, authenticated;

-- empêcher de valider son propre signalement
create or replace function public.no_self_vote() returns trigger language plpgsql as $$
begin
  if exists (select 1 from public.signals s where s.id = new.signal_id and s.device = new.device) then
    raise exception 'self vote';
  end if;
  return new;
end $$;
drop trigger if exists signal_votes_no_self on public.signal_votes;
create trigger signal_votes_no_self before insert on public.signal_votes
  for each row execute function public.no_self_vote();

-- 8. Avis (note 1 à 5 + commentaire court), un avis par appareil et par parking
create table if not exists public.reviews (
  id         bigint generated always as identity primary key,
  osm_id     text not null check (char_length(osm_id) <= 40),
  rating     smallint not null check (rating between 1 and 5),
  comment    text check (char_length(comment) <= 500),
  device     text not null check (char_length(device) between 8 and 40),
  created_at timestamptz not null default now(),
  unique (osm_id, device)
);
alter table public.reviews enable row level security;
create policy "lecture publique des avis" on public.reviews for select using (true);
create policy "avis anonyme" on public.reviews
  for insert with check (created_at > now() - interval '1 minute');
revoke select on public.reviews from anon, authenticated;
grant select (id, osm_id, rating, comment, created_at) on public.reviews to anon, authenticated;

-- 9. Échantillons d'occupation (taux observé sur les flux temps réel) : base des
--    prédictions partagées. Aucune donnée liée à l'utilisateur.
create table if not exists public.occupancy_samples (
  id         bigint generated always as identity primary key,
  osm_id     text not null check (char_length(osm_id) <= 40),
  lat        double precision not null,
  lon        double precision not null,
  occ        real not null check (occ between 0 and 1),
  created_at timestamptz not null default now()
);
create index if not exists occupancy_samples_osm on public.occupancy_samples (osm_id, created_at desc);
alter table public.occupancy_samples enable row level security;
create policy "lecture des échantillons" on public.occupancy_samples for select using (true);
create policy "échantillon anonyme" on public.occupancy_samples
  for insert with check (created_at > now() - interval '1 minute');
-- vue agrégée par parking, jour de semaine et heure (pour un futur modèle serveur)
create or replace view public.occupancy_profile as
  select osm_id, extract(isodow from created_at)::int as dow, extract(hour from created_at)::int as hour,
         avg(occ)::real as occ, count(*) as n
    from public.occupancy_samples
   where created_at > now() - interval '120 days'
   group by 1, 2, 3;

-- 10. Partenaires (exploitants, gestionnaires) et commissions — architecture prête,
--     alimentée uniquement côté serveur (clé service), jamais depuis l'app.
create table if not exists public.partners (
  id             uuid primary key default gen_random_uuid(),
  name           text not null,
  kind           text not null check (kind in ('operator','owner_pro','affiliate')),
  osm_ids        text[] not null default '{}',
  api_url        text,           -- flux de disponibilité / réservation de l'exploitant
  commission_pct numeric check (commission_pct between 0 and 100),
  active         boolean not null default true,
  created_at     timestamptz not null default now()
);
alter table public.partners enable row level security;
create policy "partenaires actifs visibles" on public.partners for select using (active);
revoke select on public.partners from anon, authenticated;
grant select (id, name, kind, osm_ids, active) on public.partners to anon, authenticated;

alter table public.bookings add column if not exists partner_id uuid references public.partners(id);
alter table public.bookings add column if not exists commission numeric check (commission is null or commission >= 0);

-- 11. Abonnements Premium (écrits uniquement par le webhook Stripe avec la clé service).
--     L'app ne fait que lire l'état ; la vérification côté serveur remplace alors le
--     déverrouillage local "?premium=1" (voir README).
create table if not exists public.premium_subscriptions (
  device       text primary key check (char_length(device) between 8 and 40),
  email        text,
  stripe_sub   text,
  valid_until  timestamptz not null,
  updated_at   timestamptz not null default now()
);
alter table public.premium_subscriptions enable row level security;
-- aucune policy : ni lecture ni écriture publique ; exposer via une fonction
create or replace function public.premium_until(p_device text) returns timestamptz
  language sql security definer set search_path = public stable as $$
  select valid_until from public.premium_subscriptions where device = p_device
$$;
grant execute on function public.premium_until(text) to anon, authenticated;
