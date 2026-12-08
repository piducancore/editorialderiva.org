begin;

-- Let book edits set the sellable quantity without overwriting pending
-- reservations. Keep the stock update and catalog edit in one transaction,
-- serialized against checkout reservations, and record real adjustments.
drop function if exists public.admin_update_book(
  uuid,text,text,text,text[],integer,date,boolean,text[],text[],text,integer,numeric,numeric,text
);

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
  p_expected_available_quantity integer,
  p_available_quantity integer,
  p_cover_url text default null
)
returns void
language plpgsql
security definer
set search_path = public, catalog, inventory
as $$
declare
  v_stock_on_hand integer;
  v_stock_reserved integer;
  v_on_hand_delta integer;
begin
  if p_available_quantity is null or p_available_quantity < 0 or p_available_quantity > 100000 then
    raise exception 'Available quantity must be between 0 and 100000';
  end if;

  select stock_on_hand, stock_reserved
    into v_stock_on_hand, v_stock_reserved
    from inventory.books
    where id = p_id
    for update;
  if not found then raise exception 'Unknown book'; end if;

  if p_expected_available_quantity is null
     or p_expected_available_quantity <> v_stock_on_hand - v_stock_reserved then
    raise exception 'Stock changed while this book was being edited. Reload the book and try again.';
  end if;

  v_on_hand_delta := p_available_quantity - (v_stock_on_hand - v_stock_reserved);
  update inventory.books
    set title = p_title,
        stock_on_hand = p_available_quantity + v_stock_reserved
    where id = p_id;

  if v_on_hand_delta <> 0 then
    insert into inventory.movements(book_id,on_hand_delta,reserved_delta,reason)
      values(p_id,v_on_hand_delta,0,'admin available stock adjustment');
  end if;

  update catalog.books
  set title=p_title,
      slug=p_slug,
      description=p_description,
      authors=coalesce(p_authors,'{}'),
      collections=coalesce(p_collections,'{}'),
      categories=coalesce(p_categories,'{}'),
      price_clp=p_price,
      isbn=p_isbn,
      pages=p_pages,
      height_cm=p_height_cm,
      width_cm=p_width_cm,
      published_at=p_published_at,
      published=coalesce(p_published,false),
      source_fields=case when p_cover_url is null then source_fields
        else source_fields || jsonb_build_object('cover_url',p_cover_url) end
  where id=p_id;
  if not found then raise exception 'Unknown book'; end if;
end;
$$;

revoke all on function public.admin_update_book(uuid,text,text,text,text[],integer,date,boolean,text[],text[],text,integer,numeric,numeric,integer,integer,text) from public, anon, authenticated;
grant execute on function public.admin_update_book(uuid,text,text,text,text[],integer,date,boolean,text[],text[],text,integer,numeric,numeric,integer,integer,text) to service_role;

commit;
