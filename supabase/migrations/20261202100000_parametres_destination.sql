-- Pays de destination — pays exemptés du contrôle de l’âge à l’importation (R8).
-- Les limites 10/15 ans par catégorie (import.max_age_years_*) ne s’appliquent qu’au Sénégal ;
-- tout pays listé ici (ex. la Gambie) n’est soumis à aucune limite d’âge maximum.
-- GÉNÉRÉ par `pnpm settings:generate` depuis specs/parametres_contractuels.json (lot « destination ») :
-- ne pas modifier à la main. Valeurs modifiables ensuite dans l’écran Paramètres.

insert into public.settings (key, value, value_type, status, source, effective_from) values
  ('import.age_exempt_countries', '["gambia"]'::jsonb, 'string[]', 'confirme', 'R8 — pays exemptés du contrôle de l’âge : les limites 10/15 ans ne visent que le Sénégal ; la Gambie n’a aucune limite d’âge maximum', '2026-12-02T00:00:00Z'::timestamptz)
on conflict (key, effective_from) do nothing;
