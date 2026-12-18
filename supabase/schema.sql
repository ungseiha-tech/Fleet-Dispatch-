-- =====================================================================
-- HPM CleanOps — database schema for Supabase (PostgreSQL)
-- Run this once in Supabase: Dashboard → SQL Editor → New query → paste → Run.
-- Then run seed.sql for sites, zones, job types and the daily routine.
--
-- Security model
--   * Cleaners never log in with email. Their phone is "activated" once by
--     scanning a code from a supervisor. The phone gets a secret device token.
--     Cleaners can ONLY use the cleaner_* functions below, which check that
--     token. They cannot read or change the tables directly.
--   * Supervisors / team leaders / managers log in with email + password
--     (Supabase Auth). Their staff row has auth_user = their login id.
--     Row-level security lets them read and change everything.
-- =====================================================================

create extension if not exists pgcrypto;

-- Time zone used for "today" and for the daily job schedule.
create or replace function app_tz() returns text language sql immutable as $$ select 'Asia/Phnom_Penh' $$;
create or replace function app_today() returns date language sql stable as $$ select (now() at time zone app_tz())::date $$;

-- ---------------------------------------------------------------- tables
create table if not exists sites (
  id   text primary key,            -- short code, e.g. HQ
  name text not null,
  icon text default '🏢'
);

create table if not exists zones (
  id      text primary key,         -- this is what the QR sticker contains, e.g. HQ-01
  site_id text not null references sites(id),
  name    text not null,
  active  boolean not null default true
);

create table if not exists teams (
  id      text primary key,
  name    text not null,
  site_id text references sites(id)
);

create table if not exists staff (
  id         text primary key,      -- staff number, e.g. HPM023
  name       text not null,
  role       text not null default 'Cleaner'
             check (role in ('Cleaner','Team Leader','Supervisor','Manager')),
  team_id    text references teams(id),
  site_id    text references sites(id),
  active     boolean not null default true,
  auth_user  uuid unique,           -- only for people who log in to the Control Room
  status     text not null default 'off' check (status in ('off','idle','working','break')),
  clock_in   timestamptz,
  last_seen  timestamptz
);

create table if not exists task_types (
  name    text primary key,
  items   text[] not null,          -- checklist
  dur_min int not null default 30
);

create table if not exists routines (   -- the repeating daily plan
  id       bigint generated always as identity primary key,
  zone_id  text not null references zones(id),
  type     text not null references task_types(name),
  at_time  time not null,                -- local time of day it is due
  assignee text references staff(id),    -- optional fixed person; otherwise auto
  pri      text not null default 'Normal',
  days     int[] not null default '{1,2,3,4,5,6,7}',  -- ISO weekday 1=Mon
  active   boolean not null default true
);

create sequence if not exists task_seq;
create table if not exists tasks (
  id         text primary key default 'J' || lpad(nextval('task_seq')::text, 6, '0'),
  work_date  date not null default app_today(),
  zone_id    text not null references zones(id),
  type       text not null references task_types(name),
  pri        text not null default 'Normal' check (pri in ('Urgent','High','Normal')),
  assignee   text references staff(id),
  due        timestamptz not null,
  dur_min    int not null default 30,
  status     text not null default 'pending'
             check (status in ('pending','progress','done','verified','rework')),
  checklist  jsonb not null default '[]',     -- [{"t":"Sweep & mop floor","ok":false}, …]
  started_at timestamptz,
  ended_at   timestamptz,
  start_method text,                          -- 'qr' or 'manual'
  rating     int check (rating between 1 and 5),
  note       text not null default '',
  routine_id bigint references routines(id),
  created_at timestamptz not null default now(),
  unique (routine_id, work_date)
);
create index if not exists tasks_day on tasks(work_date);
create index if not exists tasks_assignee on tasks(assignee, work_date);

create table if not exists task_photos (
  id       uuid primary key default gen_random_uuid(),
  task_id  text not null references tasks(id) on delete cascade,
  kind     text not null check (kind in ('before','after')),
  path     text not null,                     -- file in the "photos" storage bucket
  taken_at timestamptz not null default now()
);
create index if not exists task_photos_task on task_photos(task_id);

create table if not exists issues (
  id          bigint generated always as identity primary key,
  site_id     text references sites(id),
  zone_id     text references zones(id),
  kind        text not null,
  msg         text not null default '',
  by_staff    text references staff(id),
  photo_path  text,
  open        boolean not null default true,
  created_at  timestamptz not null default now(),
  resolved_at timestamptz,
  resolved_by text
);

