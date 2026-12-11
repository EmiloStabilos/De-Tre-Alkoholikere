-- A drink belongs to the evening it was added in, independent of ratings.
-- Before this, evening membership was derived from ratings only, so a drink
-- added to an evening stayed invisible to everyone until someone rated it.
alter table products
  add column if not exists session_id uuid references sessions(id) on delete set null;

create index if not exists products_session_idx on products(session_id);

-- Backfill from existing ratings (each drink's ratings point to one evening).
update products p
set session_id = r.session_id
from (
  select product_id, min(session_id::text)::uuid as session_id
  from ratings
  where session_id is not null
  group by product_id
  having count(distinct session_id) = 1
) r
where r.product_id = p.id and p.session_id is null;
