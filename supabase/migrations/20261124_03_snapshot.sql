-- SLance · 03 · Snapshot baca (satu panggilan, dibatasi per peran & per "dunia") + portofolio publik
-- Aplikasi tidak pernah membaca tabel langsung. get_snapshot() mengembalikan hanya data yang
-- boleh dilihat pemanggil:
--   mahasiswa : project terbuka (disetujui) di duniannya, lamaran & project miliknya
--   klien     : project miliknya beserta pelamar, mahasiswa yang melamar/ditunjuk
--   admin     : seluruh data di duniannya; waitlist hanya untuk admin asli (bukan admin uji)

create or replace function public._iso(t timestamptz)
returns text language sql immutable as $$ select to_char(t at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"') $$;

create or replace function public._student_json(p_id uuid, p_private boolean)
returns jsonb
language sql stable security definer
set search_path = public, pg_temp
as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'id', pr.id, 'username', sp.username, 'name', pr.full_name,
    'email', case when p_private then pr.email end,
    'whatsapp', case when p_private then pr.phone end,
    'campus', sp.campus, 'major', sp.major, 'semester', sp.semester, 'city', pr.city,
    'bio', sp.bio, 'skills', to_jsonb(sp.skills), 'verification', pr.verification,
    'ktm', sp.ktm_path is not null, 'joinedAt', public._iso(pr.created_at)))
  from public.profiles pr join public.student_profiles sp on sp.user_id = pr.id
  where pr.id = p_id
$$;

create or replace function public._client_json(p_id uuid, p_private boolean)
returns jsonb
language sql stable security definer
set search_path = public, pg_temp
as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'id', pr.id, 'name', cp.business_name, 'owner', cp.owner_name, 'type', cp.org_type, 'city', pr.city,
    'email', case when p_private then pr.email end,
    'whatsapp', case when p_private then pr.phone end,
    'about', cp.about, 'verification', pr.verification, 'joinedAt', public._iso(pr.created_at)))
  from public.profiles pr join public.client_profiles cp on cp.user_id = pr.id
  where pr.id = p_id
$$;

-- reputasi per mahasiswa: jumlah project selesai per kategori + rating rata-rata
create or replace function public._reputation(p_ids uuid[])
returns jsonb
language sql stable security definer
set search_path = public, pg_temp
as $$
  select coalesce(jsonb_object_agg(s.id, jsonb_build_object(
           'completed', coalesce(r.completed, 0),
           'rating', r.rating,
           'reviews', coalesce(r.reviews, 0),
           'byCategory', coalesce(r.by_cat, '{}'::jsonb))), '{}'::jsonb)
  from unnest(p_ids) as s(id)
  left join lateral (
    select count(*) as completed,
           round(avg(rv.rating)::numeric, 2) as rating,
           count(rv.project_id) as reviews,
           (select coalesce(jsonb_object_agg(c.category, c.n), '{}'::jsonb)
              from (select p2.category, count(*) as n from public.projects p2
                     where p2.hired_student_id = s.id and p2.status = 'completed' group by p2.category) c) as by_cat
      from public.projects p
      left join public.reviews rv on rv.project_id = p.id
     where p.hired_student_id = s.id and p.status = 'completed'
  ) r on true
$$;

