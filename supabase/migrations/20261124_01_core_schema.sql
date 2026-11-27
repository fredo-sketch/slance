-- SLance · 01 · Skema inti
-- Prinsip: semua tabel dikunci (RLS aktif TANPA policy, hak akses anon/authenticated dicabut).
-- Seluruh baca/tulis dari aplikasi lewat fungsi SECURITY DEFINER (lihat file 02 dan 03).
-- "Dunia": setiap profil/project punya is_demo. Akun uji (is_demo = true) hanya berinteraksi
-- dengan data uji, sehingga akun uji bersama tidak pernah melihat data pengguna asli.

create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------- profil
create table public.profiles (
  id uuid primary key,
  role text not null check (role in ('mahasiswa', 'klien', 'admin')),
  is_demo boolean not null default false,
  full_name text not null check (char_length(btrim(full_name)) between 2 and 120),
  email text not null check (char_length(email) <= 254),
  phone text check (phone is null or char_length(phone) <= 20),
  city text check (city is null or char_length(city) <= 80),
  verification text not null default 'pending' check (verification in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now()
);
create unique index profiles_email_key on public.profiles (lower(email));
create index profiles_role_world_idx on public.profiles (role, is_demo);

create table public.student_profiles (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  username text not null unique check (username ~ '^[a-z0-9][a-z0-9-]{1,59}$'),
  campus text not null check (char_length(btrim(campus)) between 2 and 120),
  major text not null check (char_length(btrim(major)) between 2 and 120),
  semester integer not null check (semester between 1 and 14),
  bio text not null default '' check (char_length(bio) <= 300),
  skills text[] not null default '{}' check (cardinality(skills) <= 7),
  ktm_path text check (ktm_path is null or char_length(ktm_path) <= 200)
);

create table public.client_profiles (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  business_name text not null check (char_length(btrim(business_name)) between 2 and 120),
  owner_name text not null check (char_length(btrim(owner_name)) between 2 and 120),
  org_type text not null check (char_length(btrim(org_type)) between 2 and 60),
  about text not null default '' check (char_length(about) <= 300)
);

-- ---------------------------------------------------------------- project
create table public.projects (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references public.profiles (id) on delete cascade,
  is_demo boolean not null default false,
  title text not null check (char_length(btrim(title)) between 10 and 120),
  category text not null check (category in ('desain', 'web', 'konten', 'sosmed', 'data', 'bahasa', 'event')),
  description text not null check (char_length(btrim(description)) between 40 and 1200),
  deliverables text[] not null check (cardinality(deliverables) between 1 and 12),
  skills text[] not null default '{}' check (cardinality(skills) <= 12),
  budget_min integer not null check (budget_min >= 50000),
  budget_max integer not null check (budget_max >= budget_min and budget_max <= 100000000),
  city text not null check (char_length(city) <= 80),
  mode text not null check (mode in ('remote', 'hybrid', 'onsite')),
  deadline date not null,
  duration_days integer not null default 7 check (duration_days between 1 and 365),
  level text not null default 'pemula' check (level in ('pemula', 'menengah')),
  status text not null default 'open' check (status in ('open', 'funding', 'in_progress', 'review', 'completed', 'cancelled')),
  moderation text not null default 'pending' check (moderation in ('pending', 'approved', 'rejected', 'flagged')),
  flag_reason text check (flag_reason is null or char_length(flag_reason) <= 300),
  hired_student_id uuid references public.profiles (id) on delete set null,
  price integer not null default 0 check (price >= 0),
  escrow text not null default 'none' check (escrow in ('none', 'held', 'released', 'refunded')),
  revision_note text check (revision_note is null or char_length(revision_note) <= 500),
  submitted_at timestamptz,
  completed_at timestamptz,
  applicant_count integer not null default 0,
  created_at timestamptz not null default now()
);
create index projects_client_idx on public.projects (client_id);
create index projects_hired_idx on public.projects (hired_student_id);
create index projects_open_idx on public.projects (is_demo, status, moderation);

create table public.applications (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects (id) on delete cascade,
  student_id uuid not null references public.profiles (id) on delete cascade,
  message text not null check (char_length(message) between 1 and 500),
  price integer not null check (price >= 50000 and price <= 100000000),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'rejected')),
  created_at timestamptz not null default now(),
  unique (project_id, student_id)
);
create index applications_student_idx on public.applications (student_id);

create table public.milestones (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects (id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 1 and 120),
  position integer not null default 0,
  done boolean not null default false
);
create index milestones_project_idx on public.milestones (project_id, position);

create table public.reviews (
  project_id uuid primary key references public.projects (id) on delete cascade,
  student_id uuid not null references public.profiles (id) on delete cascade,
  reviewer_id uuid references public.profiles (id) on delete set null,
  rating integer not null check (rating between 1 and 5),
  body text not null default '' check (char_length(body) <= 400),
  created_at timestamptz not null default now()
);
create index reviews_student_idx on public.reviews (student_id);

create table public.disputes (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects (id) on delete cascade,
  opened_by uuid references public.profiles (id) on delete set null,
  opened_role text not null check (opened_role in ('klien', 'mahasiswa')),
  reason text not null check (char_length(reason) between 10 and 600),
  status text not null default 'open' check (status in ('open', 'resolved')),
  resolution text check (resolution in ('release', 'refund')),
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);
create unique index disputes_one_open_idx on public.disputes (project_id) where status = 'open';

create table public.payouts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles (id) on delete cascade,
  amount integer not null check (amount >= 50000),
  created_at timestamptz not null default now()
);
create index payouts_student_idx on public.payouts (student_id);