create table if not exists devices (
  id         uuid primary key default gen_random_uuid(),
  staff_id   text not null references staff(id),
  token_hash text not null unique,
  label      text,
  created_at timestamptz not null default now(),
  last_seen  timestamptz,
  revoked    boolean not null default false
);

create table if not exists activation_codes (
  code       text primary key,
  staff_id   text not null references staff(id),
  created_by text,
  expires_at timestamptz not null,
  used_count int not null default 0
);

create table if not exists events (     -- everything that happens on a phone; also the audit trail
  id         uuid primary key,            -- made on the phone, so re-sending is harmless
  staff_id   text references staff(id),
  device_id  uuid references devices(id),
  kind       text not null,
  task_id    text references tasks(id),
  payload    jsonb not null default '{}',
  client_ts  timestamptz not null,
  received_at timestamptz not null default now()
);
create index if not exists events_time on events(client_ts desc);

-- ---------------------------------------------------------------- helpers
create or replace function is_supervisor() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from staff
                 where auth_user = auth.uid() and active
                   and role in ('Team Leader','Supervisor','Manager'));
$$;

-- Least-loaded cleaner at a site for a given day (prefers people clocked in).
create or replace function assign_best(p_site text, p_day date default app_today())
returns text language sql stable security definer set search_path = public as $$
  select s.id from staff s
  where s.site_id = p_site and s.role = 'Cleaner' and s.active and s.status <> 'break'
  order by (s.clock_in is not null) desc,
           (select count(*) from tasks t where t.assignee = s.id and t.work_date = p_day
              and t.status in ('pending','progress','rework')),
           random()
  limit 1;
$$;

-- Fill in assignee, checklist and duration automatically on new tasks.
create or replace function tasks_defaults() returns trigger
language plpgsql security definer set search_path = public as $$
declare tt task_types; site text;
begin
  select * into tt from task_types where name = new.type;
  if new.checklist is null or new.checklist = '[]'::jsonb then
    new.checklist := coalesce((select jsonb_agg(jsonb_build_object('t', x, 'ok', false)) from unnest(tt.items) x), '[]');
  end if;
  if new.dur_min is null or new.dur_min = 30 then new.dur_min := coalesce(tt.dur_min, 30); end if;
  if new.assignee is null then
    select site_id into site from zones where id = new.zone_id;
    new.assignee := assign_best(site, new.work_date);
  end if;
  return new;
end $$;
drop trigger if exists tasks_defaults on tasks;
create trigger tasks_defaults before insert on tasks for each row execute function tasks_defaults();

-- Create one day's jobs from the routine. Safe to run twice (it skips existing ones).
create or replace function generate_daily_tasks(p_day date default app_today())
returns int language plpgsql security definer set search_path = public as $$
declare n int;
begin
  insert into tasks (work_date, zone_id, type, pri, assignee, due, routine_id)
  select p_day, r.zone_id, r.type, r.pri, r.assignee,
         (p_day + r.at_time) at time zone app_tz(), r.id
  from routines r join zones z on z.id = r.zone_id
  where r.active and z.active and extract(isodow from p_day)::int = any(r.days)
  order by r.at_time
  on conflict (routine_id, work_date) do nothing;
  get diagnostics n = row_count;
  return n;
end $$;

-- ---------------------------------------------------------------- phone activation
create or replace function create_activation(p_staff text) returns text
language plpgsql security definer set search_path = public as $$
declare c text;
begin
  if not is_supervisor() then raise exception 'not allowed'; end if;
  -- 8 characters, no look-alike letters (0/O, 1/I)
  c := (select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', 1 + (get_byte(b, i) % 32), 1), '')
        from gen_random_bytes(8) b, generate_series(0, 7) i);
  insert into activation_codes(code, staff_id, created_by, expires_at)
  values (c, p_staff, (select id from staff where auth_user = auth.uid()), now() + interval '48 hours');
  return c;
end $$;

