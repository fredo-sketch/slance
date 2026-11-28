// Uji end-to-end: frontend asli di browser Chromium melawan server Supabase tiruan (Postgres + migrasi asli).
// Pakai: (1) node supabase/tests/harness/server.mjs  (2) VITE_SUPABASE_URL=http://127.0.0.1:54321 npx vite build --outDir dist-test
//        (3) npx vite preview --outDir dist-test --port 4173   (4) node e2e/run.mjs
import { createRequire } from "node:module";
const { chromium } = createRequire(import.meta.url)("playwright");
import assert from "node:assert/strict";

const BASE = process.env.BASE || "http://127.0.0.1:4173";
const PW = "SLance#Uji2026";
const browser = await chromium.launch();
const results = [];
const errors = [];

async function ctx(opts = {}) {
  const c = await browser.newContext({ viewport: { width: 1280, height: 800 }, ...opts });
  const page = await c.newPage();
  page.setDefaultTimeout(8000); globalThis.__page = page;
  page.on("pageerror", (e) => errors.push(`pageerror: ${e.message}`));
  page.on("console", (m) => { if (m.type() === "error" && !/favicon|Failed to load resource/.test(m.text())) errors.push(`console: ${m.text()}`); });
  return { c, page };
}
let shot = 0;
const step = async (name, fn) => {
  try { await fn(); results.push(["ok", name]); console.log("  ok  ", name); }
  catch (e) { try { await globalThis.__page?.screenshot({ path: `/tmp/fail-${++shot}.png` }); } catch {}
    results.push(["FAIL", name, e.message.split("\n")[0]]); console.log("  FAIL", name, "→", e.message.split("\n").slice(0, 4).join(" | ")); }
};
async function login(page, role) {
  await page.goto(`${BASE}/masuk/${role}`);
  await page.getByRole("button", { name: "Isi otomatis" }).click();
  await page.getByRole("button", { name: "Masuk", exact: true }).click();
  await page.waitForURL(`${BASE}/${role}`);
}
const logout = async (page) => { await page.getByRole("button", { name: "Keluar" }).first().click(); await page.waitForURL(`${BASE}/`); };

console.log("Login & guard");
{
  const { c, page } = await ctx();
  await step("hub menampilkan 3 pintu masuk", async () => {
    await page.goto(`${BASE}/masuk`);
    for (const t of ["Mahasiswa (freelancer)", "Klien (UMKM", "Admin SLance"]) await page.getByText(t).first().waitFor();
  });
  await step("kotak Akun uji + Isi otomatis mengisi form", async () => {
    await page.goto(`${BASE}/masuk/klien`);
    await page.getByText("Akun uji (data simulasi)").waitFor();
    await page.getByRole("button", { name: "Isi otomatis" }).click();
    assert.equal(await page.locator('input[type=email]').inputValue(), "klien@slance.test");
  });
  await step("kata sandi salah ditolak dengan pesan jelas", async () => {
    await page.locator('input[type=password]').fill("salah-salah");
    await page.getByRole("button", { name: "Masuk", exact: true }).click();
    await page.getByText("Email atau kata sandi salah.").waitFor();
  });
  await step("akun mahasiswa di pintu klien ditolak & sesi dibersihkan", async () => {
    await page.locator('input[type=email]').fill("mahasiswa@slance.test");
    await page.locator('input[type=password]').fill(PW);
    await page.getByRole("button", { name: "Masuk", exact: true }).click();
    await page.getByText(/bukan Klien/).waitFor();
    await page.goto(`${BASE}/mahasiswa`);
    await page.waitForURL(/\/masuk\/mahasiswa/);
  });
  await step("rute dashboard tanpa login diarahkan ke login peran", async () => {
    await page.goto(`${BASE}/admin/moderasi`);
    await page.waitForURL(/\/masuk\/admin/);
  });
  await c.close();
}

