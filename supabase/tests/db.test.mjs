// Uji skema: alur project end-to-end, isolasi dunia demo/asli, dan penguncian akses.
// Jalankan: node --test supabase/tests/
import test from "node:test";
import assert from "node:assert/strict";
import { openDb, asUser } from "./harness/db.mjs";

const db = await openDb();
const mk = async (email, meta, app = {}) => {
  const r = await db.query(
    `insert into auth.users (email, raw_user_meta_data, raw_app_meta_data) values ($1, $2, $3) returning id`,
    [email, JSON.stringify(meta), JSON.stringify(app)],
  );
  return r.rows[0].id;
};
const rpc = (uid, fn, ...args) =>
  asUser(db, uid, async () => {
    const ph = args.map((_, i) => `$${i + 1}`).join(",");
    const r = await db.query(`select public.${fn}(${ph}) as r`, args.map((a) => (a && typeof a === "object" && !Array.isArray(a) ? JSON.stringify(a) : a)));
    return r.rows[0].r;
  });
const fails = async (p, re) => { await assert.rejects(p, re); };
const future = new Date(Date.now() + 14 * 864e5).toISOString().slice(0, 10);
const proj = { title: "Desain logo untuk kedai kopi", description: "Butuh logo sederhana dan modern untuk kedai kopi kecil kami di Semarang, lengkap dengan variasi.", deliverables: ["Logo PNG", "File vektor"], skills: ["Figma"], budgetMin: 200000, budgetMax: 400000, category: "desain", city: "Semarang", mode: "remote", deadline: future, durationDays: 7, level: "pemula" };

const S = await mk("budi@mhs.unnes.ac.id", { role: "mahasiswa", full_name: "Budi Santoso", campus: "UNNES", major: "SI", semester: 5 });
const S2 = await mk("sari@mhs.undip.ac.id", { role: "mahasiswa", full_name: "Sari Dewi" });
const C = await mk("klien@toko.com", { role: "klien", full_name: "Rina", business_name: "Toko Rina", org_type: "UMKM" });
const A = await mk("admin@kampus.ac.id", { role: "mahasiswa", full_name: "Admin Asli" });
await db.query("select public.make_admin('admin@kampus.ac.id')");
const DS = await mk("ds@slance.test", { role: "mahasiswa", full_name: "Demo Mhs" }, { is_demo: true });
const DC = await mk("dc@slance.test", { role: "klien", full_name: "Demo Klien" }, { is_demo: true });
const DA = await mk("da@slance.test", { role: "admin", full_name: "Demo Admin" }, { role: "admin", is_demo: true });

test("pendaftaran: peran & email kampus dipaksa di server", async () => {
  await fails(mk("x@gmail.com", { role: "mahasiswa", full_name: "Xx Yy" }), /\.ac\.id/);
  await fails(mk("y@a.com", { role: "admin", full_name: "Yy Zz" }), /Peran/);
  await fails(mk("z@a.com", { role: "klien" }), /Nama/);
  const r = await db.query("select role from public.profiles where id=$1", [A]);
  assert.equal(r.rows[0].role, "admin");
});

test("tabel terkunci untuk anon & authenticated", async () => {
  for (const t of ["profiles", "projects", "applications", "waitlist", "payouts", "feedback"]) {
    await fails(asUser(db, S, () => db.query(`select * from public.${t}`)), /permission denied/);
    await fails(asUser(db, null, () => db.query(`select * from public.${t}`)), /permission denied/);
  }
  await fails(asUser(db, S, () => db.query(`update public.profiles set verification='approved'`)), /permission denied/);
  await fails(asUser(db, null, () => db.query(`select public.get_snapshot()`)), /permission denied/);
  await fails(asUser(db, S, () => db.query(`select public.make_admin('budi@mhs.unnes.ac.id')`)), /permission denied/);
  await fails(asUser(db, S, () => db.query(`select public._me()`)), /permission denied/);
});

