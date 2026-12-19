-- SABLE DORÉ — correctif 6 : suivi du stock par couleur
-- À coller dans Supabase : SQL Editor → + → Create a new snippet → Run. Ne supprime rien.
alter table public.colors add column if not exists stock_g numeric;
alter table public.colors add column if not exists stock_at timestamptz;
