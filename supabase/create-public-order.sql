-- Queen Store: secure guest checkout RPC for the existing schema.
-- Review the table/column names against the live project before running.
create or replace function public.create_public_order(p_customer jsonb, p_items jsonb)
returns table(order_id uuid, order_number bigint, total numeric)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_order_id uuid;
  v_order_number bigint;
  v_subtotal numeric(12,3) := 0;
  v_delivery numeric(12,3) := 8;
  v_total numeric(12,3);
  v_item record;
  v_product public.products%rowtype;
  v_name text;
  v_phone text;
begin
  if jsonb_typeof(p_customer) <> 'object' or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'Invalid order data';
  end if;
  v_name := coalesce(nullif(trim(p_customer->>'name'), ''), 'Client');
  v_phone := trim(coalesce(p_customer->>'phone', ''));
  if length(v_phone) < 8 or length(v_phone) > 16 then raise exception 'Numéro de téléphone invalide'; end if;
  if nullif(trim(p_customer->>'city'), '') is null then
    raise exception 'Veuillez saisir votre ville';
  end if;

  -- Lock each product row and calculate prices/stock from the database only.
  for v_item in select (x->>'product_id')::uuid as product_id, sum((x->>'quantity')::integer)::integer as quantity from jsonb_array_elements(p_items) x group by (x->>'product_id')::uuid loop
    if v_item.quantity is null or v_item.quantity < 1 or v_item.quantity > 20 then raise exception 'Quantité invalide'; end if;
    select * into v_product from public.products where id = v_item.product_id and is_published = true for update;
    if not found then raise exception 'Produit indisponible'; end if;
    if v_product.stock_quantity < v_item.quantity then raise exception 'Stock insuffisant pour %', v_product.name; end if;
    v_subtotal := v_subtotal + (v_product.price * v_item.quantity);
  end loop;
  v_total := v_subtotal + v_delivery;

  insert into public.orders(customer_id, customer_name, customer_phone, customer_email, governorate, city, address, notes, subtotal, delivery_fee, total, payment_method)
  values (auth.uid(), v_name, v_phone, null, coalesce(nullif(trim(p_customer->>'governorate'), ''), 'Non spécifié'), trim(p_customer->>'city'), coalesce(nullif(trim(p_customer->>'address'), ''), trim(p_customer->>'city')), null, v_subtotal, v_delivery, v_total, 'cash_on_delivery')
  returning id, orders.order_number into v_order_id, v_order_number;

  for v_item in select (x->>'product_id')::uuid as product_id, sum((x->>'quantity')::integer)::integer as quantity from jsonb_array_elements(p_items) x group by (x->>'product_id')::uuid loop
    select * into v_product from public.products where id = v_item.product_id and is_published = true for update;
    insert into public.order_items(order_id, product_id, product_name, unit_price, quantity, line_total)
    values (v_order_id, v_product.id, v_product.name, v_product.price, v_item.quantity, v_product.price * v_item.quantity);
    update public.products set stock_quantity = stock_quantity - v_item.quantity where id = v_product.id;
  end loop;
  return query select v_order_id, v_order_number, v_total;
end;
$$;

revoke all on function public.create_public_order(jsonb, jsonb) from public;
grant execute on function public.create_public_order(jsonb, jsonb) to anon, authenticated;
