-- =====================================================================
-- HPM One: the central app for all staff (directory, tasks, requests).
-- Run AFTER schema.sql (it uses the sites table and app_tz()).
-- Then run hpmone-seed.sql. Safe to run again.
--
-- How it works
--   * one_people is the staff directory. Each person has a position (with a
--     level 0–5) and "reports_to". one_rebuild_paths() stores each person's
--     chain of bosses in path (top boss first, the person last).
--   * Who sees what: you see a person, and their tasks, when your id is in
--     their path, i.e. you are them or above them. The Director sees everyone.
--   * People never write to the tables directly. Every change goes through a
--     one_* function that checks the rules and writes a history line.
--   * Field staff (level 0) use the CleanOps picture app with phone activation;
--     everyone else signs in with email (Supabase Auth, auth_user).
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------- tables
create table if not exists one_departments (
  id   text primary key,              -- short code, e.g. OPS
  name text not null,
  icon text default '🏢'
);

create table if not exists one_positions (
  name          text primary key,       -- e.g. 'Site Supervisor'
  level         int  not null check (level between 0 and 5),
  department_id text references one_departments(id),
  perms         text[] not null default '{}'   -- extra roles: 'hr', 'dispatcher', 'director'
);

create table if not exists one_people (
  id            text primary key,       -- staff number, e.g. HPM023
  name          text not null,
  position      text not null references one_positions(name) on update cascade,
  department_id text references one_departments(id),
  site_id       text references sites(id),
  reports_to    text references one_people(id) deferrable initially deferred,
  phone         text,
  email         text,
  auth_user     uuid unique,            -- their login (levels 1–5)
  active        boolean not null default true,
  path          text[]                  -- bosses from the top down to this person; kept by one_rebuild_paths()
);
create index if not exists one_people_path_idx on one_people using gin (path);

create table if not exists one_request_kinds (
  kind          text primary key,       -- leave, purchase, vehicle…
  label         text not null,
  icon          text default '📝',
  unit          text,                   -- days, USD, trip…
  approver_perm text                    -- if set, goes to whoever holds this extra role (e.g. dispatcher)
);

-- Who may approve how much. No row for a level = that level cannot approve this kind.
create table if not exists one_limits (
  kind       text references one_request_kinds(kind) on delete cascade,
  level      int check (level between 0 and 5),
  max_amount numeric,                   -- null = no limit
  primary key (kind, level)
);

create table if not exists one_settings (
  key   text primary key,
  value jsonb not null
);

create table if not exists one_items (
  id              uuid primary key default gen_random_uuid(),
  kind            text not null default 'task',     -- 'task' or a request kind
  title           text not null,
  details         text,
  created_by      text not null references one_people(id),
  assignee        text references one_people(id),   -- task: who does it. request: who asked.
  approver        text references one_people(id),   -- request: who decides
  status          text not null default 'open' check (status in
                  ('open','accepted','progress','submitted','done','rework','cancelled','pending','approved','rejected')),
  priority        text not null default 'normal' check (priority in ('low','normal','high','urgent')),
  due_at          timestamptz,
  site_id         text references sites(id),
  department_id   text references one_departments(id),
  checklist       jsonb not null default '[]',      -- [{"t":"Mop floor","ok":false}]
  needs_photo     boolean not null default false,
  proof           jsonb not null default '[]',      -- [{"url":"…","at":"…"}]
  amount          numeric,
  rating          int check (rating between 1 and 5),
  escalated_to    text references one_people(id),
  escalation_step int not null default 0,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  done_at         timestamptz
);
create index if not exists one_items_assignee_idx on one_items(assignee);
create index if not exists one_items_open_idx on one_items(status, due_at);

create table if not exists one_events (
  id      uuid primary key default gen_random_uuid(),
  item_id uuid references one_items(id) on delete cascade,
  actor   text references one_people(id),
  action  text not null,
  note    text,
  at      timestamptz not null default now()
);
create index if not exists one_events_item_idx on one_events(item_id);