create or replace function public._project_json(p public.projects, v public.profiles)
returns jsonb
language sql stable security definer
set search_path = public, pg_temp
as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'id', p.id, 'clientId', p.client_id, 'title', p.title, 'category', p.category,
    'description', p.description, 'deliverables', to_jsonb(p.deliverables), 'skills', to_jsonb(p.skills),
    'budgetMin', p.budget_min, 'budgetMax', p.budget_max, 'city', p.city, 'mode', p.mode,
    'deadline', p.deadline, 'durationDays', p.duration_days, 'level', p.level,
    'status', p.status, 'moderation', p.moderation, 'flagReason', p.flag_reason,
    'hiredStudentId', p.hired_student_id, 'price', p.price, 'escrow', p.escrow,
    'revisionNote', p.revision_note, 'submittedAt', public._iso(p.submitted_at),
    'completedAt', public._iso(p.completed_at), 'createdAt', public._iso(p.created_at),
    'applicantCount', p.applicant_count,
    'applicants', coalesce((
      select jsonb_agg(jsonb_build_object('id', a.id, 'studentId', a.student_id, 'message', a.message,
                                          'price', a.price, 'status', a.status, 'createdAt', public._iso(a.created_at))
                       order by a.created_at)
        from public.applications a
       where a.project_id = p.id
         and (v.role = 'admin' or p.client_id = v.id or a.student_id = v.id)), '[]'::jsonb),
    'milestones', case
      when v.role = 'admin' or p.client_id = v.id or p.hired_student_id = v.id then coalesce((
        select jsonb_agg(jsonb_build_object('id', m.id, 'title', m.title, 'done', m.done) order by m.position)
          from public.milestones m where m.project_id = p.id), '[]'::jsonb)
      else '[]'::jsonb end,
    'review', (select jsonb_build_object('rating', rv.rating, 'text', rv.body, 'createdAt', public._iso(rv.created_at))
                 from public.reviews rv where rv.project_id = p.id),
    'disputeId', (select d.id from public.disputes d where d.project_id = p.id and d.status = 'open')
  ))
$$;

create or replace function public.get_snapshot()
returns jsonb
language plpgsql stable security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  v_vis uuid[];
  v_projects jsonb;
  v_student_ids uuid[];
  v_client_ids uuid[];
  v_students jsonb;
  v_clients jsonb;
  v_disputes jsonb;
  v_payouts jsonb;
  v_waitlist jsonb := '[]'::jsonb;
  v_feedback jsonb := '[]'::jsonb;
  v_me jsonb;
begin
  -- project yang boleh dilihat
  if v.role = 'admin' then
    select coalesce(array_agg(id), '{}') into v_vis from public.projects where is_demo = v.is_demo;
  elsif v.role = 'klien' then
    select coalesce(array_agg(id), '{}') into v_vis from public.projects where client_id = v.id;
  else
    select coalesce(array_agg(p.id), '{}') into v_vis from public.projects p
     where p.is_demo = v.is_demo
       and ((p.status = 'open' and p.moderation = 'approved')
            or p.hired_student_id = v.id
            or exists (select 1 from public.applications a where a.project_id = p.id and a.student_id = v.id));
  end if;

  select coalesce(jsonb_agg(public._project_json(p, v) order by p.created_at desc), '[]'::jsonb)
    into v_projects from public.projects p where p.id = any(v_vis);

  -- siapa saja yang perlu dikenali
  select coalesce(array_agg(distinct x), '{}') into v_student_ids from (
    select hired_student_id x from public.projects p where p.id = any(v_vis) and hired_student_id is not null
    union select a.student_id from public.applications a where a.project_id = any(v_vis)
             and (v.role <> 'mahasiswa' or a.student_id = v.id)
    union select v.id where v.role = 'mahasiswa'
    union select id from public.profiles where v.role = 'admin' and role = 'mahasiswa' and is_demo = v.is_demo
  ) q where x is not null;

  select coalesce(array_agg(distinct x), '{}') into v_client_ids from (
    select p.client_id x from public.projects p where p.id = any(v_vis)
    union select v.id where v.role = 'klien'
    union select id from public.profiles where v.role = 'admin' and role = 'klien' and is_demo = v.is_demo
  ) q where x is not null;

  select coalesce(jsonb_agg(public._student_json(s, (
           v.role = 'admin' or s = v.id
           or exists (select 1 from public.projects p
                       where p.client_id = v.id and p.hired_student_id = s and p.status in ('in_progress', 'review', 'completed'))
         )) order by s), '[]'::jsonb)
    into v_students from unnest(v_student_ids) s;

  select coalesce(jsonb_agg(public._client_json(c, (
           v.role = 'admin' or c = v.id
           or exists (select 1 from public.projects p
                       where p.client_id = c and p.hired_student_id = v.id and p.status in ('in_progress', 'review', 'completed'))
         )) order by c), '[]'::jsonb)
    into v_clients from unnest(v_client_ids) c;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', d.id, 'projectId', d.project_id, 'openedBy', d.opened_role, 'reason', d.reason,
           'status', d.status, 'resolution', d.resolution, 'createdAt', public._iso(d.created_at))
         order by d.created_at desc), '[]'::jsonb)
    into v_disputes
    from public.disputes d where d.project_id = any(v_vis);

  select coalesce(jsonb_agg(jsonb_build_object('id', po.id, 'studentId', po.student_id, 'amount', po.amount,
                                               'date', public._iso(po.created_at)) order by po.created_at desc), '[]'::jsonb)
    into v_payouts
    from public.payouts po
   where (v.role = 'mahasiswa' and po.student_id = v.id)
      or (v.role = 'admin' and exists (select 1 from public.profiles x where x.id = po.student_id and x.is_demo = v.is_demo));

  if v.role = 'admin' then
    -- waitlist nyata hanya untuk admin asli; admin uji tidak boleh melihat data pendaftar sungguhan
    if not v.is_demo then
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', w.id, 'name', w.full_name, 'role', w.role, 'origin', coalesce(w.campus, w.business_name, ''), 'email', w.email, 'whatsapp', w.whatsapp,
               'createdAt', public._iso(w.created_at)) order by w.created_at desc), '[]'::jsonb)
        into v_waitlist from public.waitlist w;
    end if;
    select coalesce(jsonb_agg(jsonb_build_object(
             'id', f.id, 'role', f.role, 'page', f.page, 'category', f.category, 'rating', f.rating,
             'message', f.message, 'createdAt', public._iso(f.created_at),
             'author', (select pr.full_name from public.profiles pr where pr.id = f.user_id))
           order by f.created_at desc), '[]'::jsonb)
      into v_feedback from public.feedback f where f.is_demo = v.is_demo;
  end if;

  v_me := case v.role
    when 'mahasiswa' then public._student_json(v.id, true)
    when 'klien' then public._client_json(v.id, true)
    else jsonb_build_object('id', v.id, 'name', v.full_name, 'email', v.email, 'verification', v.verification)
  end;

  return jsonb_build_object(
    'role', v.role, 'isDemo', v.is_demo, 'fees', public.platform_fees(),
    'me', v_me, 'students', v_students, 'clients', v_clients, 'projects', v_projects,
    'disputes', v_disputes, 'payouts', v_payouts,
    'reputation', public._reputation(v_student_ids),
    'waitlist', v_waitlist, 'feedback', v_feedback);
