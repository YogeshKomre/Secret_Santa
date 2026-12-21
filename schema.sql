-- Secret Santa portal schema for Supabase
-- Run this entire file in Supabase Dashboard -> SQL Editor.
create extension if not exists pgcrypto with schema extensions;

create table if not exists public.secret_santa_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

create table if not exists public.secret_santa_employees (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 1 and 100),
  code_hash text not null unique check (code_hash ~ '^[0-9a-f]{64}$'),
  created_at timestamptz not null default now()
);

create table if not exists public.secret_santa_assignments (
  giver_id uuid primary key references public.secret_santa_employees(id) on delete cascade,
  receiver_id uuid not null unique references public.secret_santa_employees(id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint no_self_assignment check (giver_id <> receiver_id)
);

alter table public.secret_santa_admins enable row level security;
alter table public.secret_santa_employees enable row level security;
alter table public.secret_santa_assignments enable row level security;

-- No direct table access for browser clients. All access is through the RPCs below.
revoke all on public.secret_santa_admins from anon, authenticated;
revoke all on public.secret_santa_employees from anon, authenticated;
revoke all on public.secret_santa_assignments from anon, authenticated;

create or replace function public.admin_add_employee(p_name text, p_code_hash text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare new_id uuid;
begin
  if not exists (select 1 from public.secret_santa_admins where user_id = auth.uid()) then
    raise exception 'Not authorised';
  end if;
  if p_name is null or length(trim(p_name)) not between 1 and 100 then
    raise exception 'Employee name must be 1 to 100 characters';
  end if;
  if p_code_hash is null or p_code_hash !~ '^[0-9a-f]{64}$' then
    raise exception 'Invalid access code hash';
  end if;
  insert into public.secret_santa_employees(name, code_hash)
  values (trim(p_name), p_code_hash)
  returning id into new_id;
  return new_id;
end;
$$;

create or replace function public.admin_list_employees()
returns table(id uuid, name text)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.secret_santa_admins where user_id = auth.uid()) then
    raise exception 'Not authorised';
  end if;
  return query
    select e.id, e.name from public.secret_santa_employees e order by e.created_at, e.name;
end;
$$;

create or replace function public.admin_generate_draw()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  ids uuid[];
  n integer;
  i integer;
begin
  if not exists (select 1 from public.secret_santa_admins where user_id = auth.uid()) then
    raise exception 'Not authorised';
  end if;

  select array_agg(id order by random()) into ids from public.secret_santa_employees;
  n := coalesce(array_length(ids, 1), 0);
  if n < 2 then
    raise exception 'Add at least two employees before generating the draw';
  end if;

  delete from public.secret_santa_assignments;
  for i in 1..n loop
    insert into public.secret_santa_assignments(giver_id, receiver_id)
    values (ids[i], ids[case when i = n then 1 else i + 1 end]);
  end loop;
  return n;
end;
$$;

create or replace function public.reveal_partner(p_code_hash text)
returns table(partner_name text)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_code_hash is null or p_code_hash !~ '^[0-9a-f]{64}$' then
    return;
  end if;
  return query
    select receiver.name
    from public.secret_santa_employees giver
    join public.secret_santa_assignments a on a.giver_id = giver.id
    join public.secret_santa_employees receiver on receiver.id = a.receiver_id
    where giver.code_hash = p_code_hash
    limit 1;
end;
$$;

revoke all on function public.admin_add_employee(text,text) from public, anon;
revoke all on function public.admin_list_employees() from public, anon;
revoke all on function public.admin_generate_draw() from public, anon;
revoke all on function public.reveal_partner(text) from public;
grant execute on function public.admin_add_employee(text,text) to authenticated;
grant execute on function public.admin_list_employees() to authenticated;
grant execute on function public.admin_generate_draw() to authenticated;
grant execute on function public.reveal_partner(text) to anon, authenticated;

-- IMPORTANT: After creating your organiser user in Supabase Authentication,
-- copy that user's UUID and run this statement separately:
-- insert into public.secret_santa_admins(user_id) values ('YOUR_AUTH_USER_UUID');
