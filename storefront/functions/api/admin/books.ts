interface Env { SUPABASE_URL:string; SUPABASE_SECRET_KEY:string }
const json=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{'content-type':'application/json','cache-control':'no-store'}});
const h=(e:Env)=>({apikey:e.SUPABASE_SECRET_KEY,Authorization:`Bearer ${e.SUPABASE_SECRET_KEY}`,'content-type':'application/json'});
const isValidBookDate=(value:unknown):value is string=>typeof value==='string'&&/^\d{4}-\d{2}-\d{2}$/.test(value)&&Number(value.slice(0,4))>=1400&&Number(value.slice(0,4))<=2100&&!Number.isNaN(Date.parse(`${value}T00:00:00Z`))&&new Date(`${value}T00:00:00Z`).toISOString().slice(0,10)===value;
export const onRequestGet=async({env}:{env:Env})=>{const r=await fetch(`${env.SUPABASE_URL}/rest/v1/rpc/admin_list_books`,{method:'POST',headers:h(env),body:'{}'});return r.ok?json(await r.json()):json({error:'Books unavailable'},503)};
const isOptionalPositiveInteger=(value:unknown)=>value===null||value===undefined||value===''||(Number.isInteger(value)&&Number(value)>0);
const isOptionalPositiveNumber=(value:unknown)=>value===null||value===undefined||value===''||(typeof value==='number'&&Number.isFinite(value)&&value>0);
const isStringArray=(value:unknown)=>Array.isArray(value)&&value.every(item=>typeof item==='string');
const validDetails=(b:any)=>isStringArray(b.authors)&&isStringArray(b.categories)&&isStringArray(b.collections)
 &&(b.isbn===null||b.isbn===undefined||typeof b.isbn==='string')
 &&isOptionalPositiveInteger(b.pages)&&isOptionalPositiveNumber(b.height_cm)&&isOptionalPositiveNumber(b.width_cm);
const bookDetails=(b:any)=>({p_collections:b.collections||[],p_categories:b.categories||[],p_isbn:b.isbn||null,p_pages:b.pages||null,p_height_cm:b.height_cm||null,p_width_cm:b.width_cm||null});
export const onRequestPost=async({request,env}:{request:Request;env:Env})=>{
 const b=await request.json().catch(()=>null) as any;
 if(!b?.title||!b?.slug||!b?.description||!Number.isInteger(b.price_clp)||b.price_clp<0||!isValidBookDate(b.published_at)||!Number.isInteger(b.available_quantity)||b.available_quantity<0||b.available_quantity>100000||!validDetails(b))return json({error:'Revisa los datos del libro.'},400);
 const r=await fetch(`${env.SUPABASE_URL}/rest/v1/rpc/admin_create_book`,{method:'POST',headers:h(env),body:JSON.stringify({p_id:crypto.randomUUID(),p_title:b.title,p_slug:b.slug,p_description:b.description,p_authors:b.authors,p_price:b.price_clp,p_published_at:b.published_at,p_published:!!b.published,p_stock:b.available_quantity,...bookDetails(b),p_cover_url:b.cover_url||null})});
 if(!r.ok)return json({error:'No se pudo crear el libro'},400);
 return json({ok:true},201);
};
export const onRequestPatch=async({request,env}:{request:Request;env:Env})=>{
 const b=await request.json().catch(()=>null) as any;
 if(!b?.id||!b?.title||!b?.slug||!b?.description||!Number.isInteger(b.price_clp)||b.price_clp<0||!isValidBookDate(b.published_at)||!Number.isInteger(b.available_quantity)||b.available_quantity<0||b.available_quantity>100000||!Number.isInteger(b.expected_available_quantity)||b.expected_available_quantity<0||!validDetails(b))return json({error:'Revisa los datos del libro.'},400);
 const r=await fetch(`${env.SUPABASE_URL}/rest/v1/rpc/admin_update_book`,{method:'POST',headers:h(env),body:JSON.stringify({p_id:b.id,p_title:b.title,p_slug:b.slug,p_description:b.description,p_authors:b.authors,p_price:b.price_clp,p_published_at:b.published_at,p_published:!!b.published,p_expected_available_quantity:b.expected_available_quantity,p_available_quantity:b.available_quantity,...bookDetails(b),p_cover_url:b.cover_url||null})});
 if(!r.ok){const error=await r.json().catch(()=>null) as {message?:string}|null;const changed=error?.message?.includes('Stock changed while this book was being edited');return json({error:changed?'El stock cambió mientras editabas. Vuelve a cargar el libro antes de guardar.':'No se pudo actualizar el libro'},changed?409:400)}
 return json({ok:true});
};
