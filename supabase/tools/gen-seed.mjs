// Menghasilkan supabase/migrations/20261124_05_demo_seed.sql dari src/data/seed.js.
// Jalankan: node supabase/tools/gen-seed.mjs
import { writeFileSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

// seed.js memakai impor tanpa ekstensi (gaya Vite); salin sementara dengan pembantu tanggal disisipkan.
const dayOffsetSrc = `const dayOffset = (n) => { const d = new Date(); d.setDate(d.getDate() + n); const p = (x) => String(x).padStart(2, "0"); return d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate()); };`;
const seedSrc = readFileSync(new URL("../../src/data/seed.js", import.meta.url), "utf8")
  .replace(/import \{ dayOffset as d \} from "..\/lib\/format";/, dayOffsetSrc + "\nconst d = dayOffset;");
const tmp = join(tmpdir(), `slance-seed-${process.pid}.mjs`);
writeFileSync(tmp, seedSrc);
const { seedStudents, seedClients, seedProjects, seedDisputes, seedPayouts } = await import(pathToFileURL(tmp).href);

const q = (v) => (v === null || v === undefined ? "null" : `'${String(v).replace(/'/g, "''")}'`);
const arr = (a) => `array[${a.map(q).join(",")}]::text[]`;
const num = (n) => String(n);
const uid = (base, n) => `'5eed0000-0000-4000-8000-${String(base + Number(n)).padStart(12, "0")}'::uuid`;
const idNum = (s) => Number(String(s).replace(/\D/g, ""));
const S = (id) => uid(1000, idNum(id)), C = (id) => uid(2000, idNum(id)), P = (id) => uid(4000, idNum(id));
const AID = (id) => uid(5000, idNum(id)), DID = (id) => uid(6000, idNum(id)), POID = (id) => uid(7000, idNum(id));
const ADMIN = `'5eed0000-0000-4000-8000-000000003001'::uuid`;
const days = (dateStr) => Math.round((Date.parse(dateStr.length === 10 ? dateStr + "T12:00:00" : dateStr) - Date.now()) / 864e5);
const ts = (dateStr) => (dateStr ? `(now() + interval '${days(dateStr)} days')` : "null");
const date = (dateStr) => `(current_date + ${days(dateStr)})`;

const LOGIN_EMAIL = { s1: "mahasiswa@slance.test", c1: "klien@slance.test" };
const out = [];
const w = (s) => out.push(s);

w(`-- SLance · 05 · Akun uji & data contoh (DIHASILKAN oleh supabase/tools/gen-seed.mjs dari src/data/seed.js)
-- Semua data bertanda is_demo = true dan hanya terlihat oleh akun uji. Semua nama/bisnis di sini fiktif.

create or replace function public.seed_demo_data()
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $fn$
begin
  delete from public.feedback where is_demo;
  delete from public.payouts where student_id in (select id from public.profiles where is_demo);
  delete from public.projects where is_demo;
`);

for (const s of seedStudents) {
  const email = LOGIN_EMAIL[s.id] || s.email;
  w(`  insert into public.profiles (id, role, is_demo, full_name, email, city, verification, created_at)
    values (${S(s.id)}, 'mahasiswa', true, ${q(s.name)}, ${q(email)}, ${q(s.city)}, ${q(s.verification)}, ${ts(s.joinedAt)})
    on conflict (id) do update set full_name = excluded.full_name, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.student_profiles (user_id, username, campus, major, semester, bio, skills, ktm_path)
    values (${S(s.id)}, ${q(s.username)}, ${q(s.campus)}, ${q(s.major)}, ${s.semester}, ${q(s.bio)}, ${arr(s.skills)}, ${s.ktm ? q("demo/contoh-ktm.png") : "null"})
    on conflict (user_id) do update set username = excluded.username, campus = excluded.campus, major = excluded.major,
      semester = excluded.semester, bio = excluded.bio, skills = excluded.skills, ktm_path = excluded.ktm_path;`);
}
for (const c of seedClients) {
  const email = LOGIN_EMAIL[c.id] || c.email;
  w(`  insert into public.profiles (id, role, is_demo, full_name, email, phone, city, verification, created_at)
    values (${C(c.id)}, 'klien', true, ${q(c.owner)}, ${q(email)}, ${q(c.whatsapp)}, ${q(c.city)}, ${q(c.verification)}, ${ts(c.joinedAt)})
    on conflict (id) do update set full_name = excluded.full_name, phone = excluded.phone, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.client_profiles (user_id, business_name, owner_name, org_type, about)
    values (${C(c.id)}, ${q(c.name)}, ${q(c.owner)}, ${q(c.type)}, ${q(c.about)})
    on conflict (user_id) do update set business_name = excluded.business_name, owner_name = excluded.owner_name,
      org_type = excluded.org_type, about = excluded.about;`);
}

for (const p of seedProjects) {
  w(`  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values (${P(p.id)}, ${C(p.clientId)}, true, ${q(p.title)}, ${q(p.category)}, ${q(p.description)}, ${arr(p.deliverables)}, ${arr(p.skills || [])},
      ${p.budgetMin}, ${p.budgetMax}, ${q(p.city)}, ${q(p.mode)}, ${date(p.deadline)}, ${p.durationDays}, ${q(p.level)}, ${q(p.status)},
      ${q(p.moderation)}, ${q(p.flagReason || null)}, ${p.hiredStudentId ? S(p.hiredStudentId) : "null"}, ${p.price || 0}, ${q(p.escrow || "none")},
      ${ts(p.submittedAt)}, ${ts(p.completedAt)}, ${ts(p.createdAt)});`);
  for (const a of p.applicants || []) {
    w(`  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values (${AID(a.id)}, ${P(p.id)}, ${S(a.studentId)}, ${q(a.message)}, ${a.price}, ${q(a.status)}, ${ts(a.createdAt)});`);
  }
  (p.milestones || []).forEach((m, i) => {
    w(`  insert into public.milestones (project_id, title, position, done) values (${P(p.id)}, ${q(m.title)}, ${i + 1}, ${m.done ? "true" : "false"});`);
  });
  if (p.review) {
    w(`  insert into public.reviews (project_id, student_id, reviewer_id, rating, body, created_at)
    values (${P(p.id)}, ${S(p.hiredStudentId)}, ${C(p.clientId)}, ${p.review.rating}, ${q(p.review.text)}, ${ts(p.review.createdAt)});`);
  }
}
for (const d of seedDisputes) {
  const proj = seedProjects.find((x) => x.id === d.projectId);
  w(`  insert into public.disputes (id, project_id, opened_by, opened_role, reason, status, resolution, created_at)
    values (${DID(d.id)}, ${P(d.projectId)}, ${d.openedBy === "klien" ? C(proj.clientId) : S(proj.hiredStudentId)}, ${q(d.openedBy)}, ${q(d.reason)}, ${q(d.status)}, ${q(d.resolution)}, ${ts(d.createdAt)});`);
}
for (const po of seedPayouts) {
  w(`  insert into public.payouts (id, student_id, amount, created_at) values (${POID(po.id)}, ${S(po.studentId)}, ${po.amount}, ${ts(po.date)});`);
}
w(`end;
$fn$;

revoke all on function public.seed_demo_data() from public, anon, authenticated;

-- Tombol "Reset data uji": hanya admin uji yang boleh memanggil.
create or replace function public.reset_demo_data()
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare v public.profiles := public._need_admin();
begin
  if not v.is_demo then raise exception 'Reset hanya tersedia untuk akun uji.' using errcode = '42501'; end if;
  perform public.seed_demo_data();
end;
$$;
revoke all on function public.reset_demo_data() from public, anon;
grant execute on function public.reset_demo_data() to authenticated;

-- Tiga akun uji (kata sandi bersama; tanpa konfirmasi email). Profil dilengkapi oleh seed_demo_data().
do $$
declare
  r record;
  v_pw text := 'SLance#Uji2026';
begin
  for r in select * from (values
    (${S("s1")}, 'mahasiswa@slance.test', '{"role":"mahasiswa","full_name":"Nadia Safitri"}'::jsonb, '{"provider":"email","providers":["email"],"is_demo":true}'::jsonb),
    (${C("c1")}, 'klien@slance.test', '{"role":"klien","full_name":"Rina Wulandari"}'::jsonb, '{"provider":"email","providers":["email"],"is_demo":true}'::jsonb),
    (${ADMIN}, 'admin@slance.test', '{"full_name":"Admin SLance"}'::jsonb, '{"provider":"email","providers":["email"],"role":"admin","is_demo":true}'::jsonb)
  ) as t(id, email, meta, app) loop
    if not exists (select 1 from auth.users where id = r.id) then
      insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
                              raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                              confirmation_token, recovery_token, email_change_token_new, email_change)
      values ('00000000-0000-0000-0000-000000000000', r.id, 'authenticated', 'authenticated', r.email,
              extensions.crypt(v_pw, extensions.gen_salt('bf')), now(), r.app, r.meta, now(), now(), '', '', '', '');
      insert into auth.identities (id, user_id, provider_id, identity_data, provider, created_at, updated_at, last_sign_in_at)
      values (gen_random_uuid(), r.id, r.id::text, jsonb_build_object('sub', r.id::text, 'email', r.email, 'email_verified', true), 'email', now(), now(), now());
    end if;
  end loop;
end $$;

select public.seed_demo_data();
`);
writeFileSync(new URL("../migrations/20261124_05_demo_seed.sql", import.meta.url), out.join("\n"));
console.log("ok", out.join("\n").length, "bytes");
