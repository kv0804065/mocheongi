-- 모청이 Supabase 설정 (SQL Editor에 통째로 붙여넣고 Run)

-- 1) 회원 포인트: 가입하면 5,000P, 30일 유효
create table if not exists profiles (
  id uuid primary key references auth.users on delete cascade,
  points int not null default 5000,
  points_expire timestamptz not null default now() + interval '30 days',
  created_at timestamptz not null default now()
);
alter table profiles enable row level security;
create policy "본인 포인트 보기" on profiles for select using (auth.uid() = id);

create or replace function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles(id) values (new.id) on conflict do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function handle_new_user();

-- 2) 청첩장
create table if not exists invitations (
  id text primary key,
  user_id uuid not null references auth.users on delete cascade,
  data jsonb not null,
  created_at timestamptz not null default now()
);
alter table invitations enable row level security;
create policy "내 청첩장 보기" on invitations for select using (auth.uid() = user_id);
create policy "내 청첩장 수정" on invitations for update using (auth.uid() = user_id);
create policy "내 청첩장 삭제" on invitations for delete using (auth.uid() = user_id);
-- 새로 만들기는 아래 함수로만 (포인트 차감을 서버에서 처리)

create or replace function issue_invitation(p_id text, p_data jsonb) returns int
language plpgsql security definer set search_path = public as $$
declare pr profiles; price int := 5000;
begin
  select * into pr from profiles where id = auth.uid() for update;
  if pr is null then raise exception 'NO_PROFILE'; end if;
  if pr.points_expire < now() then raise exception 'EXPIRED'; end if;
  if pr.points < price then raise exception 'NO_POINTS'; end if;
  insert into invitations(id, user_id, data) values (p_id, auth.uid(), p_data);
  update profiles set points = points - price where id = pr.id;
  return pr.points - price;
end $$;
grant execute on function issue_invitation(text, jsonb) to authenticated;

-- 링크를 아는 하객만 청첩장 1개를 볼 수 있게 (전체 목록은 못 봄)
create or replace function get_invitation(p_id text) returns jsonb
language sql security definer set search_path = public as $$
  select data from invitations where id = p_id
$$;
grant execute on function get_invitation(text) to anon, authenticated;

-- 3) 방명록
create table if not exists guestbook (
  id bigint generated always as identity primary key,
  inv_id text not null references invitations(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 20),
  message text not null check (char_length(message) between 1 and 200),
  created_at timestamptz not null default now()
);
alter table guestbook enable row level security;
create policy "누구나 남기기" on guestbook for insert with check (true);
create policy "주인만 지우기" on guestbook for delete using (
  exists (select 1 from invitations i where i.id = inv_id and i.user_id = auth.uid()));
create or replace function get_guestbook(p_id text)
returns table(id bigint, name text, message text, created_at timestamptz)
language sql security definer set search_path = public as $$
  select id, name, message, created_at from guestbook where inv_id = p_id order by created_at desc limit 200
$$;
grant execute on function get_guestbook(text) to anon, authenticated;

-- 4) 참석 의사 (주인만 볼 수 있음)
create table if not exists rsvp (
  id bigint generated always as identity primary key,
  inv_id text not null references invitations(id) on delete cascade,
  side text, attend text,
  name text not null check (char_length(name) between 1 and 20),
  cnt int not null default 1 check (cnt between 1 and 20),
  meal text,
  created_at timestamptz not null default now()
);
alter table rsvp enable row level security;
create policy "누구나 전달" on rsvp for insert with check (true);
create policy "주인만 보기" on rsvp for select using (
  exists (select 1 from invitations i where i.id = inv_id and i.user_id = auth.uid()));

-- 5) 관리자 목록 + 가입·로그인 기록
create table if not exists admins (email text primary key);
-- ↓ 내 이메일로 바꿔서 실행
insert into admins(email) values ('kv080406@gmail.com') on conflict do nothing;
alter table admins enable row level security;

create or replace function is_admin() returns boolean
language sql security definer set search_path = public as $$
  select exists (select 1 from admins where email = auth.jwt() ->> 'email')
$$;

create table if not exists login_logs (
  id bigint generated always as identity primary key,
  user_id uuid references auth.users on delete set null,
  email text,
  event text not null,     -- signup / login / logout / password_reset
  method text,             -- password / magic / kakao
  created_at timestamptz not null default now()
);
alter table login_logs enable row level security;
create policy "본인 기록 남기기" on login_logs for insert with check (auth.uid() = user_id);
create policy "관리자만 보기" on login_logs for select using (is_admin());
