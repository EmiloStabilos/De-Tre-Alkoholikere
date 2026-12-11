-- Extend the beer ABV rule with penalties for weak beers:
-- >= 10% -> +1, >= 8% -> +0.5, < 3.5% -> -0.5, < 2% -> -1.
-- Still only fills extra_points when it is NULL (manual points win; 0 opts out).
-- Mirrored client-side by abvBonus() in lib/format.ts.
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
      elsif v_abv < 2 then new.extra_points := -1;
      elsif v_abv < 3.5 then new.extra_points := -0.5;
      end if;
    end if;
  end if;
  return new;
end $$;

-- Applied to tonight's ratings only (Nisseøl); historical weak-beer ratings
-- (Jule-hvidtøl) were deliberately left without a penalty.
