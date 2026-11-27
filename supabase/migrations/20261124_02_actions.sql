-- SLance · 02 · Fungsi aksi (semua perubahan data lewat sini)
-- Setiap fungsi memeriksa: sudah masuk, peran, status verifikasi, kepemilikan, "dunia" (demo/asli),
-- dan transisi status yang sah. Pesan error berbahasa Indonesia dan aman ditampilkan ke pengguna.

create or replace function public._need_login()
returns public.profiles
language plpgsql stable security definer
set search_path = public, pg_temp
as $$
declare v public.profiles := public._me();
begin
  if v.id is null then
    raise exception 'Sesi berakhir. Silakan masuk kembali.' using errcode = '28000';
  end if;
  return v;
end;
$$;

-- ---------------------------------------------------------------- klien: posting & kelola
create or replace function public.create_project(p jsonb)
returns uuid
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  v_title text := btrim(coalesce(p ->> 'title', ''));
  v_desc text := btrim(coalesce(p ->> 'description', ''));
  v_deliv text[];
  v_skills text[];
  v_min integer;
  v_max integer;
  v_deadline date;
  v_id uuid;
begin
  if v.role <> 'klien' then raise exception 'Hanya akun klien yang dapat memasang project.'; end if;
  if char_length(v_title) < 10 then raise exception 'Judul minimal 10 karakter.'; end if;
  if char_length(v_title) > 120 then raise exception 'Judul maksimal 120 karakter.'; end if;
  if char_length(v_desc) < 40 then raise exception 'Deskripsi minimal 40 karakter.'; end if;
  if char_length(v_desc) > 1200 then raise exception 'Deskripsi maksimal 1200 karakter.'; end if;

  select coalesce(array_agg(btrim(x)) filter (where btrim(x) <> ''), '{}')
    into v_deliv from jsonb_array_elements_text(coalesce(p -> 'deliverables', '[]'::jsonb)) x;
  if cardinality(v_deliv) < 1 then raise exception 'Tulis minimal satu hasil yang diharapkan.'; end if;
  if cardinality(v_deliv) > 12 then raise exception 'Maksimal 12 hasil yang diharapkan.'; end if;

  select coalesce(array_agg(btrim(x)) filter (where btrim(x) <> ''), '{}')
    into v_skills from jsonb_array_elements_text(coalesce(p -> 'skills', '[]'::jsonb)) x;
  if cardinality(v_skills) > 12 then raise exception 'Maksimal 12 skill.'; end if;

  v_min := (p ->> 'budgetMin')::integer;
  v_max := (p ->> 'budgetMax')::integer;
  if v_min is null or v_max is null then raise exception 'Isi rentang budget.'; end if;
  if v_min < 50000 then raise exception 'Budget minimal Rp50.000.'; end if;
  if v_max < v_min then raise exception 'Budget maksimum tidak boleh lebih kecil dari minimum.'; end if;
  if v_max > 100000000 then raise exception 'Budget maksimum Rp100.000.000.'; end if;

  v_deadline := (p ->> 'deadline')::date;
  if v_deadline is null or v_deadline <= current_date then raise exception 'Tenggat harus di masa depan.'; end if;

  insert into public.projects (client_id, is_demo, title, category, description, deliverables, skills,
                               budget_min, budget_max, city, mode, deadline, duration_days, level)
  values (v.id, v.is_demo, v_title, p ->> 'category', v_desc, v_deliv, v_skills, v_min, v_max,
          coalesce(nullif(btrim(p ->> 'city'), ''), 'Semarang'), coalesce(p ->> 'mode', 'remote'),
          v_deadline, coalesce(nullif(p ->> 'durationDays', '')::integer, 7), coalesce(p ->> 'level', 'pemula'))
  returning id into v_id;
  return v_id;
end;
$$;

create or replace function public.hire_student(p_application uuid)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  a public.applications;
  pr public.projects;
