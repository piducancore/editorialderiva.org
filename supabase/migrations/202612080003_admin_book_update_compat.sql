begin;

-- Keep the currently deployed admin API working until its Pages build picks up
-- the available-stock argument. This overload preserves current inventory.
create function public.admin_update_book(
  p_id uuid,
  p_title text,
  p_slug text,
  p_description text,
  p_authors text[],
  p_price integer,
  p_published_at date,
  p_published boolean,
  p_collections text[],
  p_categories text[],
  p_isbn text,
  p_pages integer,
  p_height_cm numeric,
  p_width_cm numeric,
  p_cover_url text default null
)
returns void
language plpgsql
security definer
set search_path = public, catalog, inventory
as $$
declare
  v_available_quantity integer;
begin
  select available_quantity
    into v_available_quantity
    from inventory.books
    where id = p_id
    for update;
  if not found then raise exception 'Unknown book'; end if;

  perform public.admin_update_book(
    p_id,p_title,p_slug,p_description,p_authors,p_price,p_published_at,p_published,
    p_collections,p_categories,p_isbn,p_pages,p_height_cm,p_width_cm,
    v_available_quantity,v_available_quantity,p_cover_url
  );
end;
$$;

revoke all on function public.admin_update_book(uuid,text,text,text,text[],integer,date,boolean,text[],text[],text,integer,numeric,numeric,text) from public, anon, authenticated;
grant execute on function public.admin_update_book(uuid,text,text,text,text[],integer,date,boolean,text[],text[],text,integer,numeric,numeric,text) to service_role;

commit;
