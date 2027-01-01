create table profiles (
  id uuid primary key references auth.users on delete cascade,
  username text not null,
  is_admin boolean not null default false
);
create table lessons (
  id bigint generated always as identity primary key,
  subject text not null,
  title text not null,
  body text not null default '',
  video_url text,
  created_at timestamptz not null default now()
);
create table progress (
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  lesson_id bigint not null references lessons on delete cascade,
  primary key (user_id, lesson_id)
);

create function new_user() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, username) values (new.id, split_part(new.email, '@', 1));
  return new;
end $$;
create trigger on_new_user after insert on auth.users for each row execute function new_user();

create function is_admin() returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select is_admin from profiles where id = auth.uid()), false)
$$;

alter table profiles enable row level security;
alter table lessons enable row level security;
alter table progress enable row level security;

create policy own_profile on profiles for select to authenticated using (id = auth.uid());
create policy read_lessons on lessons for select to authenticated using (true);
create policy admin_lessons on lessons for all to authenticated using (is_admin()) with check (is_admin());
create policy own_progress on progress for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

grant select on profiles to authenticated;
grant select, insert, update, delete on lessons, progress to authenticated;
