# Supabase notes for the existing Queen Store project

This project is adapted to the existing database inspected during this conversation. Do not run `schema.sql`: it is an older starter schema and its columns/types do not match the existing project.

## Existing RLS assumptions
- Public visitors can read published products and active brands/categories.
- Admin operations depend on `is_admin()` and the signed-in profile having `role = 'admin'`.
- Customers can read only their own orders/order items and manage their own wishlist rows.
- Customer order insertion is intentionally not enabled by the current policies.

## Before production
1. Confirm Supabase Auth email/password settings and redirect URLs.
2. Keep RLS enabled on all tables.
3. Deploy an Edge Function for order creation. It must authenticate the request, load product prices and stock from the database, validate quantities, calculate totals server-side, and create the order and order_items atomically. Do not accept client-supplied prices or totals.
4. Configure a Storage bucket and an authenticated admin upload flow for product images.
5. Never expose a service-role key in browser JavaScript.


## Checkout setup
The checkout page calls `public.create_public_order(p_customer jsonb, p_items jsonb)`. Review `create-public-order.sql` against the live schema, then run it in Supabase SQL Editor. It derives prices from `products`, checks stock, creates `orders` and `order_items`, and decrements stock in one database transaction. Delivery fee is currently 8 DT to match the checkout design. Do not run the older `schema.sql`. Test with a low-value test product before accepting real orders.
