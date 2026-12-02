-- Pays de destination du véhicule et contrôle de l'âge piloté par le pays (R8).
-- Les limites d'âge à l'importation (import.max_age_years_* : 10 ou 15 ans selon la catégorie) ne visent que
-- les véhicules destinés au Sénégal. Les véhicules destinés à un pays exempté (settings import.age_exempt_countries,
-- ex. la Gambie) ne sont soumis à aucune limite d'âge maximum. Migration additive : les dossiers existants
-- prennent la valeur par défaut « senegal » et conservent donc exactement leur comportement actuel.

-- ---------------------------------------------------------------------------
-- Pays de destination (par véhicule, décision du 02/12/2026)
-- ---------------------------------------------------------------------------
create type public.destination_country as enum ('senegal', 'gambia');

alter table public.dossiers
  add column destination_country public.destination_country not null default 'senegal';

comment on column public.dossiers.destination_country is
  'Pays de destination du véhicule. Pilote le contrôle de l’âge à l’importation (R8) : limites 10/15 ans au Sénégal, aucune limite pour un pays listé dans settings import.age_exempt_countries (ex. la Gambie).';

-- ---------------------------------------------------------------------------
-- Contrôle de l'âge à l'importation, piloté par le pays de destination (R8, US-2.3)
--   - Pays exempté (import.age_exempt_countries en vigueur à l'ouverture, X7) : aucune limite → statut 'ok',
--     max_age null (l'affichage distingue « aucune limite »). Les gardes de workflow, qui exigent 'ok',
--     laissent donc passer ces véhicules quel que soit leur âge.
--   - Sinon (Sénégal) : logique inchangée, limite import.max_age_years_* selon la catégorie.
-- ---------------------------------------------------------------------------
create or replace function public.vehicle_age_check(p_dossier_id uuid)
returns table (status text, age int, max_age int)
language plpgsql stable security definer set search_path = '' as $$
declare
  v_dossier public.dossiers%rowtype;
  v_key text;
  v_exempt jsonb;
begin
  if not public.is_internal() then
    return;
  end if;
  select * into v_dossier from public.dossiers d where d.id = p_dossier_id;
  if not found then
    return;
  end if;
  age := extract(year from (now() at time zone 'Africa/Dakar'))::int - v_dossier.model_year;
  -- Pays exempté de toute limite d'âge (ex. la Gambie) : accepté quel que soit le millésime.
  v_exempt := public.setting_as_of('import.age_exempt_countries', v_dossier.params_as_of);
  if v_exempt is not null and v_exempt ? v_dossier.destination_country::text then
    max_age := null;
    status := 'ok';
    return next;
    return;
  end if;
  -- Sénégal : limite selon la catégorie de véhicule.
  v_key := case v_dossier.vehicle_category
    when 'passenger' then 'import.max_age_years_passenger'
    when 'light_utility' then 'import.max_age_years_light_utility'
    when 'truck_or_bus' then 'import.max_age_years_trucks_passenger_transport'
  end;
  max_age := (public.setting_as_of(v_key, v_dossier.params_as_of) #>> '{}')::int;
  status := case
    when v_key is null or v_dossier.model_year is null or max_age is null then 'unknown'
    when age > max_age then 'too_old'
    else 'ok'
  end;
  return next;
end;
$$;
