-- =====================================================================
--  SPEDYCJA FLOTA – baza dla aplikacji kierowcy i panelu spedytora
--  Wklej CAŁOŚĆ w Supabase: SQL Editor → New query → Run.
--  Można uruchomić ponownie – niczego nie zepsuje.
-- =====================================================================

-- ---------- PROFILE (kierowcy i spedytorzy) ----------
create table if not exists public.profile (
  id        uuid primary key references auth.users(id) on delete cascade,
  login     text unique,
  imie      text,
  tel       text,
  pojazd    text,
  naczepa   text,
  rola      text not null default 'kierowca' check (rola in ('kierowca','spedytor')),
  stan      text not null default 'czeka'    check (stan in ('czeka','ok','blokada')),
  lat double precision, lon double precision, spd double precision, poz_t timestamptz,
  status    text, status_t timestamptz,
  utworzono timestamptz not null default now()
);

-- ---------- ZGŁOSZENIA STATUSÓW (jazda, pauza, załadunek…) ----------
create table if not exists public.zgloszenia (
  id bigserial primary key,
  kierowca uuid not null references public.profile(id) on delete cascade,
  typ text not null, uwagi text, zlecenie text,
  lat double precision, lon double precision, spd double precision,
  t timestamptz not null default now()
);
create index if not exists zgloszenia_k_t on public.zgloszenia(kierowca, t desc);

-- ---------- POZYCJE GPS (zapis trasy) ----------
create table if not exists public.pozycje (
  id bigserial primary key,
  kierowca uuid not null references public.profile(id) on delete cascade,
  lat double precision not null, lon double precision not null, spd double precision,
  t timestamptz not null default now()
);
create index if not exists pozycje_k_t on public.pozycje(kierowca, t);

-- ---------- CZAT + ZDJĘCIA ----------
create table if not exists public.wiadomosci (
  id bigserial primary key,
  kierowca uuid not null references public.profile(id) on delete cascade,  -- czyja to rozmowa
  od uuid not null references public.profile(id) on delete cascade,        -- kto napisał
  tekst text, foto text, rodzaj text, zlecenie text,
  czyt boolean not null default false,
  t timestamptz not null default now()
);
create index if not exists wiadomosci_k_id on public.wiadomosci(kierowca, id);

-- ---------- ZLECENIA DLA KIEROWCÓW ----------
create table if not exists public.zlecenia (
  id bigserial primary key,
  kierowca uuid references public.profile(id) on delete set null,
  nr text not null,
  status int not null default 2,          -- 2 potwierdzone, 3 w trasie, 4 rozładowane
  zal jsonb not null default '{}'::jsonb, -- {adres,data,okno,firma,ref}
  roz jsonb not null default '{}'::jsonb,
  towar text, waga text, uwagi text,
  utworzono timestamptz not null default now()
);

-- ---------- FUNKCJE POMOCNICZE ----------
create or replace function public.jest_spedytorem() returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from profile where id = auth.uid() and rola = 'spedytor' and stan = 'ok');
$$;
create or replace function public.jest_aktywny() returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from profile where id = auth.uid() and stan = 'ok');
$$;

-- nowe konto → profil (pierwszy spedytor dostaje dostęp od razu, reszta czeka na akceptację)
create or replace function public.nowe_konto() returns trigger
language plpgsql security definer set search_path = public as $$
declare m jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb); r text := 'kierowca'; s text := 'czeka';
begin
  if not (m ? 'rola') then return new; end if;   -- konta programu biurowego (bez roli) nie trafiają do listy kierowców
  if m->>'rola' = 'spedytor' then
    r := 'spedytor';
    if not exists(select 1 from profile where rola = 'spedytor') then s := 'ok'; end if;
  end if;
  insert into profile(id, login, imie, tel, pojazd, rola, stan)
  values (new.id, coalesce(m->>'login', split_part(new.email,'@',1)), m->>'imie', m->>'tel', upper(nullif(m->>'pojazd','')), r, s)
  on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists sf_nowe_konto on auth.users;
create trigger sf_nowe_konto after insert on auth.users for each row execute function public.nowe_konto();

-- kierowca nie może sam nadać sobie roli ani odblokować konta
create or replace function public.chron_profil() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not public.jest_spedytorem() then   -- zmiany z panelu Supabase (Table Editor) przechodzą
    new.rola := old.rola; new.stan := old.stan; new.login := old.login;
  end if;
  return new;
end $$;
drop trigger if exists sf_chron_profil on public.profile;
create trigger sf_chron_profil before update on public.profile for each row execute function public.chron_profil();

-- ostatnia pozycja i status kierowcy (do mapy na żywo)
create or replace function public.po_pozycji() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update profile set lat = new.lat, lon = new.lon, spd = new.spd, poz_t = new.t
   where id = new.kierowca and (poz_t is null or poz_t <= new.t);
  return new;