-- ------------------------------------------------- reporting-line paths
-- Rebuilds every path. People caught in a loop (A reports to B reports to A)
-- end up with no path, so they see nothing until HR fixes the loop.
create or replace function one_rebuild_paths() returns int
language plpgsql security definer set search_path = public as $$
declare broken int;
begin
  update one_people set path = null where path is not null;
  with recursive t(id, path) as (
    select id, array[id] from one_people where reports_to is null
    union all
    select p.id, t.path || p.id
    from one_people p join t on p.reports_to = t.id
    where not p.id = any(t.path)
  )
  update one_people p set path = t.path from t where t.id = p.id;
  select count(*) into broken from one_people where path is null;
  return broken;    -- number of people with a broken reporting line
end $$;

create or replace function one_paths_trigger() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if pg_trigger_depth() = 1 then perform one_rebuild_paths(); end if;
  return null;
end $$;

drop trigger if exists one_people_paths on one_people;
create trigger one_people_paths after insert or delete or update of reports_to on one_people
  for each statement execute function one_paths_trigger();

-- ------------------------------------------------------------ helpers
create or replace function one_my_id() returns text
language sql stable security definer set search_path = public as $$
  select id from one_people where auth_user = auth.uid() and active limit 1
$$;

create or replace function one_level(p_person text) returns int
language sql stable security definer set search_path = public as $$
  select po.level from one_people pe join one_positions po on po.name = pe.position where pe.id = p_person
$$;

create or replace function one_has_perm(p_person text, p_perm text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select p_perm = any(po.perms) from one_people pe join one_positions po on po.name = pe.position
                   where pe.id = p_person), false)
$$;

-- Is p_viewer the person, or above them in the reporting line?
create or replace function one_is_above(p_viewer text, p_person text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select p_viewer = any(path) from one_people where id = p_person), false)
$$;

create or replace function one_sees(p_person text) returns boolean
language sql stable security definer set search_path = public as $$
  select one_is_above(one_my_id(), p_person)
$$;

-- Is this person one of my bosses? (so people can see who they report to)
create or replace function one_is_my_boss(p_person text) returns boolean
language sql stable security definer set search_path = public as $$
  select one_is_above(p_person, one_my_id())
$$;

-- Directory admins: the Director (level 5) and anyone with the 'hr' role.
create or replace function one_is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(one_level(one_my_id()) = 5 or one_has_perm(one_my_id(), 'hr'), false)
$$;

create or replace function one_can_see_item(p_item uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from one_items i where i.id = p_item and (
    one_sees(i.assignee) or one_sees(i.created_by)
    or i.approver = one_my_id() or i.escalated_to = one_my_id()))
$$;

-- Who decides a request: someone holding the kind's extra role (e.g. dispatcher),
-- otherwise the nearest boss up the line whose limit covers the amount.
create or replace function one_route(p_person text, p_kind text, p_amount numeric) returns text
language plpgsql stable security definer set search_path = public as $$
declare k one_request_kinds; chain text[]; a text; lim record; i int;
begin
  select * into k from one_request_kinds where kind = p_kind;
  if not found then raise exception 'Unknown request type: %', p_kind; end if;
  if k.approver_perm is not null then
    return (select pe.id from one_people pe join one_positions po on po.name = pe.position
            where pe.active and pe.id <> p_person and k.approver_perm = any(po.perms)
            order by po.level, pe.id limit 1);
  end if;
  select path into chain from one_people where id = p_person;
  if chain is null then return null; end if;
  for i in reverse array_length(chain, 1) - 1 .. 1 loop     -- nearest boss first
    a := chain[i];
    select max_amount into lim from one_limits where kind = p_kind and level = one_level(a);
    if found and (lim.max_amount is null or lim.max_amount >= coalesce(p_amount, 0)) then
      if (select active from one_people where id = a) then return a; end if;
    end if;
  end loop;
  return null;
end $$;

create or replace function one_log(p_item uuid, p_actor text, p_action text, p_note text) returns void
language sql security definer set search_path = public as $$
  insert into one_events(item_id, actor, action, note) values (p_item, p_actor, p_action, p_note)
$$;