console.log("Siklus project lintas peran");
const title = `Desain katalog produk E2E ${Date.now() % 100000}`;
{
  const { c, page } = await ctx();
  await step("klien login & posting project", async () => {
    await login(page, "klien");
    await page.goto(`${BASE}/klien/posting`);
    await page.getByLabel(/Judul project/).fill(title);
    await page.getByLabel(/Deskripsi kebutuhan/).fill("Butuh katalog produk 8 halaman dengan tata letak bersih dan konsisten untuk dipakai di media sosial dan cetak.");
    await page.getByLabel(/Hasil yang diharapkan/).fill("Katalog 8 halaman\nFile sumber");
    const nums = page.locator('input[inputmode=numeric]');
    await nums.nth(0).fill("400000"); await nums.nth(1).fill("600000");
    await page.getByRole("button", { name: "Kirim project" }).click();
    await page.getByText(/Project dikirim/).waitFor();
  });
  await step("project baru berstatus menunggu tinjauan admin", async () => {
    await page.goto(`${BASE}/klien/project`);
    await page.getByText(title).first().waitFor();
  });
  await logout(page);

  await step("mahasiswa belum melihat project (belum disetujui)", async () => {
    await login(page, "mahasiswa");
    await page.goto(`${BASE}/mahasiswa/cari`);
    await page.getByText("Desain 12 template feed Instagram").first().waitFor();
    assert.equal(await page.getByText(title).count(), 0);
  });
  await logout(page);

  await step("admin uji menyetujui project di Moderasi", async () => {
    await login(page, "admin");
    await page.goto(`${BASE}/admin/moderasi`);
    const row = page.locator("article, li, div").filter({ hasText: title }).filter({ has: page.getByRole("button", { name: /Setujui/ }) }).last();
    await row.getByRole("button", { name: /Setujui/ }).first().click();
    await page.getByText(/Project disetujui/).waitFor();
  });
  await logout(page);

  await step("mahasiswa melamar project (harga + pesan)", async () => {
    await login(page, "mahasiswa");
    await page.goto(`${BASE}/mahasiswa/cari`);
    await page.locator("article, div").filter({ hasText: title }).filter({ has: page.getByRole("button", { name: "Lihat detail" }) }).last().getByRole("button", { name: "Lihat detail" }).click();
    await page.getByRole("button", { name: "Lamar project ini" }).click();
    await page.getByLabel(/Pesan untuk klien/).fill("Saya pernah membuat katalog serupa dan bisa mulai minggu ini juga.");
    await page.getByRole("button", { name: /Kirim lamaran/ }).click();
    await page.getByText(/Lamaran terkirim/).waitFor();
    await page.getByText("Kamu sudah melamar").waitFor();
  });
  await logout(page);

  await step("klien memilih mahasiswa, mendanai escrow", async () => {
    await login(page, "klien");
    await page.goto(`${BASE}/klien/project`);
    await page.getByText(title).first().click();
    await page.getByText("Nadia Safitri").first().waitFor();
    await page.getByRole("button", { name: /Pilih/ }).first().click();
    await page.getByRole("button", { name: "Ya, pilih" }).click();
    await page.getByText(/dipilih/).waitFor();
    await page.getByRole("button", { name: /Danai escrow/ }).click();
    await page.getByText(/ditahan di escrow/).waitFor();
  });
  await logout(page);

  await step("mahasiswa mengerjakan & mengirim hasil", async () => {
    await login(page, "mahasiswa");
    await page.goto(`${BASE}/mahasiswa/project`);
    await page.getByText(title).first().click();
    await page.getByRole("button", { name: /Kirim hasil/ }).click();
    await page.getByText(/Hasil dikirim/).waitFor();
  });
  await logout(page);

  await step("klien menyetujui & memberi ulasan → dana cair", async () => {
    await login(page, "klien");
    await page.goto(`${BASE}/klien/project`);
    await page.getByText(title).first().click();
    await page.getByRole("button", { name: /Setujui & cairkan/ }).first().click();
    await page.getByRole("button", { name: "Setujui & cairkan" }).last().click();
    await page.getByText(/Project selesai/).waitFor();
  });
  await logout(page);

  await step("mahasiswa melihat project selesai & portofolio publik", async () => {
    await login(page, "mahasiswa");
    const pf = await page.request.post("http://127.0.0.1:54321/rest/v1/rpc/get_public_portfolio", { data: { p_username: "nadia-safitri" } });
    const j = await pf.json();
    assert.ok(j.works.some((w) => w.title === title), "karya baru muncul di portofolio publik");
    await page.goto(`${BASE}/p/nadia-safitri`);
    await page.getByText(title).waitFor();
    assert.equal(await page.getByText("mahasiswa@slance.test").count(), 0);
  });
  await c.close();
}

