-- Beer house rule: strong beers get automatic bonus points
-- (>= 8% ABV -> +0.5, >= 10% -> +1). Enforced in the database so it applies
-- regardless of client version. Only fills extra_points when it is NULL, so
-- manually entered points (incl. the historical ones) are never overwritten;
-- enter 0 to explicitly opt out.
create or replace function public.apply_beer_abv_bonus()
returns trigger language plpgsql set search_path = public as $$
declare
  v_cat text;
  v_abv numeric;
begin
  if new.extra_points is null then
    select category_id, abv into v_cat, v_abv from products where id = new.product_id;
    if v_cat = 'beer' and v_abv is not null then
      if v_abv >= 10 then new.extra_points := 1;
      elsif v_abv >= 8 then new.extra_points := 0.5;
      end if;
    end if;
  end if;
  return new;
end $$;

drop trigger if exists ratings_beer_abv_bonus on ratings;
create trigger ratings_beer_abv_bonus
  before insert or update on ratings
  for each row execute function public.apply_beer_abv_bonus();

-- Backfill strong-beer ratings that are missing the bonus.
update ratings r set extra_points = case when p.abv >= 10 then 1 else 0.5 end
from products p
where p.id = r.product_id and p.category_id = 'beer' and p.abv >= 8 and r.extra_points is null;
