-- ============================================================
-- MagangFlow - Absensi, Peer Experience Match, OCR Memo & CV
-- Jalankan seluruh script ini di SQL Editor Supabase
-- Sudah termasuk GRANT agar bebas error 42501
-- ============================================================

create extension if not exists "pgcrypto";

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nama text not null,
  nim_atau_nis text default '',
  company_name text default '',
  role text not null default 'peserta' check (role in ('peserta', 'pembimbing')),
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, nama, nim_atau_nis, company_name, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'nama', split_part(new.email, '@', 1)),
    coalesce(new.raw_user_meta_data->>'nim_atau_nis', ''),
    coalesce(new.raw_user_meta_data->>'company_name', ''),
    'peserta'
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

create table if not exists public.attendance (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  user_name text not null,
  company_name text default '',
  att_date date not null default current_date,
  status text not null default 'hadir' check (status in ('hadir', 'izin', 'sakit')),
  check_in_at timestamptz default now(),
  check_out_at timestamptz,
  activity_note text default '',
  tags text[] not null default '{}',
  issue_status text not null default 'selesai' check (issue_status in ('selesai', 'kendala')),
  review_status text not null default 'menunggu'
    check (review_status in ('menunggu', 'disetujui', 'perlu_revisi')),
  reviewer_note text default '',
  created_at timestamptz not null default now(),
  unique (user_id, att_date)
);

create table if not exists public.solution_posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  author_name text not null,
  company_name text default '',
  title text not null,
  detail text not null default '',
  tags text[] not null default '{}',
  status text not null default 'terbuka' check (status in ('terbuka', 'selesai')),
  created_at timestamptz not null default now()
);

create table if not exists public.solution_replies (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.solution_posts(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  author_name text not null,
  company_name text default '',
  content text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.memo_notes (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  ocr_text text not null,
  tags text[] not null default '{}',
  created_at timestamptz not null default now()
);

create or replace function public.current_user_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select role from public.profiles where id = auth.uid();
$$;

alter table public.profiles enable row level security;
alter table public.attendance enable row level security;
alter table public.solution_posts enable row level security;
alter table public.solution_replies enable row level security;
alter table public.memo_notes enable row level security;

-- profiles
drop policy if exists "profiles_select_all" on public.profiles;
create policy "profiles_select_all" on public.profiles
  for select using (auth.role() = 'authenticated');
drop policy if exists "profiles_update_self" on public.profiles;
create policy "profiles_update_self" on public.profiles
  for update using (id = auth.uid() or public.current_user_role() = 'pembimbing');

-- attendance (bisa dibaca semua user terautentikasi agar Peer Experience Match berjalan lintas perusahaan)
drop policy if exists "attendance_select_all" on public.attendance;
create policy "attendance_select_all" on public.attendance
  for select using (auth.role() = 'authenticated');
drop policy if exists "attendance_insert_self" on public.attendance;
create policy "attendance_insert_self" on public.attendance
  for insert with check (user_id = auth.uid());
drop policy if exists "attendance_update_self_or_pembimbing" on public.attendance;
create policy "attendance_update_self_or_pembimbing" on public.attendance
  for update using (user_id = auth.uid() or public.current_user_role() = 'pembimbing');

-- solution_posts & replies
drop policy if exists "solposts_select_all" on public.solution_posts;
create policy "solposts_select_all" on public.solution_posts
  for select using (auth.role() = 'authenticated');
drop policy if exists "solposts_insert_self" on public.solution_posts;
create policy "solposts_insert_self" on public.solution_posts
  for insert with check (author_id = auth.uid());
drop policy if exists "solposts_update_owner_or_pembimbing" on public.solution_posts;
create policy "solposts_update_owner_or_pembimbing" on public.solution_posts
  for update using (author_id = auth.uid() or public.current_user_role() = 'pembimbing');
drop policy if exists "solposts_delete_owner_or_pembimbing" on public.solution_posts;
create policy "solposts_delete_owner_or_pembimbing" on public.solution_posts
  for delete using (author_id = auth.uid() or public.current_user_role() = 'pembimbing');

drop policy if exists "solreplies_select_all" on public.solution_replies;
create policy "solreplies_select_all" on public.solution_replies
  for select using (auth.role() = 'authenticated');
drop policy if exists "solreplies_insert_self" on public.solution_replies;
create policy "solreplies_insert_self" on public.solution_replies
  for insert with check (author_id = auth.uid());

-- memo_notes (pribadi per peserta / dapat dibaca pembimbing)
drop policy if exists "memo_select_owner_or_pembimbing" on public.memo_notes;
create policy "memo_select_owner_or_pembimbing" on public.memo_notes
  for select using (owner_id = auth.uid() or public.current_user_role() = 'pembimbing');
drop policy if exists "memo_insert_self" on public.memo_notes;
create policy "memo_insert_self" on public.memo_notes
  for insert with check (owner_id = auth.uid());
drop policy if exists "memo_update_self" on public.memo_notes;
create policy "memo_update_self" on public.memo_notes
  for update using (owner_id = auth.uid());
drop policy if exists "memo_delete_self" on public.memo_notes;
create policy "memo_delete_self" on public.memo_notes
  for delete using (owner_id = auth.uid() or public.current_user_role() = 'pembimbing');

-- GRANT wajib untuk project Supabase baru (mencegah error 42501)
grant usage on schema public to authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, update on public.attendance to authenticated;
grant select, insert, update, delete on public.solution_posts to authenticated;
grant select, insert on public.solution_replies to authenticated;
grant select, insert, update, delete on public.memo_notes to authenticated;

-- Realtime
alter publication supabase_realtime add table public.attendance;
alter publication supabase_realtime add table public.solution_posts;
alter publication supabase_realtime add table public.solution_replies;
alter publication supabase_realtime add table public.memo_notes;