-- ------------------------------------------------------------ actions
-- Give someone a task. You can give tasks to yourself and to anyone below you.
create or replace function one_create_task(
  p_title text, p_assignee text, p_due timestamptz default null, p_priority text default 'normal',
  p_details text default null, p_checklist jsonb default '[]', p_needs_photo boolean default false,
  p_site text default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare me text := one_my_id(); new_id uuid;
begin
  if me is null then raise exception 'Not signed in'; end if;
  if coalesce(trim(p_title), '') = '' then raise exception 'A task needs a title'; end if;
  if not one_is_above(me, p_assignee) then
    raise exception 'You can only give tasks to yourself or people in your team';
  end if;
  insert into one_items(kind, title, details, created_by, assignee, due_at, priority, checklist, needs_photo,
                        site_id, department_id)
  select 'task', trim(p_title), p_details, me, p_assignee, p_due, coalesce(p_priority, 'normal'),
         coalesce((select jsonb_agg(jsonb_build_object('t', x, 'ok', false))
                   from jsonb_array_elements_text(coalesce(p_checklist, '[]')) x), '[]'),
         coalesce(p_needs_photo, false), coalesce(p_site, pe.site_id), pe.department_id
  from one_people pe where pe.id = p_assignee
  returning id into new_id;
  perform one_log(new_id, me, 'created', null);
  return new_id;
end $$;

-- Every change to an existing task or request.
--   accept, start, check {i, ok}, submit {proof:[…]}       : the person doing it
--   verify {rating}, rework (note needed)                   : the task giver or anyone above the doer
--   reassign {to}                                           : the giver or anyone above the doer; "to" must be in your team
--   cancel                                                  : the task giver
--   decide {approve: true/false}                            : the approver of a request (a rejection needs a note)
--   comment (note)                                          : anyone who can see it
create or replace function one_act(p_item uuid, p_action text, p_note text default null, p_payload jsonb default '{}')
returns text language plpgsql security definer set search_path = public as $$
declare me text := one_my_id(); it one_items; checker boolean; i int; target text;
begin
  if me is null then raise exception 'Not signed in'; end if;
  select * into it from one_items where id = p_item for update;
  if not found or not one_can_see_item(p_item) then raise exception 'Item not found'; end if;
  checker := me <> it.assignee and (it.created_by = me or one_is_above(me, it.assignee));
  p_payload := coalesce(p_payload, '{}');

  if p_action = 'accept' then
    if it.assignee <> me or it.status not in ('open','rework') then raise exception 'Cannot accept now'; end if;
    update one_items set status = 'accepted' where id = p_item;
  elsif p_action = 'start' then
    if it.assignee <> me or it.status not in ('open','accepted','rework') then raise exception 'Cannot start now'; end if;
    update one_items set status = 'progress' where id = p_item;
  elsif p_action = 'check' then
    if it.assignee <> me or it.status <> 'progress' then raise exception 'Start the task first'; end if;
    i := (p_payload->>'i')::int;
    if i is null or i < 0 or i >= jsonb_array_length(it.checklist) then raise exception 'No such checklist line'; end if;
    update one_items set checklist = jsonb_set(checklist, array[i::text, 'ok'], to_jsonb(coalesce((p_payload->>'ok')::boolean, true)))
    where id = p_item;
  elsif p_action = 'submit' then
    if it.assignee <> me or it.status <> 'progress' then raise exception 'Start the task first'; end if;
    update one_items set proof = proof || coalesce(p_payload->'proof', '[]') where id = p_item returning * into it;
    if it.needs_photo and jsonb_array_length(it.proof) = 0 then raise exception 'This task needs a photo'; end if;
    update one_items set status = 'submitted' where id = p_item;
  elsif p_action in ('verify','rework') then
    if not checker or it.status <> 'submitted' then raise exception 'Only the task giver or a boss can check it'; end if;
    if p_action = 'verify' then
      update one_items set status = 'done', done_at = now(),
             rating = least(5, greatest(1, coalesce((p_payload->>'rating')::int, 5))) where id = p_item;
    else
      if coalesce(trim(p_note), '') = '' then raise exception 'Say what needs fixing'; end if;
      update one_items set status = 'rework' where id = p_item;
    end if;
  elsif p_action = 'reassign' then
    target := p_payload->>'to';
    if not checker and it.created_by <> me then raise exception 'Only the task giver or a boss can move it'; end if;
    if it.kind <> 'task' or it.status in ('done','cancelled') then raise exception 'Cannot move this item'; end if;
    if target is null or not one_is_above(me, target) then raise exception 'Move it to someone in your team'; end if;
    update one_items set assignee = target, status = 'open', escalated_to = null, escalation_step = 0,
           department_id = (select department_id from one_people where id = target) where id = p_item;
    p_note := coalesce(p_note, 'to ' || target);
  elsif p_action = 'cancel' then
    if it.created_by <> me or it.status in ('done','approved','rejected') then raise exception 'Only the giver can cancel'; end if;
    update one_items set status = 'cancelled' where id = p_item;
  elsif p_action = 'decide' then
    if it.approver is distinct from me or it.status <> 'pending' then raise exception 'This is not waiting for you'; end if;
    if not coalesce((p_payload->>'approve')::boolean, false) and coalesce(trim(p_note), '') = '' then
      raise exception 'Say why you are rejecting';
    end if;
    update one_items set status = case when coalesce((p_payload->>'approve')::boolean, false) then 'approved' else 'rejected' end,
           done_at = now() where id = p_item;
    p_action := case when (p_payload->>'approve')::boolean then 'approved' else 'rejected' end;
  elsif p_action = 'comment' then
    if coalesce(trim(p_note), '') = '' then raise exception 'Empty comment'; end if;
  else
    raise exception 'Unknown action: %', p_action;
  end if;

  update one_items set updated_at = now() where id = p_item;
  perform one_log(p_item, me, p_action, p_note);
  return (select status from one_items where id = p_item);
end $$;

-- Ask for leave, a purchase, a vehicle… It goes to the right approver automatically.
create or replace function one_request(p_kind text, p_title text, p_amount numeric default null,
                                       p_details text default null, p_due timestamptz default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare me text := one_my_id(); appr text; new_id uuid;
begin
  if me is null then raise exception 'Not signed in'; end if;
  appr := one_route(me, p_kind, p_amount);
  if appr is null then raise exception 'Nobody can approve this yet. Ask HR to set the approval limits.'; end if;
  insert into one_items(kind, title, details, created_by, assignee, approver, status, amount, due_at, site_id, department_id)
  select p_kind, coalesce(nullif(trim(p_title), ''), k.label), p_details, me, me, appr, 'pending', p_amount, p_due,
         pe.site_id, pe.department_id
  from one_people pe, one_request_kinds k where pe.id = me and k.kind = p_kind
  returning id into new_id;
  perform one_log(new_id, me, 'requested', null);
  return new_id;
end $$;

-- Shows the requester who will decide, before they send.
create or replace function one_route_preview(p_kind text, p_amount numeric)
returns table(id text, name text, "position" text)
language sql stable security definer set search_path = public as $$
  select pe.id, pe.name, pe.position from one_people pe where pe.id = one_route(one_my_id(), p_kind, p_amount)
$$;

-- 🆘 Ask your boss for help right now. Shows at the top of the boss's screen until they tap "I'm on it".
create or replace function one_sos(p_note text default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare me text := one_my_id(); boss text; new_id uuid;
begin
  if me is null then raise exception 'Not signed in'; end if;
  select reports_to into boss from one_people where id = me;
  if boss is null then raise exception 'You have no boss in the directory'; end if;
  insert into one_items(kind, title, details, created_by, assignee, approver, status, priority, due_at, site_id, department_id)
  select 'sos', 'SOS', p_note, me, me, boss, 'pending', 'urgent', now(), site_id, department_id from one_people where id = me
  returning id into new_id;
  perform one_log(new_id, me, 'sos', p_note);
  return new_id;
end $$;

-- Late tasks climb the reporting line: step 1 = the doer's boss (at the due time),
-- step 2 = the boss's boss after 15 min, step 3 = one more after 45 min.
-- Never above max_level (4 = managers). Run every 5 minutes by pg_cron.
create or replace function one_escalate() returns int
language plpgsql security definer set search_path = public as $$
declare cfg jsonb; steps int[]; maxlvl int; r record; late_min numeric; step int; chain text[]; tgt text; n int := 0; k int;
begin
  select value into cfg from one_settings where key = 'escalation';
  steps  := coalesce((select array_agg(x::int) from jsonb_array_elements_text(cfg->'steps_min') x), array[0,15,45]);
  maxlvl := coalesce((cfg->>'max_level')::int, 4);
  for r in select i.*, pe.path from one_items i join one_people pe on pe.id = i.assignee
           where i.kind = 'task' and i.status in ('open','accepted','progress','rework')
             and i.due_at is not null and i.due_at < now() loop
    late_min := extract(epoch from now() - r.due_at) / 60;
    step := (select count(*) from unnest(steps) s where s <= late_min);
    if step <= r.escalation_step or r.path is null then continue; end if;
    chain := r.path; tgt := null;
    for k in 1 .. step loop                                   -- climb, but stop at max_level
      exit when array_length(chain, 1) - k < 1;
      exit when tgt is not null and one_level(chain[array_length(chain, 1) - k]) > maxlvl;
      tgt := chain[array_length(chain, 1) - k];
    end loop;
    if tgt is null then continue; end if;
    update one_items set escalated_to = tgt, escalation_step = step, updated_at = now() where id = r.id;
    perform one_log(r.id, null, 'escalated', 'to ' || tgt || ' after ' || round(late_min) || ' min');
    n := n + 1;
  end loop;
  return n;
end $$;

-- Load or update the staff directory from the CSV import (HR and the Director only).
-- p_rows: [{"id","name","position","department","site","reports_to","phone","email"}, …]
-- Returns {"ok", "errors":[…], "added", "updated", "left"}. Nothing is saved if there is any error.
create or replace function one_import_people(p_rows jsonb, p_dry_run boolean default true,
                                             p_mark_missing_left boolean default false) returns jsonb
language plpgsql security definer set search_path = public as $$
declare errs text[] := '{}'; r jsonb; added int := 0; updated int := 0; gone int := 0; broken text[];
begin
  if not one_is_admin() then raise exception 'Only HR or the Director can import the directory'; end if;
  for r in select * from jsonb_array_elements(p_rows) loop
    if coalesce(r->>'id','') = '' or coalesce(r->>'name','') = '' then errs := errs || ('Row without id or name: ' || r::text); continue; end if;
    if not exists (select 1 from one_positions where name = r->>'position') then
      errs := errs || (r->>'id' || ': unknown position "' || coalesce(r->>'position','') || '"'); end if;
    if coalesce(r->>'department','') <> '' and not exists (select 1 from one_departments where id = r->>'department') then
      errs := errs || (r->>'id' || ': unknown department "' || (r->>'department') || '"'); end if;
    if coalesce(r->>'site','') <> '' and not exists (select 1 from sites where id = r->>'site') then
      errs := errs || (r->>'id' || ': unknown site "' || (r->>'site') || '"'); end if;
    if coalesce(r->>'reports_to','') <> '' and not exists (select 1 from jsonb_array_elements(p_rows) x where x->>'id' = r->>'reports_to')
       and not exists (select 1 from one_people where id = r->>'reports_to') then
      errs := errs || (r->>'id' || ': boss "' || (r->>'reports_to') || '" is not in the directory'); end if;
  end loop;
  if (select count(*) from jsonb_array_elements(p_rows)) <> (select count(distinct x->>'id') from jsonb_array_elements(p_rows) x) then
    errs := errs || 'The same id appears twice'::text; end if;
  if array_length(errs, 1) > 0 then return jsonb_build_object('ok', false, 'errors', to_jsonb(errs)); end if;

  begin
    select count(*) into added from jsonb_array_elements(p_rows) x where not exists (select 1 from one_people where id = x->>'id');
    updated := jsonb_array_length(p_rows) - added;
    insert into one_people(id, name, position, department_id, site_id, reports_to, phone, email, active)
    select x->>'id', x->>'name', x->>'position',
           coalesce(nullif(x->>'department',''), (select department_id from one_positions where name = x->>'position')),
           nullif(x->>'site',''), nullif(x->>'reports_to',''), nullif(x->>'phone',''), nullif(x->>'email',''), true
    from jsonb_array_elements(p_rows) x
    on conflict (id) do update set name = excluded.name, position = excluded.position, department_id = excluded.department_id,
      site_id = excluded.site_id, reports_to = excluded.reports_to, phone = excluded.phone, email = excluded.email, active = true;
    if p_mark_missing_left then
      update one_people set active = false
      where active and id not in (select x->>'id' from jsonb_array_elements(p_rows) x) and id <> one_my_id();
      get diagnostics gone = row_count;
    end if;
    perform one_rebuild_paths();
    -- name the imported rows that are cut off from the top boss (at most 10)
    select array_agg(id) into broken from (
      select id from one_people where path is null and active
      order by (id in (select x->>'id' from jsonb_array_elements(p_rows) x)) desc, id limit 10) b;
    if broken is not null then
      raise exception using errcode = 'P0001', message = 'loop:' || array_to_string(broken, ', ');
    end if;
    if p_dry_run then raise exception using errcode = 'P0002', message = 'dry run'; end if;
  exception
    when sqlstate 'P0001' then
      return jsonb_build_object('ok', false, 'errors', jsonb_build_array(
        'Reporting line goes round in a loop for: ' || substr(sqlerrm, 6)));
    when sqlstate 'P0002' then
      return jsonb_build_object('ok', true, 'dry_run', true, 'added', added, 'updated', updated, 'left', gone);
  end;
  return jsonb_build_object('ok', true, 'dry_run', false, 'added', added, 'updated', updated, 'left', gone);
end $$;

-- ------------------------------------------------ row-level security
alter table one_departments   enable row level security;
alter table one_positions     enable row level security;
alter table one_people        enable row level security;
alter table one_request_kinds enable row level security;
alter table one_limits        enable row level security;
alter table one_settings      enable row level security;
alter table one_items         enable row level security;
alter table one_events        enable row level security;

do $$ declare t text; begin
  foreach t in array array['one_departments','one_positions','one_request_kinds','one_limits','one_settings'] loop
    execute format('drop policy if exists read_all on %I', t);
    execute format('create policy read_all on %I for select to authenticated using (one_my_id() is not null)', t);
    execute format('drop policy if exists admin_write on %I', t);
    execute format('create policy admin_write on %I for all to authenticated using (one_is_admin()) with check (one_is_admin())', t);
  end loop;
end $$;

-- People: yourself, everyone below you, and your own bosses (so you know who they are). Admins see all.
drop policy if exists see_people on one_people;
create policy see_people on one_people for select to authenticated using (
  one_sees(id) or one_is_my_boss(id) or one_is_admin());
drop policy if exists admin_write on one_people;
create policy admin_write on one_people for all to authenticated using (one_is_admin()) with check (one_is_admin());

drop policy if exists see_items on one_items;
create policy see_items on one_items for select to authenticated using (one_can_see_item(id));
drop policy if exists see_events on one_events;
create policy see_events on one_events for select to authenticated using (one_can_see_item(item_id));

revoke all on one_departments, one_positions, one_people, one_request_kinds, one_limits, one_settings,
              one_items, one_events from anon;
grant select on one_departments, one_positions, one_people, one_request_kinds, one_limits, one_settings,
               one_items, one_events to authenticated;
grant insert, update, delete on one_departments, one_positions, one_people, one_request_kinds, one_limits,
               one_settings to authenticated;   -- limited to admins by the policies above

do $$ declare f text; begin
  foreach f in array array['one_rebuild_paths()','one_escalate()','one_paths_trigger()','one_log(uuid,text,text,text)',
                           'one_route(text,text,numeric)','one_is_above(text,text)','one_level(text)','one_has_perm(text,text)'] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
  end loop;
  foreach f in array array['one_create_task(text,text,timestamptz,text,text,jsonb,boolean,text)',
                           'one_act(uuid,text,text,jsonb)','one_request(text,text,numeric,text,timestamptz)',
                           'one_route_preview(text,numeric)','one_sos(text)','one_import_people(jsonb,boolean,boolean)',
                           'one_my_id()','one_sees(text)','one_is_my_boss(text)','one_is_admin()','one_can_see_item(uuid)'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;

-- Live updates for the dashboards
do $$ begin
  begin alter publication supabase_realtime add table one_items;  exception when others then null; end;
  begin alter publication supabase_realtime add table one_events; exception when others then null; end;
end $$;