test("alur penuh: posting → moderasi → lamar → tunjuk → danai → kirim → revisi → setujui → tarik", async () => {
  await rpc(A, "admin_set_verification", S, "approved");
  await rpc(A, "admin_set_verification", C, "approved");
  await fails(rpc(S, "create_project", proj), /klien/);
  const pid = await rpc(C, "create_project", proj);
  // belum disetujui → tidak terlihat mahasiswa
  let snap = await rpc(S, "get_snapshot");
  assert.equal(snap.projects.length, 0);
  await fails(rpc(S, "apply_to_project", pid, "Halo, saya tertarik mengerjakan ini", 300000), /tidak|belum/i);
  await rpc(A, "admin_moderate_project", pid, "approved");
  snap = await rpc(S, "get_snapshot");
  assert.equal(snap.projects.length, 1);
  assert.equal(snap.projects[0].applicants.length, 0);
  await rpc(S, "apply_to_project", pid, "Saya bisa mengerjakan ini dengan rapi dan tepat waktu", 300000);
  await fails(rpc(S, "apply_to_project", pid, "Melamar lagi dengan pesan yang cukup panjang", 300000), /sudah/i);
  // mahasiswa lain tidak melihat lamaran Budi, tapi hitungan terlihat
  await rpc(A, "admin_set_verification", S2, "approved");
  snap = await rpc(S2, "get_snapshot");
  assert.equal(snap.projects[0].applicantCount, 1);
  assert.equal(snap.projects[0].applicants.length, 0);
  assert.equal(snap.me.email, "sari@mhs.undip.ac.id");
  snap = await rpc(C, "get_snapshot");
  const app = snap.projects[0].applicants[0];
  assert.equal(app.price, 300000);
  assert.equal(snap.students.find((s) => s.id === S).email, undefined, "email mahasiswa tersembunyi sebelum ditunjuk");
  await fails(rpc(S, "hire_student", app.id), /bukan milikmu/);
  await rpc(C, "hire_student", app.id);
  await fails(rpc(S, "toggle_milestone", snap.projects[0].id), /./); // bukan milestone valid
  await fails(rpc(C, "approve_project", pid, 5, "bagus"), /./); // belum dikirim
  await rpc(C, "fund_escrow", pid);
  snap = await rpc(S, "get_snapshot");
  const p = snap.projects[0];
  assert.equal(p.status, "in_progress"); assert.equal(p.escrow, "held"); assert.equal(p.price, 300000);
  assert.equal(p.milestones.length, 3);
  for (const m of p.milestones) await rpc(S, "toggle_milestone", m.id);
  await rpc(S, "submit_work", pid);
  await rpc(C, "request_revision", pid, "Mohon ganti warna utama");
  snap = await rpc(S, "get_snapshot");
  assert.equal(snap.projects[0].status, "in_progress");
  assert.equal(snap.projects[0].revisionNote, "Mohon ganti warna utama");
  for (const m of snap.projects[0].milestones.filter((m) => !m.done)) await rpc(S, "toggle_milestone", m.id);
  await rpc(S, "submit_work", pid);
  await fails(rpc(S2, "request_withdrawal", 100000), /saldo/i);
  await rpc(C, "approve_project", pid, 5, "Hasil rapi dan cepat");
  snap = await rpc(S, "get_snapshot");
  assert.equal(snap.projects[0].status, "completed"); assert.equal(snap.projects[0].escrow, "released");
  assert.equal(snap.reputation[S].completed, 1); assert.equal(Number(snap.reputation[S].rating), 5);
  // saldo = 300000 - 5% = 285000
  await fails(rpc(S, "request_withdrawal", 285001), /saldo/i);
  await rpc(S, "request_withdrawal", 200000);
  snap = await rpc(S, "get_snapshot");
  assert.equal(snap.payouts[0].amount, 200000);
  const pf = await rpc(null, "get_public_portfolio", snap.me.username);
  assert.equal(pf.works.length, 1); assert.equal(pf.email, undefined);
});

