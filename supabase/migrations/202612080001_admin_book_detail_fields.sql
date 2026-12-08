begin;

-- Carry the book detail fields used on public product pages through admin writes.
drop function if exists public.admin_create_book(uuid,text,text,text,text[],integer,date,boolean,integer,text);
drop function if exists public.admin_update_book(uuid,text,text,text,text[],integer,date,boolean,text);

create function public.admin_create_book(
  p_id uuid,
  p_title text,
  p_slug text,
  p_description text,
  p_authors text[],
  p_price integer,
  p_published_at date,
  p_published boolean,
  p_stock integer,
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
begin
  insert into inventory.books(id,title,stock_on_hand)
  values(p_id,p_title,greatest(coalesce(p_stock,0),0));

  insert into catalog.books(
    id,contentful_id,slug,title,description,authors,collections,categories,
    price_clp,isbn,pages,height_cm,width_cm,published_at,published,source_fields
  ) values (
    p_id,'admin-'||p_id,p_slug,p_title,p_description,coalesce(p_authors,'{}'),
    coalesce(p_collections,'{}'),coalesce(p_categories,'{}'),p_price,p_isbn,
    p_pages,p_height_cm,p_width_cm,p_published_at,coalesce(p_published,false),
    jsonb_build_object('cover_url',coalesce(p_cover_url,''))
  );
end;
$$;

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
language sql
security definer
set search_path = public, catalog
as $$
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
$$;

revoke all on function public.admin_create_book(uuid,text,text,text,text[],integer,date,boolean,integer,text[],text[],text,integer,numeric,numeric,text) from public, anon, authenticated;
revoke all on function public.admin_update_book(uuid,text,text,text,text[],integer,date,boolean,text[],text[],text,integer,numeric,numeric,text) from public, anon, authenticated;
grant execute on function public.admin_create_book(uuid,text,text,text,text[],integer,date,boolean,integer,text[],text[],text,integer,numeric,numeric,text) to service_role;
grant execute on function public.admin_update_book(uuid,text,text,text,text[],integer,date,boolean,text[],text[],text,integer,numeric,numeric,text) to service_role;

commit;