begin
  select * into a from public.applications where id = p_application;
  if a.id is null then raise exception 'Lamaran tidak ditemukan.'; end if;
  select * into pr from public.projects where id = a.project_id for update;
  if pr.client_id <> v.id then raise exception 'Project ini bukan milikmu.'; end if;
  if pr.status <> 'open' then raise exception 'Project ini sudah tidak menerima pilihan mahasiswa.'; end if;
  if pr.moderation <> 'approved' then raise exception 'Project belum disetujui admin.'; end if;

  update public.applications set status = case when id = a.id then 'accepted' else 'rejected' end
   where project_id = pr.id;
  update public.projects
     set status = 'funding', hired_student_id = a.student_id, price = a.price, escrow = 'none'
   where id = pr.id;
  insert into public.milestones (project_id, title, position) values
    (pr.id, 'Kesepakatan & brief awal', 1),
    (pr.id, 'Draf pertama', 2),
    (pr.id, 'Revisi & finalisasi', 3);
end;
$$;

create or replace function public.fund_escrow(p_project uuid)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  pr public.projects;
begin
  select * into pr from public.projects where id = p_project for update;
  if pr.id is null or pr.client_id <> v.id then raise exception 'Project tidak ditemukan.'; end if;
  if v.verification <> 'approved' then
    raise exception 'Akunmu perlu diverifikasi admin sebelum bisa mendanai escrow.';
  end if;
  if pr.status <> 'funding' then raise exception 'Project ini tidak menunggu pendanaan.'; end if;
  -- Simulasi: belum ada payment gateway. Dana langsung berstatus "ditahan".
  update public.projects set escrow = 'held', status = 'in_progress' where id = pr.id;
end;
$$;

create or replace function public.request_revision(p_project uuid, p_note text)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  pr public.projects;
  v_note text := btrim(coalesce(p_note, ''));
begin
  select * into pr from public.projects where id = p_project for update;
  if pr.id is null or pr.client_id <> v.id then raise exception 'Project tidak ditemukan.'; end if;
  if pr.status <> 'review' then raise exception 'Revisi hanya bisa diminta saat hasil menunggu persetujuan.'; end if;
  if char_length(v_note) < 5 then raise exception 'Tuliskan catatan revisi agar mahasiswa paham yang perlu diperbaiki.'; end if;
  if char_length(v_note) > 500 then raise exception 'Catatan revisi maksimal 500 karakter.'; end if;
  update public.projects set status = 'in_progress', revision_note = v_note, submitted_at = null where id = pr.id;
  update public.milestones set done = false
   where id = (select id from public.milestones where project_id = pr.id order by position desc limit 1);
end;
$$;

create or replace function public.approve_project(p_project uuid, p_rating integer, p_text text)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  pr public.projects;
  v_text text := left(btrim(coalesce(p_text, '')), 400);
begin
  select * into pr from public.projects where id = p_project for update;
  if pr.id is null or pr.client_id <> v.id then raise exception 'Project tidak ditemukan.'; end if;
  if pr.status <> 'review' or pr.escrow <> 'held' then raise exception 'Project belum siap disetujui.'; end if;
  if p_rating is null or p_rating not between 1 and 5 then raise exception 'Rating harus 1 sampai 5.'; end if;
  update public.projects set status = 'completed', escrow = 'released', completed_at = now(), revision_note = null
   where id = pr.id;
  insert into public.reviews (project_id, student_id, reviewer_id, rating, body)
  values (pr.id, pr.hired_student_id, v.id, p_rating, coalesce(nullif(v_text, ''), 'Pekerjaan sesuai harapan.'));
end;
$$;

-- ---------------------------------------------------------------- mahasiswa
create or replace function public.apply_to_project(p_project uuid, p_message text, p_price integer)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  pr public.projects;
  v_msg text := btrim(coalesce(p_message, ''));
