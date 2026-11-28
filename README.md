# SLance — Student Freelance

> **Skill jadi karya, karya jadi cuan.**

SLance adalah platform freelance khusus mahasiswa yang mempertemukan talenta kampus dengan UMKM, startup, dan komunitas. Dibuat untuk proyek mata kuliah Bisnis Digital (Kelompok 5) sekaligus sebagai alat validasi pasar dengan pelanggan nyata.

Instagram: [@slance.id](https://www.instagram.com/slance.id/)

## Fitur

Satu aplikasi, tiga tampilan berdasarkan peran:

| Peran | Yang bisa dilakukan |
| --- | --- |
| **Publik** | Landing page, hasil validasi survei, tim, FAQ, **waitlist dengan nomor antrian** (tersimpan di Supabase), daftar & masuk |
| **Mahasiswa (freelancer)** | Cari project dengan filter (kategori, kota, mode kerja, level, honor), rekomendasi project, melamar dengan tawaran harga, ruang kerja project (milestone, kirim hasil, revisi), **Skill Badge** Bronze/Silver/Gold, **portofolio otomatis**, penghasilan & penarikan, panduan pemula |
| **Klien (UMKM/startup/komunitas)** | Posting project, bandingkan pelamar (badge, rating, tawaran), pilih mahasiswa, danai **Safe Escrow**, setujui/minta revisi, beri ulasan, riwayat pembayaran |
| **Admin** | Statistik platform, verifikasi akun (email kampus + KTM), moderasi project, escrow & sengketa, waitlist, hasil survei |

Komisi platform: klien membayar biaya layanan 5% di atas harga project, mahasiswa dipotong 5% dari honor (ubah di `src/config.js`).

## Status

**Tahap uji coba pengguna (user testing).**

- Akun, data project, lamaran, escrow (simulasi), sengketa, penarikan, masukan, dan waitlist tersimpan di **Supabase** (Auth + Postgres + Storage). Semua aturan bisnis dan izin diperiksa di server (fungsi `SECURITY DEFINER`), bukan di browser.
- Tiga pintu masuk terpisah: `/masuk/mahasiswa`, `/masuk/klien`, `/masuk/admin`.
- **Akun uji bersama** (data simulasi, terpisah dari data pengguna asli): `mahasiswa@slance.test`, `klien@slance.test`, `admin@slance.test`, kata sandi `SLance#Uji2026`. Admin uji punya tombol *Reset data uji*.
- Escrow & penarikan: **simulasi**, belum ada payment gateway.
- Halaman `/privasi` dan `/ketentuan` masih **draf**, belum ditinjau ahli hukum.

## Tech stack

React 19 · Vite · Tailwind CSS 4 · React Router · Supabase · lucide-react. Deploy ke Vercel.

## Menjalankan lokal

```bash
npm install
cp .env.example .env   # opsional; nilai bawaan sudah menunjuk ke project Supabase SLance
npm run dev            # http://localhost:5173
npm run build          # build produksi ke folder dist/
```

## Deploy ke Vercel

1. Buka [vercel.com/new](https://vercel.com/new) dan impor repo `fredo-sketch/slance`.
2. Framework otomatis terdeteksi sebagai **Vite** (build `npm run build`, output `dist`). `vercel.json` sudah menangani routing halaman.
3. (Opsional) isi *Environment Variables*: `VITE_SUPABASE_URL` dan `VITE_SUPABASE_ANON_KEY` (publishable key). Jika dikosongkan, aplikasi memakai nilai bawaan.
4. Deploy. Alamat bawaan Vercel (`*.vercel.app`) sudah cukup untuk tahap ini.

## Database (Supabase)

Migrasi ada di `supabase/migrations/` (jalankan berurutan):

| Berkas | Isi |
| --- | --- |
| `..._01_core_schema.sql` | Tabel, trigger pendaftaran, RLS aktif tanpa policy |
| `..._02_actions.sql` | Fungsi aksi (posting, lamar, escrow, sengketa, dll.) |
| `..._03_snapshot.sql` | `get_snapshot` per peran dan portofolio publik |
| `..._04_storage_and_admin.sql` | Bucket KTM privat, `cancel_project`, `make_admin` |
| `..._05_demo_seed.sql` | Data contoh, 3 akun uji, `reset_demo_data` (dibuat oleh `supabase/tools/gen-seed.mjs`) |

Semua tabel dikunci (RLS tanpa policy); aplikasi hanya memanggil fungsi RPC. Data uji dan data asli dipisahkan lewat kolom `is_demo`.

### Pengaturan di dashboard Supabase

1. Authentication, Providers, Email: matikan **Confirm email** selama masa uji.
2. Authentication, URL Configuration: isi Site URL dan Redirect URL dengan domain situs (termasuk `/atur-sandi`).
3. Authentication: set minimal panjang password 8.
4. Daftar akun biasa lewat aplikasi, lalu di SQL Editor jalankan `select public.make_admin('email-anda');` untuk membuat admin asli.

SMTP bawaan Supabase sangat terbatas, sehingga email reset sandi bisa tertunda jika banyak dicoba.

## Pengujian

```bash
npm install
node --test supabase/tests/db.test.mjs   # tes database (Postgres lokal PGlite + migrasi asli)

# E2E browser (butuh Playwright terpasang global dan Chromium)
PORT=54321 node supabase/tests/harness/server.mjs &   # Supabase tiruan
VITE_SUPABASE_URL=http://127.0.0.1:54321 VITE_SUPABASE_ANON_KEY=test-anon-key npx vite build --outDir dist-test
npx vite preview --outDir dist-test --port 4173 &
node e2e/run.mjs
```

Mulai ulang server tiruan sebelum tiap run E2E agar databasenya segar.

## Menambahkan foto tim

Ganti nama anggota di `src/config.js` (bagian `team`), lalu taruh foto persegi di `public/team/<slug>.jpg` sesuai `slug` masing-masing. Jika foto belum ada, otomatis tampil inisial.

## Struktur

```
public/logo/        Logo SVG (ikon, wordmark, wordmark + tagline)
logo/               Logo asli
src/config.js       Brand, komisi, kategori, kampus, tim, FAQ
src/data/           Data contoh (sumber seed) dan hasil survei
src/store/          Lapisan data Supabase (sesi, snapshot, aksi)
src/pages/          Landing, auth, dan dashboard (student / client / admin)
supabase/migrations Skema database
supabase/tests      Tes database dan server Supabase tiruan
e2e/                Uji end-to-end browser
```

## Data survei

`src/data/survey.js` dihitung dari berkas CSV hasil Google Form (20 responden valid, sebagian besar mahasiswa UNNES Sistem Informasi). Angka ini indikasi awal, bukan sampel representatif.