end;
$$;

-- ---------------------------------------------------------------- portofolio publik (tanpa login)
-- Hanya mahasiswa terverifikasi; tanpa email/telepon.
create or replace function public.get_public_portfolio(p_username text)
returns jsonb
language sql stable security definer
set search_path = public, pg_temp
as $$
  select jsonb_build_object(
    'name', pr.full_name, 'username', sp.username, 'campus', sp.campus, 'major', sp.major,
    'semester', sp.semester, 'city', pr.city, 'bio', sp.bio, 'skills', to_jsonb(sp.skills),
    'reputation', public._reputation(array[pr.id]) -> pr.id::text,
    'works', coalesce((
      select jsonb_agg(jsonb_build_object('title', p.title, 'category', p.category,
                                          'rating', rv.rating, 'text', rv.body,
                                          'completedAt', public._iso(p.completed_at))
                       order by p.completed_at desc)
        from public.projects p left join public.reviews rv on rv.project_id = p.id
       where p.hired_student_id = pr.id and p.status = 'completed'), '[]'::jsonb))
  from public.profiles pr join public.student_profiles sp on sp.user_id = pr.id
  where sp.username = lower(btrim(p_username)) and pr.verification = 'approved'
$$;

-- ---------------------------------------------------------------- hak eksekusi
revoke all on function public._iso(timestamptz) from public, anon, authenticated;
revoke all on function public._student_json(uuid, boolean) from public, anon, authenticated;
revoke all on function public._client_json(uuid, boolean) from public, anon, authenticated;
revoke all on function public._reputation(uuid[]) from public, anon, authenticated;
revoke all on function public._project_json(public.projects, public.profiles) from public, anon, authenticated;
revoke all on function public.get_snapshot() from public, anon;
grant execute on function public.get_snapshot() to authenticated;
revoke all on function public.get_public_portfolio(text) from public;
grant execute on function public.get_public_portfolio(text) to anon, authenticated;