begin
  if v.role <> 'mahasiswa' then raise exception 'Hanya mahasiswa yang dapat melamar.'; end if;
  if v.verification <> 'approved' then raise exception 'Verifikasi akun diperlukan sebelum melamar.'; end if;
  select * into pr from public.projects where id = p_project;
  if pr.id is null or pr.is_demo <> v.is_demo or pr.moderation <> 'approved' then
    raise exception 'Project tidak ditemukan.';
  end if;
  if pr.status <> 'open' then raise exception 'Project ini sudah tidak menerima lamaran.'; end if;
  if char_length(v_msg) < 20 then raise exception 'Tulis pesan minimal 20 karakter agar klien mengenalmu.'; end if;
  if char_length(v_msg) > 500 then raise exception 'Pesan maksimal 500 karakter.'; end if;
  if p_price is null or p_price < 50000 then raise exception 'Tawaran minimal Rp50.000.'; end if;
  if p_price > 100000000 then raise exception 'Tawaran terlalu besar.'; end if;
  if exists (select 1 from public.applications where project_id = pr.id and student_id = v.id) then
    raise exception 'Kamu sudah melamar project ini.';
  end if;
  insert into public.applications (project_id, student_id, message, price) values (pr.id, v.id, v_msg, p_price);
end;
$$;

create or replace function public.withdraw_application(p_project uuid)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare v public.profiles := public._need_login();
begin
  delete from public.applications a
   using public.projects pr
   where a.project_id = pr.id and pr.id = p_project and pr.status = 'open'
     and a.student_id = v.id and a.status = 'pending';
end;
$$;

create or replace function public.toggle_milestone(p_milestone uuid)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  m public.milestones;
  pr public.projects;
begin
  select * into m from public.milestones where id = p_milestone;
  if m.id is null then raise exception 'Tahapan tidak ditemukan.'; end if;
  select * into pr from public.projects where id = m.project_id;
  if pr.hired_student_id is distinct from v.id then raise exception 'Kamu bukan mahasiswa project ini.'; end if;
  if pr.status <> 'in_progress' then raise exception 'Tahapan hanya bisa diubah saat project berjalan.'; end if;
  update public.milestones set done = not done where id = m.id;
end;
$$;

create or replace function public.submit_work(p_project uuid)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  pr public.projects;
begin
  select * into pr from public.projects where id = p_project for update;
  if pr.id is null or pr.hired_student_id is distinct from v.id then raise exception 'Project tidak ditemukan.'; end if;
  if pr.status <> 'in_progress' or pr.escrow <> 'held' then
    raise exception 'Hasil hanya bisa dikirim saat project berjalan dan escrow sudah didanai.';
  end if;
  update public.projects set status = 'review', submitted_at = now(), revision_note = null where id = pr.id;
  update public.milestones set done = true where project_id = pr.id;
end;
$$;

create or replace function public.request_withdrawal(p_amount integer)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  v_earned integer;
  v_paid integer;
begin
  if v.role <> 'mahasiswa' then raise exception 'Hanya mahasiswa yang dapat menarik saldo.'; end if;
  if v.verification <> 'approved' then raise exception 'Verifikasi akun diperlukan sebelum menarik saldo.'; end if;
  if p_amount is null or p_amount < 50000 then raise exception 'Penarikan minimal Rp50.000.'; end if;
  perform 1 from public.profiles where id = v.id for update;
  select coalesce(sum(public._student_net(price)), 0) into v_earned
    from public.projects where hired_student_id = v.id and escrow = 'released';
  select coalesce(sum(amount), 0) into v_paid from public.payouts where student_id = v.id;
  if p_amount > v_earned - v_paid then raise exception 'Jumlah melebihi saldo yang bisa ditarik.'; end if;
  insert into public.payouts (student_id, amount) values (v.id, p_amount);
end;
$$;

create or replace function public.set_ktm_path(p_path text)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare v public.profiles := public._need_login();
begin
  if v.role <> 'mahasiswa' then raise exception 'Hanya mahasiswa yang mengunggah KTM.'; end if;
  if p_path is null or p_path !~ ('^' || v.id::text || '/[A-Za-z0-9._-]{1,80}$') then
    raise exception 'Lokasi berkas KTM tidak valid.';
  end if;
  update public.student_profiles set ktm_path = p_path where user_id = v.id;
  if v.verification = 'rejected' then
    update public.profiles set verification = 'pending' where id = v.id;
  end if;
