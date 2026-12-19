-- SABLE DORÉ — correctif 5 : accepter le paiement en espèces
-- À coller dans Supabase : SQL Editor → + → Create a new snippet → Run. Ne supprime rien.
create or replace function public.validate_payment(p_order uuid, p_ref text, p_path text, p_method text default 'Juice') returns jsonb
language plpgsql security definer set search_path = public as $$
declare o orders; y int; n int; h int; r jsonb;
begin
  if not is_admin() then raise exception 'Réservé à l''administratrice'; end if;
  select * into o from orders where id = p_order for update;
  if not found then raise exception 'Commande introuvable'; end if;
  if o.invoice_number is not null then return to_jsonb(o); end if;
  if o.status = 'annulee' then raise exception 'Commande annulée'; end if;
  y := extract(year from (now() at time zone 'Indian/Mauritius'))::int;
  insert into invoice_counters (year, last) values (y, 1)
    on conflict (year) do update set last = invoice_counters.last + 1 returning last into n;
  select coalesce((data -> 'delivery' ->> 'hours')::int, 36) into h from settings where id = 1;
  update orders set
    invoice_number = 'FAC-' || y || '-' || lpad(n::text, 4, '0'),
    paid_at = now(), payment_ref = nullif(p_ref, ''), payment_method = case when p_method in ('Virement bancaire', 'Espèces') then p_method else 'Juice' end, status = 'payee',
    proof_path = coalesce(p_path, proof_path),
    proof_at = case when p_path is not null then now() else proof_at end,
    proof_by_admin = proof_by_admin or p_path is not null,
    eta = coalesce(eta, now() + make_interval(hours => coalesce(h, 36)))
  where id = p_order returning to_jsonb(orders.*) into r;
  return r;
end $$;

update public.settings set data = data || '{"cash": true}'::jsonb where id = 1;