end $$;
drop trigger if exists sf_po_pozycji on public.pozycje;
create trigger sf_po_pozycji after insert on public.pozycje for each row execute function public.po_pozycji();

create or replace function public.po_zgloszeniu() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update profile set status = new.typ, status_t = new.t,
         lat = coalesce(new.lat, lat), lon = coalesce(new.lon, lon)
   where id = new.kierowca;
  if new.zlecenie is not null and new.zlecenie ~ '^\d+$' then
    if new.typ = 'zaladowany'  then update zlecenia set status = 3 where id = new.zlecenie::bigint and kierowca = new.kierowca; end if;
    if new.typ = 'rozladowany' then update zlecenia set status = 4 where id = new.zlecenie::bigint and kierowca = new.kierowca; end if;
  end if;
  return new;
end $$;
drop trigger if exists sf_po_zgloszeniu on public.zgloszenia;
create trigger sf_po_zgloszeniu after insert on public.zgloszenia for each row execute function public.po_zgloszeniu();

-- ---------- ZABEZPIECZENIA (RLS) ----------
alter table public.profile    enable row level security;
alter table public.zgloszenia enable row level security;
alter table public.pozycje    enable row level security;
alter table public.wiadomosci enable row level security;
alter table public.zlecenia   enable row level security;

drop policy if exists profil_czytaj on public.profile;
create policy profil_czytaj on public.profile for select to authenticated using (id = auth.uid() or public.jest_spedytorem());
drop policy if exists profil_zmien on public.profile;
create policy profil_zmien on public.profile for update to authenticated using (id = auth.uid() or public.jest_spedytorem());
drop policy if exists profil_usun on public.profile;
create policy profil_usun on public.profile for delete to authenticated using (public.jest_spedytorem());

drop policy if exists zgl_czytaj on public.zgloszenia;
create policy zgl_czytaj on public.zgloszenia for select to authenticated using (kierowca = auth.uid() or public.jest_spedytorem());
drop policy if exists zgl_dodaj on public.zgloszenia;
create policy zgl_dodaj on public.zgloszenia for insert to authenticated with check (kierowca = auth.uid() and public.jest_aktywny());

drop policy if exists poz_czytaj on public.pozycje;
create policy poz_czytaj on public.pozycje for select to authenticated using (kierowca = auth.uid() or public.jest_spedytorem());
drop policy if exists poz_dodaj on public.pozycje;
create policy poz_dodaj on public.pozycje for insert to authenticated with check (kierowca = auth.uid() and public.jest_aktywny());

drop policy if exists wiad_czytaj on public.wiadomosci;
create policy wiad_czytaj on public.wiadomosci for select to authenticated using (kierowca = auth.uid() or public.jest_spedytorem());
drop policy if exists wiad_dodaj on public.wiadomosci;
create policy wiad_dodaj on public.wiadomosci for insert to authenticated
  with check (od = auth.uid() and ((kierowca = auth.uid() and public.jest_aktywny()) or public.jest_spedytorem()));
drop policy if exists wiad_zmien on public.wiadomosci;
create policy wiad_zmien on public.wiadomosci for update to authenticated using (kierowca = auth.uid() or public.jest_spedytorem());

drop policy if exists zl_czytaj on public.zlecenia;
create policy zl_czytaj on public.zlecenia for select to authenticated using (kierowca = auth.uid() or public.jest_spedytorem());
drop policy if exists zl_spedytor on public.zlecenia;
create policy zl_spedytor on public.zlecenia for all to authenticated using (public.jest_spedytorem()) with check (public.jest_spedytorem());

-- ---------- ZDJĘCIA (Storage) ----------
insert into storage.buckets (id, name, public) values ('zdjecia', 'zdjecia', false) on conflict (id) do nothing;

drop policy if exists sf_foto_dodaj on storage.objects;
create policy sf_foto_dodaj on storage.objects for insert to authenticated
  with check (bucket_id = 'zdjecia' and ((storage.foldername(name))[1] = auth.uid()::text or public.jest_spedytorem()));
drop policy if exists sf_foto_czytaj on storage.objects;
create policy sf_foto_czytaj on storage.objects for select to authenticated
  using (bucket_id = 'zdjecia' and ((storage.foldername(name))[1] = auth.uid()::text or public.jest_spedytorem()));
drop policy if exists sf_foto_usun on storage.objects;
create policy sf_foto_usun on storage.objects for delete to authenticated
  using (bucket_id = 'zdjecia' and public.jest_spedytorem());

-- ---------- funkcje nie są dostępne z zewnątrz ----------
revoke execute on function public.nowe_konto(), public.chron_profil(), public.po_pozycji(), public.po_zgloszeniu() from public, anon, authenticated;
revoke execute on function public.jest_spedytorem(), public.jest_aktywny() from public, anon;
grant execute on function public.jest_spedytorem(), public.jest_aktywny() to authenticated;

-- gotowe
select 'Baza Spedycja Flota gotowa ✔' as wynik;