end;
$$;

-- ---------------------------------------------------------------- sengketa
create or replace function public.open_dispute(p_project uuid, p_reason text)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  pr public.projects;
  v_reason text := btrim(coalesce(p_reason, ''));
begin
  select * into pr from public.projects where id = p_project for update;
  if pr.id is null or (pr.client_id <> v.id and pr.hired_student_id is distinct from v.id) then
    raise exception 'Project tidak ditemukan.';
  end if;
  if pr.status not in ('in_progress', 'review') or pr.escrow <> 'held' then
    raise exception 'Sengketa hanya bisa diajukan saat dana masih ditahan di escrow.';
  end if;
  if char_length(v_reason) < 10 then raise exception 'Jelaskan masalahnya minimal 10 karakter.'; end if;
  if char_length(v_reason) > 600 then raise exception 'Penjelasan maksimal 600 karakter.'; end if;
  if exists (select 1 from public.disputes where project_id = pr.id and status = 'open') then
    raise exception 'Sudah ada sengketa yang sedang ditinjau untuk project ini.';
  end if;
  insert into public.disputes (project_id, opened_by, opened_role, reason)
  values (pr.id, v.id, case when v.id = pr.client_id then 'klien' else 'mahasiswa' end, v_reason);
end;
$$;

-- ---------------------------------------------------------------- profil
create or replace function public.update_student_profile(p jsonb)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  v_skills text[];
begin
  if v.role <> 'mahasiswa' then raise exception 'Bukan akun mahasiswa.'; end if;
  if char_length(btrim(coalesce(p ->> 'name', ''))) < 2 then raise exception 'Nama tidak boleh kosong.'; end if;
  select coalesce(array_agg(x), '{}') into v_skills
    from jsonb_array_elements_text(coalesce(p -> 'skills', '[]'::jsonb)) x
   where x in ('desain', 'web', 'konten', 'sosmed', 'data', 'bahasa', 'event');
  update public.profiles
     set full_name = btrim(p ->> 'name'), city = coalesce(nullif(btrim(p ->> 'city'), ''), city)
   where id = v.id;
  update public.student_profiles
     set campus = coalesce(nullif(btrim(p ->> 'campus'), ''), campus),
         major = coalesce(nullif(btrim(p ->> 'major'), ''), major),
         semester = least(14, greatest(1, coalesce(nullif(p ->> 'semester', '')::integer, semester))),
         bio = left(coalesce(p ->> 'bio', bio), 300),
         skills = v_skills
   where user_id = v.id;
end;
$$;

create or replace function public.update_client_profile(p jsonb)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare v public.profiles := public._need_login();
begin
  if v.role <> 'klien' then raise exception 'Bukan akun klien.'; end if;
  if char_length(btrim(coalesce(p ->> 'name', ''))) < 2 then raise exception 'Nama usaha tidak boleh kosong.'; end if;
  update public.profiles
     set phone = coalesce(nullif(btrim(p ->> 'whatsapp'), ''), phone), city = coalesce(nullif(btrim(p ->> 'city'), ''), city)
   where id = v.id;
  update public.client_profiles
     set business_name = btrim(p ->> 'name'),
         owner_name = coalesce(nullif(btrim(p ->> 'owner'), ''), owner_name),
         org_type = coalesce(nullif(btrim(p ->> 'type'), ''), org_type),
         about = left(coalesce(p ->> 'about', about), 300)
   where user_id = v.id;
end;
$$;

-- ---------------------------------------------------------------- admin
create or replace function public._need_admin()
returns public.profiles
language plpgsql stable security definer
set search_path = public, pg_temp
as $$
declare v public.profiles := public._need_login();
begin
  if v.role <> 'admin' then raise exception 'Hanya admin yang dapat melakukan ini.' using errcode = '42501'; end if;
  return v;
end;
$$;

create or replace function public.admin_set_verification(p_user uuid, p_status text)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_admin();
  t public.profiles;
