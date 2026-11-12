alter table public.fraternities
  add column if not exists is_active boolean not null default true;

alter table public.trackers
  add column if not exists full_name text,
  add column if not exists phone text;

alter table public.services
  add column if not exists is_active boolean not null default true;

alter type public.service_type add value if not exists 'police';
alter type public.service_type add value if not exists 'restroom';
alter type public.service_type add value if not exists 'medical';
alter type public.service_type add value if not exists 'food';
alter type public.service_type add value if not exists 'pharmacy';
alter type public.service_type add value if not exists 'transport';

update public.trackers
set is_active = true
where is_active is null;

alter table public.trackers
  alter column is_active set default true,
  alter column is_active set not null;

do $$
begin
  if exists (
    select 1
    from public.trackers
    where user_id is not null
    group by user_id
    having count(*) > 1
  ) then
    raise exception 'Hay usuarios repetidos en trackers; resuélvelos antes de aplicar esta migración.';
  end if;

  if exists (
    select 1
    from public.trackers
    where fraternity_id is not null
      and is_active
    group by fraternity_id
    having count(*) > 1
  ) then
    raise exception 'Hay fraternidades con más de un rastreador activo; resuélvelas antes de aplicar esta migración.';
  end if;

  if exists (
    select 1
    from public.events
    where is_active
    group by is_active
    having count(*) > 1
  ) then
    raise exception 'Hay más de un evento activo; deja solo uno antes de aplicar esta migración.';
  end if;

  if exists (
    select 1
    from public.locations
    where tracker_id is not null
    group by tracker_id
    having count(*) > 1
  ) then
    raise exception 'Hay rastreadores con varias ubicaciones; conserva solo la más reciente antes de aplicar esta migración.';
  end if;
end
$$;

create unique index if not exists trackers_unique_user
  on public.trackers (user_id)
  where user_id is not null;

create unique index if not exists trackers_one_active_per_fraternity
  on public.trackers (fraternity_id)
  where fraternity_id is not null and is_active;

create unique index if not exists events_one_active
  on public.events (is_active)
  where is_active;

create unique index if not exists locations_one_row_per_tracker
  on public.locations (tracker_id);