test("isolasi dunia: akun uji tidak melihat data asli dan sebaliknya", async () => {
  await rpc(A, "admin_set_verification", DC, "approved").then(() => assert.fail(), () => {});
  await rpc(DA, "admin_set_verification", DC, "approved");
  await rpc(DA, "admin_set_verification", DS, "approved");
  const dpid = await rpc(DC, "create_project", proj);
  await rpc(DA, "admin_moderate_project", dpid, "approved");
  const real = await rpc(A, "get_snapshot");
  assert.ok(real.projects.every((p) => p.id !== dpid));
  assert.ok(real.students.every((s) => s.id !== DS));
  const demo = await rpc(DA, "get_snapshot");
  assert.ok(demo.projects.some((p) => p.id === dpid));
  const realIds = new Set((await rpc(A, "get_snapshot")).projects.map((p) => p.id));
  assert.ok(demo.projects.every((p) => !realIds.has(p.id)));
  assert.ok(demo.students.every((s) => s.id !== S));
  assert.deepEqual(demo.waitlist, []);
  const ds = await rpc(DS, "get_snapshot");
  assert.ok(ds.projects.some((p) => p.id === dpid));
  await fails(rpc(S, "apply_to_project", dpid, "xxxxxxxxxxxxxxxxxxxxxxxxxx", 300000), /./);
  await fails(rpc(DS, "apply_to_project", (await rpc(A, "get_snapshot")).projects[0].id, "x", 300000), /./);
});

test("admin asli melihat waitlist; non-admin tidak", async () => {
  await db.query(`select public.join_waitlist('mahasiswa','Tes Waitlist','tes@x.com',null,null,null,null)`).catch(() => {});
  const real = await rpc(A, "get_snapshot");
  assert.ok(Array.isArray(real.waitlist));
  const c = await rpc(C, "get_snapshot");
  assert.deepEqual(c.waitlist, []);
  await fails(rpc(C, "admin_set_verification", S, "rejected"), /admin/i);
});

test("sengketa & pembatalan", async () => {
  const pid = await rpc(C, "create_project", { ...proj, title: "Video promo produk terbaru" });
  await rpc(C, "cancel_project", pid);
  await fails(rpc(C, "cancel_project", pid), /./);
  const snap = await rpc(C, "get_snapshot");
  assert.equal(snap.projects.find((p) => p.id === pid).status, "cancelled");
});

test("storage KTM: hanya pemilik & admin sedunia", async () => {
  const ins = (uid, path) => asUser(db, uid, () => db.query(`insert into storage.objects (bucket_id, name, owner) values ('ktm', $1, $2)`, [path, uid]));
  await ins(S, `${S}/ktm.png`);
  await fails(ins(S, `${S2}/ktm.png`), /row-level security/);
  const sel = (uid, path) => asUser(db, uid, async () => (await db.query(`select 1 from storage.objects where name=$1`, [path])).rows.length);
  assert.equal(await sel(S, `${S}/ktm.png`), 1);
  assert.equal(await sel(S2, `${S}/ktm.png`), 0);
  assert.equal(await sel(A, `${S}/ktm.png`), 1);
  assert.equal(await sel(DA, `${S}/ktm.png`), 0);
});

test("data contoh & akun uji: 3 akun login, reset hanya oleh admin uji", async () => {
  const ids = { s: "5eed0000-0000-4000-8000-000000001001", c: "5eed0000-0000-4000-8000-000000002001", a: "5eed0000-0000-4000-8000-000000003001" };
  const st = await rpc(ids.s, "get_snapshot");
  assert.equal(st.me.name, "Nadia Safitri"); assert.equal(st.me.verification, "approved");
  assert.ok(st.projects.length >= 8);
  const ad = await rpc(ids.a, "get_snapshot");
  assert.equal(ad.role, "admin"); assert.equal(ad.isDemo, true);
  assert.ok(ad.projects.length >= 15);
  // ubah lalu reset
  await rpc(ids.a, "admin_set_verification", ids.s, "rejected");
  await fails(rpc(ids.s, "reset_demo_data"), /admin/i);
  await fails(rpc(A, "reset_demo_data"), /akun uji/i);
  await rpc(ids.a, "reset_demo_data");
  assert.equal((await rpc(ids.s, "get_snapshot")).me.verification, "approved");
  // saldo contoh konsisten: bisa tarik sesuai saldo
  const bal = (await rpc(ids.s, "get_snapshot"));
  assert.ok(bal.payouts.length === 1);
});