create or replace function activate_device(p_code text, p_label text default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare a activation_codes; tok text; dev uuid;
begin
  select * into a from activation_codes where code = upper(trim(p_code)) and expires_at > now();
  if not found then raise exception 'code not valid'; end if;
  if (select not active from staff where id = a.staff_id) then raise exception 'staff not active'; end if;
  tok := encode(gen_random_bytes(32), 'hex');
  insert into devices(staff_id, token_hash, label) values (a.staff_id, encode(digest(tok, 'sha256'), 'hex'), left(p_label, 120))
  returning id into dev;
  update activation_codes set used_count = used_count + 1 where code = a.code;
  return jsonb_build_object('token', tok, 'staff_id', a.staff_id, 'device_id', dev);
end $$;

create or replace function device_of(p_token text) returns devices
language plpgsql security definer set search_path = public as $$
declare d devices;
begin
  select * into d from devices where token_hash = encode(digest(p_token, 'sha256'), 'hex') and not revoked;
  if not found then raise exception 'device not active' using errcode = '28000'; end if;
  update devices set last_seen = now() where id = d.id;
  return d;
end $$;

-- ---------------------------------------------------------------- cleaner API
-- Everything one cleaner's phone needs for today.
create or replace function cleaner_pull(p_token text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare d devices; me staff;
begin
  d := device_of(p_token);
  select * into me from staff where id = d.staff_id;
  if not me.active then raise exception 'device not active' using errcode = '28000'; end if;
  update staff set last_seen = now() where id = me.id;
  return jsonb_build_object(
    'server_time', now(),
    'me', jsonb_build_object('id', me.id, 'name', me.name, 'role', me.role, 'team', me.team_id,
                             'site', me.site_id, 'status', me.status, 'clock_in', me.clock_in),
    'sites', (select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'name', s.name, 'icon', s.icon,
               'zones', (select coalesce(jsonb_agg(jsonb_build_object('id', z.id, 'name', z.name) order by z.id), '[]')
                         from zones z where z.site_id = s.id and z.active))), '[]')
              from sites s where s.id = me.site_id),
    'tasks', (select coalesce(jsonb_agg(jsonb_build_object(
                'id', t.id, 'zone_id', t.zone_id, 'zone', z.name, 'site', z.site_id, 'type', t.type, 'pri', t.pri,
                'due', t.due, 'dur_min', t.dur_min, 'status', t.status, 'checklist', t.checklist,
                'started_at', t.started_at, 'ended_at', t.ended_at, 'rating', t.rating, 'note', t.note,
                'photos', (select count(*) from task_photos p where p.task_id = t.id)) order by t.due), '[]')
              from tasks t join zones z on z.id = t.zone_id
              where t.assignee = me.id
                and (t.work_date = app_today() or (t.status in ('pending','progress','rework') and t.work_date >= app_today() - 1)))
  );
end $$;