console.log("Pendaftaran & masukan");
{
  const { c, page } = await ctx();
  const email = `uji${Date.now() % 100000}@mhs.unnes.ac.id`;
  await step("daftar mahasiswa dengan email non-.ac.id ditolak di form", async () => {
    await page.goto(`${BASE}/daftar`);
    await page.getByLabel(/Nama lengkap/).fill("Tester Baru");
    await page.getByLabel(/Email kampus/).fill("tester@gmail.com");
    await page.getByRole("button", { name: "Daftar", exact: true }).click();
    await page.getByText("Wajib memakai email kampus berakhiran .ac.id.").waitFor();
  });
  await step("daftar mahasiswa penuh (KTM terunggah) → dashboard, status pending", async () => {
    await page.getByLabel(/Email kampus/).fill(email);
    await page.getByLabel(/Kata sandi/).fill("rahasia-123");
    await page.locator("select").first().selectOption({ index: 1 });
    await page.getByLabel(/Program studi/).fill("Sistem Informasi");
    await page.locator('input[type=file]').setInputFiles({ name: "ktm.png", mimeType: "image/png", buffer: Buffer.from("89504e470d0a1a0a", "hex") });
    await page.getByRole("checkbox").check();
    await page.getByRole("button", { name: "Daftar", exact: true }).click();
    await page.waitForURL(/\/mahasiswa$/);
    await page.getByText(/verifikasi/i).first().waitFor();
  });
  await step("akun asli baru: banner verifikasi tampil & tidak melihat project dunia uji", async () => {
    await page.goto(`${BASE}/mahasiswa/cari`);
    await page.getByText("Akun menunggu verifikasi admin").waitFor();
    await page.getByText("Tidak ada project yang cocok").waitFor();
    assert.equal(await page.getByText("Desain 12 template feed Instagram").count(), 0);
  });
  await step("kirim masukan dari sidebar", async () => {
    await page.getByRole("button", { name: "Beri masukan" }).first().click();
    await page.getByLabel(/Ceritakan/).fill("Tombol filter di halaman cari agak sulit ditemukan di ponsel.");
    await page.getByRole("button", { name: "Kirim", exact: true }).click();
    await page.getByText(/Terima kasih/).waitFor();
  });
  await step("lupa kata sandi mengirim permintaan", async () => {
    await page.context().clearCookies();
    await page.evaluate(() => localStorage.clear());
    await page.goto(`${BASE}/lupa-sandi`);
    await page.getByLabel("Email").fill(email);
    await page.getByRole("button", { name: "Kirim tautan" }).click();
    await page.getByText("Cek emailmu").waitFor();
  });
  await c.close();
}

console.log("Admin: isolasi, KTM, masukan, reset");
{
  const { c, page } = await ctx();
  await step("admin uji tidak melihat akun/pendaftar asli", async () => {
    await login(page, "admin");
    await page.goto(`${BASE}/admin/verifikasi`);
    await page.getByText("Dewi Anggraini").first().waitFor();
    assert.equal(await page.getByText(/Tester Baru|uji\d+@mhs/).count(), 0);
    await page.goto(`${BASE}/admin/waitlist`);
    await page.getByText(/disembunyikan di akun uji/).waitFor();
  });
  await step("masukan penguji dari demo tidak bercampur dengan masukan akun asli", async () => {
    await page.goto(`${BASE}/admin/masukan`);
    assert.equal(await page.getByText("Tombol filter di halaman cari").count(), 0);
  });
  await step("reset data uji mengembalikan data contoh", async () => {
    page.once("dialog", (d) => d.accept());
    await page.getByRole("button", { name: /Reset data uji/ }).first().click();
    await page.getByText(/dikembalikan ke kondisi awal/).waitFor();
    await page.goto(`${BASE}/admin/moderasi`);
    assert.equal(await page.getByText(title).count(), 0);
  });
  await c.close();
}

console.log("Responsif (390px)");
{
  const { c, page } = await ctx({ viewport: { width: 390, height: 844 } });
  for (const [name, path] of [["landing", "/"], ["hub masuk", "/masuk"], ["login mahasiswa", "/masuk/mahasiswa"], ["daftar", "/daftar"], ["panduan uji", "/uji"]]) {
    await step(`tanpa scroll horizontal: ${name}`, async () => {
      await page.goto(`${BASE}${path}`);
      await page.waitForTimeout(250);
      const over = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
      assert.ok(over <= 1, `overflow ${over}px`);
    });
  }
  await step("dashboard mahasiswa mobile tanpa overflow", async () => {
    await login(page, "mahasiswa");
    await page.waitForTimeout(300);
    const over = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
    assert.ok(over <= 1, `overflow ${over}px`);
  });
  await c.close();
}

await browser.close();
const bad = results.filter((r) => r[0] === "FAIL");
console.log(`\n${results.length - bad.length}/${results.length} lolos`);
if (errors.length) console.log("Galat konsol/halaman:\n" + [...new Set(errors)].slice(0, 8).join("\n"));
process.exit(bad.length ? 1 : 0);