begin
  if p_status not in ('approved', 'rejected') then raise exception 'Status tidak valid.'; end if;
  select * into t from public.profiles where id = p_user;
  if t.id is null or t.is_demo <> v.is_demo or t.role = 'admin' then raise exception 'Akun tidak ditemukan.'; end if;
  update public.profiles set verification = p_status where id = t.id;
end;
$$;

create or replace function public.admin_moderate_project(p_project uuid, p_status text)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_admin();
  pr public.projects;
begin
  if p_status not in ('approved', 'rejected') then raise exception 'Status tidak valid.'; end if;
  select * into pr from public.projects where id = p_project;
  if pr.id is null or pr.is_demo <> v.is_demo then raise exception 'Project tidak ditemukan.'; end if;
  if pr.status <> 'open' then raise exception 'Hanya project terbuka yang bisa dimoderasi.'; end if;
  update public.projects set moderation = p_status, flag_reason = case when p_status = 'approved' then null else flag_reason end
   where id = pr.id;
end;
$$;

create or replace function public.resolve_dispute(p_dispute uuid, p_resolution text)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_admin();
  d public.disputes;
  pr public.projects;
begin
  if p_resolution not in ('release', 'refund') then raise exception 'Keputusan tidak valid.'; end if;
  select * into d from public.disputes where id = p_dispute for update;
  if d.id is null then raise exception 'Sengketa tidak ditemukan.'; end if;
  select * into pr from public.projects where id = d.project_id for update;
  if pr.is_demo <> v.is_demo then raise exception 'Sengketa tidak ditemukan.'; end if;
  if d.status <> 'open' then raise exception 'Sengketa ini sudah diputuskan.'; end if;
  update public.disputes set status = 'resolved', resolution = p_resolution, resolved_at = now() where id = d.id;
  if p_resolution = 'release' then
    update public.projects set status = 'completed', escrow = 'released', completed_at = now() where id = pr.id;
  else
    update public.projects set status = 'cancelled', escrow = 'refunded' where id = pr.id;
  end if;
end;
$$;

-- ---------------------------------------------------------------- masukan penguji
create or replace function public.submit_feedback(p_category text, p_rating integer, p_message text, p_page text)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  v_msg text := btrim(coalesce(p_message, ''));
begin
  if p_category not in ('bug', 'saran', 'tampilan', 'lainnya') then raise exception 'Kategori tidak valid.'; end if;
  if char_length(v_msg) < 5 then raise exception 'Tulis masukan minimal 5 karakter.'; end if;
  if char_length(v_msg) > 1000 then raise exception 'Masukan maksimal 1000 karakter.'; end if;
  if p_rating is not null and p_rating not between 1 and 5 then raise exception 'Rating harus 1 sampai 5.'; end if;
  if (select count(*) from public.feedback where user_id = v.id and created_at > now() - interval '1 hour') >= 20 then
    raise exception 'Terlalu banyak masukan dalam waktu singkat. Coba lagi nanti.';
  end if;
  insert into public.feedback (user_id, role, is_demo, page, category, rating, message)
  values (v.id, v.role, v.is_demo, left(p_page, 200), p_category, p_rating, v_msg);
end;
$$;

-- ---------------------------------------------------------------- hak eksekusi
do $$
declare f text;
begin
  foreach f in array array[
    'create_project(jsonb)', 'hire_student(uuid)', 'fund_escrow(uuid)', 'request_revision(uuid,text)',
    'approve_project(uuid,integer,text)', 'apply_to_project(uuid,text,integer)', 'withdraw_application(uuid)',
    'toggle_milestone(uuid)', 'submit_work(uuid)', 'request_withdrawal(integer)', 'set_ktm_path(text)',
    'open_dispute(uuid,text)', 'update_student_profile(jsonb)', 'update_client_profile(jsonb)',
    'admin_set_verification(uuid,text)', 'admin_moderate_project(uuid,text)', 'resolve_dispute(uuid,text)',
    'submit_feedback(text,integer,text,text)'
  ] loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $$;
revoke all on function public._need_login() from public, anon, authenticated;
revoke all on function public._need_admin() from public, anon, authenticated;