create table public.feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles (id) on delete set null,
  role text not null,
  is_demo boolean not null default false,
  page text check (page is null or char_length(page) <= 200),
  category text not null check (category in ('bug', 'saran', 'tampilan', 'lainnya')),
  rating integer check (rating is null or rating between 1 and 5),
  message text not null check (char_length(btrim(message)) between 5 and 1000),
  created_at timestamptz not null default now()
);
create index feedback_created_idx on public.feedback (created_at desc);

-- ---------------------------------------------------------------- kunci semua tabel
do $$
declare t text;
begin
  foreach t in array array['profiles', 'student_profiles', 'client_profiles', 'projects', 'applications',
                           'milestones', 'reviews', 'disputes', 'payouts', 'feedback'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
  end loop;
end $$;

-- tabel/fungsi baru di schema public tidak otomatis terbuka ke API
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on functions from anon, authenticated, public;

-- ---------------------------------------------------------------- pembantu
create or replace function public.platform_fees()
returns jsonb language sql immutable
as $$ select '{"student": 0.05, "client": 0.05}'::jsonb $$;

create or replace function public._student_net(p_price integer)
returns integer language sql immutable
as $$ select p_price - round(p_price * 0.05)::integer $$;

create or replace function public._client_total(p_price integer)
returns integer language sql immutable
as $$ select p_price + round(p_price * 0.05)::integer $$;

-- profil pemanggil (kosong bila belum masuk)
create or replace function public._me()
returns public.profiles
language sql stable security definer
set search_path = public, pg_temp
as $$ select p.* from public.profiles p where p.id = auth.uid() $$;

-- ---------------------------------------------------------------- pendaftaran (trigger auth.users)
-- Peran dari pendaftaran publik hanya boleh mahasiswa/klien. Admin HANYA bisa ditentukan lewat
-- raw_app_meta_data (tidak bisa diubah pengguna) atau fungsi make_admin().
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v_meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  v_app jsonb := coalesce(new.raw_app_meta_data, '{}'::jsonb);
  v_demo boolean := coalesce((v_app ->> 'is_demo')::boolean, false);
  v_role text;
  v_name text := btrim(coalesce(v_meta ->> 'full_name', ''));
  v_email text := lower(btrim(new.email));
  v_username text;
begin
  -- metadata pendaftaran (bisa diisi siapa saja) hanya boleh memilih mahasiswa/klien
  v_role := case
    when v_app ->> 'role' = 'admin' then 'admin'
    when v_meta ->> 'role' in ('mahasiswa', 'klien') then v_meta ->> 'role'
    else '' end;
  if v_role not in ('mahasiswa', 'klien', 'admin') then
    raise exception 'Peran akun tidak valid.';
  end if;
  if char_length(v_name) < 2 then
    raise exception 'Nama lengkap wajib diisi.';
  end if;
  if v_role = 'mahasiswa' and not v_demo and v_email !~* '^[^@[:space:]]+@([a-z0-9-]+\.)*ac\.id$' then
    raise exception 'Mahasiswa wajib memakai email kampus berakhiran .ac.id.';
  end if;

  insert into public.profiles (id, role, is_demo, full_name, email, phone, city, verification)
  values (new.id, v_role, v_demo, v_name, v_email,
          nullif(btrim(v_meta ->> 'phone'), ''), nullif(btrim(v_meta ->> 'city'), ''),
          case when v_role = 'admin' then 'approved' else 'pending' end);

  if v_role = 'mahasiswa' then
    v_username := trim(both '-' from lower(regexp_replace(v_name, '[^a-zA-Z0-9]+', '-', 'g')));
    if char_length(v_username) < 2 then v_username := 'mhs'; end if;
    v_username := left(v_username, 50) || '-' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 5);
    insert into public.student_profiles (user_id, username, campus, major, semester, bio)
    values (new.id, v_username,
            coalesce(nullif(btrim(v_meta ->> 'campus'), ''), 'Kampus lainnya'),
            coalesce(nullif(btrim(v_meta ->> 'major'), ''), 'Belum diisi'),
            least(14, greatest(1, coalesce(nullif(v_meta ->> 'semester', '')::integer, 1))),
            left(coalesce(v_meta ->> 'bio', ''), 300));
  elsif v_role = 'klien' then
    insert into public.client_profiles (user_id, business_name, owner_name, org_type, about)
    values (new.id,
            coalesce(nullif(btrim(v_meta ->> 'business_name'), ''), v_name),
            v_name,
            coalesce(nullif(btrim(v_meta ->> 'org_type'), ''), 'UMKM'),
            left(coalesce(v_meta ->> 'about', ''), 300));
  end if;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- hapus profil bila akun auth dihapus
create or replace function public.handle_deleted_user()
returns trigger language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  delete from public.profiles where id = old.id;
  return old;
end;
$$;

drop trigger if exists on_auth_user_deleted on auth.users;
create trigger on_auth_user_deleted
  after delete on auth.users
  for each row execute function public.handle_deleted_user();

-- jumlah pelamar dijaga trigger agar siswa lain tidak perlu membaca lamaran orang lain
create or replace function public._sync_applicant_count()
returns trigger language plpgsql security definer
set search_path = public, pg_temp
as $$
declare v_project uuid := coalesce(new.project_id, old.project_id);
begin
  update public.projects p
     set applicant_count = (select count(*) from public.applications a where a.project_id = v_project)
   where p.id = v_project;
  return null;
end;
$$;

drop trigger if exists applications_count_trg on public.applications;
create trigger applications_count_trg
  after insert or delete on public.applications
  for each row execute function public._sync_applicant_count();

-- hak eksekusi pembantu: tidak dipanggil langsung dari API
revoke all on function public._me() from public, anon, authenticated;
revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.handle_deleted_user() from public, anon, authenticated;
revoke all on function public._sync_applicant_count() from public, anon, authenticated;