-- Apply a batch of things that happened on the phone (may be hours old if it was offline).
create or replace function cleaner_push(p_token text, p_events jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare d devices; me staff; e jsonb; ts timestamptz; tid text; t tasks; n int := 0; zsite text; newid text;
begin
  d := device_of(p_token);
  select * into me from staff where id = d.staff_id;
  for e in select * from jsonb_array_elements(p_events) order by (value->>'ts')::timestamptz loop
    ts  := least(coalesce((e->>'ts')::timestamptz, now()), now());
    tid := e->>'task_id';
    if tid is not null then
      select * into t from tasks where id = tid and assignee = me.id;
      if not found then tid := null; end if;     -- job was reassigned meanwhile: keep the event, change nothing
    end if;
    insert into events(id, staff_id, device_id, kind, task_id, payload, client_ts)
    values ((e->>'id')::uuid, me.id, d.id, e->>'kind', tid, coalesce(e->'p', '{}'), ts)
    on conflict (id) do nothing;
    if not found then continue; end if;          -- already applied earlier
    n := n + 1;
    case e->>'kind'
      when 'clock_in'    then update staff set status = 'idle', clock_in = ts, last_seen = now() where id = me.id;
      when 'clock_out'   then update staff set status = 'off', clock_in = null, last_seen = now() where id = me.id;
      when 'break_start' then update staff set status = 'break', last_seen = now() where id = me.id;
      when 'break_end'   then update staff set status = 'idle', last_seen = now() where id = me.id;
      when 'start' then
        if tid is not null and t.status in ('pending','rework') and e->'p'->>'qr' = t.zone_id then
          update tasks set status = 'progress', started_at = ts, start_method = coalesce(e->'p'->>'method','qr'),
                 checklist = (select coalesce(jsonb_agg(jsonb_set(x, '{ok}', 'false')), '[]') from jsonb_array_elements(t.checklist) x)
          where id = tid;
          delete from task_photos where task_id = tid;   -- a redo starts with fresh photos
          update staff set status = 'working', last_seen = now() where id = me.id;
        end if;
      when 'check' then
        if tid is not null and t.status = 'progress' then
          update tasks set checklist = jsonb_set(checklist, array[(e->'p'->>'i')], jsonb_build_object('t', checklist->((e->'p'->>'i')::int)->>'t', 'ok', (e->'p'->>'ok')::boolean))
          where id = tid and (e->'p'->>'i')::int < jsonb_array_length(checklist);
        end if;
      when 'photo' then
        if tid is not null and t.status = 'progress' then
          insert into task_photos(task_id, kind, path, taken_at) values (tid, e->'p'->>'kind', e->'p'->>'path', ts);
        end if;
      when 'finish' then
        if tid is not null and t.status = 'progress' then
          update tasks set status = 'done', ended_at = ts,
                 checklist = (select coalesce(jsonb_agg(jsonb_set(x, '{ok}', 'true')), '[]') from jsonb_array_elements(checklist) x)
          where id = tid;
          update staff set status = 'idle', last_seen = now() where id = me.id;
        end if;
      when 'issue' then
        select site_id into zsite from zones where id = e->'p'->>'zone_id';
        insert into issues(site_id, zone_id, kind, msg, by_staff, photo_path, created_at)
        values (coalesce(zsite, me.site_id), case when zsite is null then null else e->'p'->>'zone_id' end,
                e->'p'->>'kind', coalesce(e->'p'->>'msg', ''), me.id, e->'p'->>'photo', ts);
        if e->'p'->>'kind' in ('Spill','Complaint') then
          insert into tasks(zone_id, type, pri, due, note)
          values (coalesce(case when zsite is null then null else e->'p'->>'zone_id' end,
                           (select id from zones where site_id = me.site_id and active order by id limit 1)),
                  'Spill / urgent', 'Urgent', now() + interval '15 minutes', e->'p'->>'kind' || ': ' || coalesce(e->'p'->>'msg', ''))
          returning id into newid;
        end if;
      else null;  -- e.g. 'wrong_qr' is only recorded
    end case;
  end loop;
  return jsonb_build_object('applied', n);
end $$;

-- ---------------------------------------------------------------- row-level security
alter table sites            enable row level security;
alter table zones            enable row level security;
alter table teams            enable row level security;
alter table staff            enable row level security;
alter table task_types       enable row level security;
alter table routines         enable row level security;
alter table tasks            enable row level security;
alter table task_photos      enable row level security;
alter table issues           enable row level security;
alter table devices          enable row level security;
alter table activation_codes enable row level security;
alter table events           enable row level security;

do $$ declare t text; begin
  foreach t in array array['sites','zones','teams','staff','task_types','routines','tasks','task_photos','issues','devices','activation_codes','events'] loop
    execute format('drop policy if exists sup_all on %I', t);
    execute format('create policy sup_all on %I for all to authenticated using (is_supervisor()) with check (is_supervisor())', t);
  end loop;
end $$;

-- A logged-in user may always read their own staff row (so the app knows their role).
drop policy if exists own_row on staff;
create policy own_row on staff for select to authenticated using (auth_user = auth.uid());

-- Cleaners (anon) only reach the database through these functions.
revoke all on all tables in schema public from anon;
revoke execute on all functions in schema public from public, anon;
grant execute on function activate_device(text, text), cleaner_pull(text), cleaner_push(text, jsonb) to anon, authenticated;
grant execute on function create_activation(text), generate_daily_tasks(date), assign_best(text, date), is_supervisor(),
                          app_tz(), app_today() to authenticated;

-- ---------------------------------------------------------------- photo storage
-- Private bucket. Phones may only ADD files; only supervisors can look at them.
insert into storage.buckets (id, name, public) values ('photos', 'photos', false) on conflict (id) do nothing;
drop policy if exists photos_insert on storage.objects;
create policy photos_insert on storage.objects for insert to anon, authenticated
  with check (bucket_id = 'photos' and name ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}/[0-9a-f-]{36}\.jpg$');
drop policy if exists photos_read on storage.objects;
create policy photos_read on storage.objects for select to authenticated using (bucket_id = 'photos' and is_supervisor());

-- ---------------------------------------------------------------- live updates for the Control Room
do $$ begin
  begin alter publication supabase_realtime add table tasks;  exception when others then null; end;
  begin alter publication supabase_realtime add table issues; exception when others then null; end;
  begin alter publication supabase_realtime add table staff;  exception when others then null; end;
  begin alter publication supabase_realtime add table events; exception when others then null; end;
end $$;