create table if not exists public.route_versions (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete restrict,
  route_geojson jsonb not null,
  published_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.app_notifications (
  id uuid primary key default gen_random_uuid(),
  event_id uuid references public.events(id) on delete set null,
  fraternity_id uuid references public.fraternities(id) on delete set null,
  title text not null,
  body text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.app_update_notice (
  singleton boolean primary key default true check (singleton),
  message text not null default '',
  is_active boolean not null default false,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);

create or replace function public.is_app_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.app_admins
    where user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_app_admin() from public;
grant execute on function public.is_app_admin() to authenticated;

alter table public.route_versions enable row level security;
alter table public.app_notifications enable row level security;
alter table public.app_update_notice enable row level security;

grant select, insert, update on public.events to authenticated;
grant select, insert, update on public.fraternities to authenticated;
grant select, insert, update on public.trackers to authenticated;
grant select, insert, update on public.services to authenticated;
grant select on public.locations to authenticated;
grant select, insert on public.route_versions to authenticated;
grant select, insert on public.app_notifications to authenticated;
grant select, insert, update on public.app_update_notice to authenticated;
grant select on public.route_versions, public.app_notifications,
  public.app_update_notice to anon, authenticated;

revoke delete, truncate, references, trigger
on public.events, public.fraternities, public.trackers, public.services,
   public.locations, public.route_versions, public.app_notifications,
   public.app_update_notice
from anon, authenticated;

drop policy if exists "Administradores gestionan eventos"
  on public.events;
drop policy if exists "Administradores gestionan fraternidades"
  on public.fraternities;
drop policy if exists "Administradores gestionan rastreadores"
  on public.trackers;
drop policy if exists "Administradores gestionan servicios"
  on public.services;
drop policy if exists "Administradores leen ubicaciones"
  on public.locations;
drop policy if exists "Público lee versiones de rutas"
  on public.route_versions;
drop policy if exists "Administradores publican versiones de rutas"
  on public.route_versions;
drop policy if exists "Público lee notificaciones"
  on public.app_notifications;
drop policy if exists "Administradores crean notificaciones"
  on public.app_notifications;
drop policy if exists "Público lee aviso de actualización"
  on public.app_update_notice;
drop policy if exists "Administradores gestionan aviso de actualización"
  on public.app_update_notice;

create policy "Administradores gestionan eventos"
on public.events
for all
to authenticated
using ((select public.is_app_admin()))
with check ((select public.is_app_admin()));

create policy "Administradores gestionan fraternidades"
on public.fraternities
for all
to authenticated
using ((select public.is_app_admin()))
with check ((select public.is_app_admin()));

create policy "Administradores gestionan rastreadores"
on public.trackers
for all
to authenticated
using ((select public.is_app_admin()))
with check ((select public.is_app_admin()));

create policy "Administradores gestionan servicios"
on public.services
for all
to authenticated
using ((select public.is_app_admin()))
with check ((select public.is_app_admin()));

create policy "Administradores leen ubicaciones"
on public.locations
for select
to authenticated
using ((select public.is_app_admin()));

create policy "Público lee versiones de rutas"
on public.route_versions
for select
to anon, authenticated
using (true);

create policy "Administradores publican versiones de rutas"
on public.route_versions
for insert
to authenticated
with check ((select public.is_app_admin()));

create policy "Público lee notificaciones"
on public.app_notifications
for select
to anon, authenticated
using (true);

create policy "Administradores crean notificaciones"
on public.app_notifications
for insert
to authenticated
with check ((select public.is_app_admin()));

create policy "Público lee aviso de actualización"
on public.app_update_notice
for select
to anon, authenticated
using (true);

create policy "Administradores gestionan aviso de actualización"
on public.app_update_notice
for all
to authenticated
using ((select public.is_app_admin()))
with check ((select public.is_app_admin()));

create or replace function public.admin_publish_route(
  target_event_id uuid,
  new_route jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  old_route jsonb;
begin
  if not (select public.is_app_admin()) then
    raise exception 'Solo un administrador puede publicar rutas.';
  end if;

  if jsonb_typeof(new_route) <> 'object'
     or new_route->>'type' <> 'FeatureCollection' then
    raise exception 'El GeoJSON debe ser un FeatureCollection.';
  end if;

  if jsonb_typeof(new_route->'features') <> 'array' then
    raise exception 'El GeoJSON debe contener una lista de features.';
  end if;

  if not exists (
    select 1
    from jsonb_array_elements(new_route->'features') as features(feature)
    where feature->'geometry'->>'type' = 'LineString'
      and case
        when jsonb_typeof(feature->'geometry'->'coordinates') = 'array'
          then jsonb_array_length(feature->'geometry'->'coordinates') >= 2
        else false
      end
  ) then
    raise exception 'El GeoJSON debe ser FeatureCollection y contener una ruta LineString válida.';
  end if;

  select route_geojson
  into old_route
  from public.events
  where id = target_event_id
  for update;

  if not found then
    raise exception 'No se encontró el evento.';
  end if;

  if old_route is not null then
    insert into public.route_versions (event_id, route_geojson, published_by)
    values (target_event_id, old_route, (select auth.uid()));
  end if;

  update public.events
  set route_geojson = new_route
  where id = target_event_id;

  insert into public.route_versions (event_id, route_geojson, published_by)
  values (target_event_id, new_route, (select auth.uid()));
end;
$$;

revoke all on function public.admin_publish_route(uuid, jsonb) from public;
grant execute on function public.admin_publish_route(uuid, jsonb) to authenticated;

create or replace function public.admin_delete_unused_record(
  target_table text,
  target_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  deleted_count integer;
begin
  if not (select public.is_app_admin()) then
    raise exception 'Solo un administrador puede eliminar registros.';
  end if;

  case target_table
    when 'trackers' then
      if exists (
        select 1 from public.locations where tracker_id = target_id
      ) then
        raise exception 'El rastreador tiene ubicaciones; desactívalo en lugar de eliminarlo.';
      end if;
      delete from public.trackers where id = target_id;
      get diagnostics deleted_count = row_count;
    when 'fraternities' then
      if exists (
        select 1 from public.trackers where fraternity_id = target_id
      ) or exists (
        select 1 from public.locations where fraternity_id = target_id
      ) or exists (
        select 1 from public.app_notifications where fraternity_id = target_id
      ) or exists (
        select 1 from public.fraternities
        where id = target_id and status <> 'pending'
      ) then
        raise exception 'La fraternidad tiene asignaciones o ubicaciones; desactívala en lugar de eliminarla.';
      end if;
      delete from public.fraternities where id = target_id;
      get diagnostics deleted_count = row_count;
    when 'services' then
      delete from public.services where id = target_id;
      get diagnostics deleted_count = row_count;
    when 'events' then
      if exists (
        select 1 from public.fraternities where event_id = target_id
      ) or exists (
        select 1 from public.services where event_id = target_id
      ) or exists (
        select 1 from public.route_versions where event_id = target_id
      ) or exists (
        select 1 from public.app_notifications where event_id = target_id
      ) then
        raise exception 'El evento contiene datos relacionados; desactívalo en lugar de eliminarlo.';
      end if;
      delete from public.events where id = target_id;
      get diagnostics deleted_count = row_count;
    else
      raise exception 'Tipo de registro no permitido para eliminación.';
  end case;

  if deleted_count = 0 then
    raise exception 'No se encontró el registro indicado.';
  end if;
end;
$$;

revoke all on function public.admin_delete_unused_record(text, uuid)
from public;
grant execute on function public.admin_delete_unused_record(text, uuid)
to authenticated;

create or replace function public.tracker_update_fraternity_status(
  target_status text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  assigned_fraternity uuid;
  current_status public.fraternity_status;
begin
  if target_status not in ('pending', 'started', 'halfway', 'finished') then
    raise exception 'Estado de recorrido no válido.';
  end if;

  select t.fraternity_id, f.status
  into assigned_fraternity, current_status
  from public.trackers t
  join public.fraternities f on f.id = t.fraternity_id
  where t.user_id = (select auth.uid())
    and t.is_active
    and f.is_active
  limit 1;

  if assigned_fraternity is null then
    raise exception 'No tienes una asignación activa de rastreador.';
  end if;

  if not (
    (current_status = 'pending' and target_status = 'started')
    or (current_status = 'started' and target_status = 'halfway')
    or (current_status = 'halfway' and target_status = 'finished')
  ) then
    raise exception 'No se permite esa transición de estado.';
  end if;

  update public.fraternities
  set status = target_status::public.fraternity_status
  where id = assigned_fraternity;
end;
$$;

revoke all on function public.tracker_update_fraternity_status(text) from public;
grant execute on function public.tracker_update_fraternity_status(text) to authenticated;

create or replace function public.notify_fraternity_status_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  notification_title text;
  notification_body text;
begin
  if new.status is not distinct from old.status then
    return new;
  end if;

  notification_title := case new.status::text
    when 'started' then 'Fraternidad en recorrido'
    when 'halfway' then 'Fraternidad por llegar al palco'
    when 'finished' then 'Recorrido terminado'
    else 'Estado del recorrido actualizado'
  end;

  notification_body := new.name || ' actualizó su estado.';

  insert into public.app_notifications (
    event_id,
    fraternity_id,
    title,
    body
  )
  values (
    new.event_id,
    new.id,
    notification_title,
    notification_body
  );

  return new;
end;
$$;

drop trigger if exists fraternity_status_notification
  on public.fraternities;

create trigger fraternity_status_notification
after update of status on public.fraternities
for each row
execute function public.notify_fraternity_status_change();

do $$
declare
  table_name text;
begin
  if exists (
    select 1 from pg_publication where pubname = 'supabase_realtime'
  ) then
    foreach table_name in array array[
      'events',
      'fraternities',
      'locations',
      'services',
      'app_notifications',
      'app_update_notice'
    ] loop
      if not exists (
        select 1
        from pg_publication_tables p
        where p.pubname = 'supabase_realtime'
          and p.schemaname = 'public'
          and p.tablename = table_name
      ) then
        execute format(
          'alter publication supabase_realtime add table public.%I',
          table_name
        );
      end if;
    end loop;
  else
    raise notice 'La publicación supabase_realtime no existe; habilítala para recibir actualizaciones en vivo.';
  end if;
end
$$;
