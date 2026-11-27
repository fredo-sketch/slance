-- SLance · 05 · Akun uji & data contoh (DIHASILKAN oleh supabase/tools/gen-seed.mjs dari src/data/seed.js)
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

  insert into public.profiles (id, role, is_demo, full_name, email, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000001001'::uuid, 'mahasiswa', true, 'Nadia Safitri', 'mahasiswa@slance.test', 'Semarang', 'approved', (now() + interval '-120 days'))
    on conflict (id) do update set full_name = excluded.full_name, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.student_profiles (user_id, username, campus, major, semester, bio, skills, ktm_path)
    values ('5eed0000-0000-4000-8000-000000001001'::uuid, 'nadia-safitri', 'Universitas Negeri Semarang (UNNES)', 'Sistem Informasi', 5, 'Mahasiswa Sistem Informasi yang suka merancang antarmuka dan membangun website untuk UMKM. Terbiasa bekerja dengan deadline kuliah dan klien sekaligus.', array['web','desain']::text[], 'demo/contoh-ktm.png')
    on conflict (user_id) do update set username = excluded.username, campus = excluded.campus, major = excluded.major,
      semester = excluded.semester, bio = excluded.bio, skills = excluded.skills, ktm_path = excluded.ktm_path;
  insert into public.profiles (id, role, is_demo, full_name, email, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000001002'::uuid, 'mahasiswa', true, 'Raka Pratama', 'raka.pratama@mhs.undip.ac.id', 'Semarang', 'approved', (now() + interval '-100 days'))
    on conflict (id) do update set full_name = excluded.full_name, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.student_profiles (user_id, username, campus, major, semester, bio, skills, ktm_path)
    values ('5eed0000-0000-4000-8000-000000001002'::uuid, 'raka-pratama', 'Universitas Diponegoro (Undip)', 'Ilmu Komunikasi', 6, 'Fokus di copywriting dan strategi konten media sosial untuk brand lokal.', array['konten','sosmed']::text[], 'demo/contoh-ktm.png')
    on conflict (user_id) do update set username = excluded.username, campus = excluded.campus, major = excluded.major,
      semester = excluded.semester, bio = excluded.bio, skills = excluded.skills, ktm_path = excluded.ktm_path;
  insert into public.profiles (id, role, is_demo, full_name, email, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000001003'::uuid, 'mahasiswa', true, 'Salsa Amelia', 'salsa.amelia@students.dinus.ac.id', 'Semarang', 'approved', (now() + interval '-95 days'))
    on conflict (id) do update set full_name = excluded.full_name, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.student_profiles (user_id, username, campus, major, semester, bio, skills, ktm_path)
    values ('5eed0000-0000-4000-8000-000000001003'::uuid, 'salsa-amelia', 'Universitas Dian Nuswantoro (Udinus)', 'Desain Komunikasi Visual', 7, 'Ilustrator dan desainer kemasan. Suka identitas visual yang hangat dan mudah diingat.', array['desain','sosmed']::text[], 'demo/contoh-ktm.png')
    on conflict (user_id) do update set username = excluded.username, campus = excluded.campus, major = excluded.major,
      semester = excluded.semester, bio = excluded.bio, skills = excluded.skills, ktm_path = excluded.ktm_path;
  insert into public.profiles (id, role, is_demo, full_name, email, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000001004'::uuid, 'mahasiswa', true, 'Bagas Wicaksono', 'bagas.w@mhs.unnes.ac.id', 'Ungaran', 'approved', (now() + interval '-80 days'))
    on conflict (id) do update set full_name = excluded.full_name, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.student_profiles (user_id, username, campus, major, semester, bio, skills, ktm_path)
    values ('5eed0000-0000-4000-8000-000000001004'::uuid, 'bagas-wicaksono', 'Universitas Negeri Semarang (UNNES)', 'Teknik Informatika', 4, 'Pengembang web React dan Laravel. Senang membangun fitur kecil yang langsung dipakai.', array['web','data']::text[], 'demo/contoh-ktm.png')
    on conflict (user_id) do update set username = excluded.username, campus = excluded.campus, major = excluded.major,
      semester = excluded.semester, bio = excluded.bio, skills = excluded.skills, ktm_path = excluded.ktm_path;
  insert into public.profiles (id, role, is_demo, full_name, email, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000001005'::uuid, 'mahasiswa', true, 'Citra Lestari', 'citra.lestari@mhs.undip.ac.id', 'Semarang', 'approved', (now() + interval '-70 days'))
    on conflict (id) do update set full_name = excluded.full_name, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.student_profiles (user_id, username, campus, major, semester, bio, skills, ktm_path)
    values ('5eed0000-0000-4000-8000-000000001005'::uuid, 'citra-lestari', 'Universitas Diponegoro (Undip)', 'Statistika', 7, 'Analisis data dan riset pasar: dari kuesioner sampai laporan yang mudah dipahami pemilik usaha.', array['data','bahasa']::text[], 'demo/contoh-ktm.png')
    on conflict (user_id) do update set username = excluded.username, campus = excluded.campus, major = excluded.major,
      semester = excluded.semester, bio = excluded.bio, skills = excluded.skills, ktm_path = excluded.ktm_path;
  insert into public.profiles (id, role, is_demo, full_name, email, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000001006'::uuid, 'mahasiswa', true, 'Farhan Alamsyah', 'farhan.a@walisongo.ac.id', 'Semarang', 'approved', (now() + interval '-60 days'))
    on conflict (id) do update set full_name = excluded.full_name, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.student_profiles (user_id, username, campus, major, semester, bio, skills, ktm_path)
    values ('5eed0000-0000-4000-8000-000000001006'::uuid, 'farhan-alamsyah', 'UIN Walisongo Semarang', 'Sastra Inggris', 5, 'Penerjemah Indonesia–Inggris dan proofreader. Pernah jadi MC dan panitia beberapa acara kampus.', array['bahasa','event']::text[], 'demo/contoh-ktm.png')
    on conflict (user_id) do update set username = excluded.username, campus = excluded.campus, major = excluded.major,
      semester = excluded.semester, bio = excluded.bio, skills = excluded.skills, ktm_path = excluded.ktm_path;
  insert into public.profiles (id, role, is_demo, full_name, email, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000001007'::uuid, 'mahasiswa', true, 'Dewi Anggraini', 'dewi.anggraini@mhs.unnes.ac.id', 'Semarang', 'pending', (now() + interval '-2 days'))
    on conflict (id) do update set full_name = excluded.full_name, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.student_profiles (user_id, username, campus, major, semester, bio, skills, ktm_path)
    values ('5eed0000-0000-4000-8000-000000001007'::uuid, 'dewi-anggraini', 'Universitas Negeri Semarang (UNNES)', 'Manajemen', 3, 'Baru mulai freelance. Tertarik di digital marketing dan pengelolaan komunitas.', array['sosmed','event']::text[], 'demo/contoh-ktm.png')
    on conflict (user_id) do update set username = excluded.username, campus = excluded.campus, major = excluded.major,
      semester = excluded.semester, bio = excluded.bio, skills = excluded.skills, ktm_path = excluded.ktm_path;
  insert into public.profiles (id, role, is_demo, full_name, email, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000001008'::uuid, 'mahasiswa', true, 'Ilham Maulana', 'ilham.maulana@gmail.com', 'Kendal', 'pending', (now() + interval '-1 days'))
    on conflict (id) do update set full_name = excluded.full_name, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.student_profiles (user_id, username, campus, major, semester, bio, skills, ktm_path)
    values ('5eed0000-0000-4000-8000-000000001008'::uuid, 'ilham-maulana', 'Kampus lainnya', 'Desain Grafis', 2, 'Belajar desain otomotif dan poster.', array['desain']::text[], null)
    on conflict (user_id) do update set username = excluded.username, campus = excluded.campus, major = excluded.major,
      semester = excluded.semester, bio = excluded.bio, skills = excluded.skills, ktm_path = excluded.ktm_path;
  insert into public.profiles (id, role, is_demo, full_name, email, phone, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000002001'::uuid, 'klien', true, 'Rina Wulandari', 'klien@slance.test', '081234567801', 'Semarang', 'approved', (now() + interval '-110 days'))
    on conflict (id) do update set full_name = excluded.full_name, phone = excluded.phone, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.client_profiles (user_id, business_name, owner_name, org_type, about)
    values ('5eed0000-0000-4000-8000-000000002001'::uuid, 'Kopi Senja Semarang', 'Rina Wulandari', 'UMKM · Kafe', 'Kafe kopi susu lokal dengan dua gerai di Semarang. Sedang memperkuat kehadiran digital.')
    on conflict (user_id) do update set business_name = excluded.business_name, owner_name = excluded.owner_name,
      org_type = excluded.org_type, about = excluded.about;
  insert into public.profiles (id, role, is_demo, full_name, email, phone, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000002002'::uuid, 'klien', true, 'Hendra Gunawan', 'cs@batiklasem.demo', '081234567802', 'Kendal', 'approved', (now() + interval '-90 days'))
    on conflict (id) do update set full_name = excluded.full_name, phone = excluded.phone, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.client_profiles (user_id, business_name, owner_name, org_type, about)
    values ('5eed0000-0000-4000-8000-000000002002'::uuid, 'Batik Lasem Nusantara', 'Hendra Gunawan', 'UMKM · Fesyen', 'Produsen batik tulis Lasem yang mulai menjual ke pasar internasional.')
    on conflict (user_id) do update set business_name = excluded.business_name, owner_name = excluded.owner_name,
      org_type = excluded.org_type, about = excluded.about;
  insert into public.profiles (id, role, is_demo, full_name, email, phone, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000002003'::uuid, 'klien', true, 'Budi S.', 'tokomurahjaya@mail.demo', '081234567803', 'Semarang', 'pending', (now() + interval '-1 days'))
    on conflict (id) do update set full_name = excluded.full_name, phone = excluded.phone, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.client_profiles (user_id, business_name, owner_name, org_type, about)
    values ('5eed0000-0000-4000-8000-000000002003'::uuid, 'Toko Elektronik Murah Jaya', 'Budi S.', 'UMKM · Ritel', '')
    on conflict (user_id) do update set business_name = excluded.business_name, owner_name = excluded.owner_name,
      org_type = excluded.org_type, about = excluded.about;
  insert into public.profiles (id, role, is_demo, full_name, email, phone, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000002004'::uuid, 'klien', true, 'Fajar Nugroho', 'team@agrilink.demo', '081234567804', 'Semarang', 'approved', (now() + interval '-75 days'))
    on conflict (id) do update set full_name = excluded.full_name, phone = excluded.phone, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.client_profiles (user_id, business_name, owner_name, org_type, about)
    values ('5eed0000-0000-4000-8000-000000002004'::uuid, 'AgriLink Startup', 'Fajar Nugroho', 'Startup tahap awal', 'Startup yang menghubungkan petani sayur dengan restoran lokal.')
    on conflict (user_id) do update set business_name = excluded.business_name, owner_name = excluded.owner_name,
      org_type = excluded.org_type, about = excluded.about;
  insert into public.profiles (id, role, is_demo, full_name, email, phone, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000002005'::uuid, 'klien', true, 'Maya Sari', 'info@pedulipesisir.demo', '081234567805', 'Demak', 'approved', (now() + interval '-60 days'))
    on conflict (id) do update set full_name = excluded.full_name, phone = excluded.phone, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.client_profiles (user_id, business_name, owner_name, org_type, about)
    values ('5eed0000-0000-4000-8000-000000002005'::uuid, 'Gerakan Peduli Pesisir', 'Maya Sari', 'Komunitas', 'Komunitas relawan yang rutin menggelar bersih pantai dan edukasi lingkungan.')
    on conflict (user_id) do update set business_name = excluded.business_name, owner_name = excluded.owner_name,
      org_type = excluded.org_type, about = excluded.about;
  insert into public.profiles (id, role, is_demo, full_name, email, phone, city, verification, created_at)
    values ('5eed0000-0000-4000-8000-000000002006'::uuid, 'klien', true, 'Siti Aminah', 'kilat.laundry@mail.demo', '081234567806', 'Semarang', 'approved', (now() + interval '-50 days'))
    on conflict (id) do update set full_name = excluded.full_name, phone = excluded.phone, city = excluded.city, verification = excluded.verification, created_at = excluded.created_at;
  insert into public.client_profiles (user_id, business_name, owner_name, org_type, about)
    values ('5eed0000-0000-4000-8000-000000002006'::uuid, 'Laundry Kilat Ngaliyan', 'Siti Aminah', 'UMKM · Jasa', 'Laundry kiloan dekat kampus dengan layanan antar-jemput.')
    on conflict (user_id) do update set business_name = excluded.business_name, owner_name = excluded.owner_name,
      org_type = excluded.org_type, about = excluded.about;
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004001'::uuid, '5eed0000-0000-4000-8000-000000002001'::uuid, true, 'Desain 12 template feed Instagram untuk Kopi Senja', 'desain', 'Kami butuh satu set 12 template feed Instagram (promo, menu baru, quote, testimoni) dengan nuansa hangat dan konsisten. File akhir dalam format Canva atau Figma agar bisa kami edit sendiri.', array['12 template feed 1080x1350','File editable (Canva/Figma)','Panduan warna & font singkat']::text[], array['Canva','Figma','Branding']::text[],
      400000, 600000, 'Semarang', 'remote', (current_date + 12), 10, 'pemula', 'open',
      'approved', null, null, 0, 'none',
      null, null, (now() + interval '-3 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005001'::uuid, '5eed0000-0000-4000-8000-000000004001'::uuid, '5eed0000-0000-4000-8000-000000001003'::uuid, 'Saya biasa mengerjakan identitas visual F&B. Bisa mulai minggu ini.', 550000, 'pending', (now() + interval '-2 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005002'::uuid, '5eed0000-0000-4000-8000-000000004001'::uuid, '5eed0000-0000-4000-8000-000000001008'::uuid, 'Saya mau coba, sedang membangun portofolio.', 300000, 'pending', (now() + interval '-1 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004002'::uuid, '5eed0000-0000-4000-8000-000000002002'::uuid, true, 'Landing page katalog koleksi batik (React / Tailwind)', 'web', 'Halaman katalog satu halaman yang menampilkan 20 produk batik unggulan dengan tombol pesan via WhatsApp, responsif di ponsel, dan memuat cepat.', array['Landing page responsif','Integrasi tombol WhatsApp','Deploy ke Vercel/Netlify']::text[], array['React','Tailwind CSS','Responsive']::text[],
      800000, 1500000, 'Kendal', 'remote', (current_date + 21), 14, 'menengah', 'open',
      'approved', null, null, 0, 'none',
      null, null, (now() + interval '-5 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005003'::uuid, '5eed0000-0000-4000-8000-000000004002'::uuid, '5eed0000-0000-4000-8000-000000001001'::uuid, 'Pengalaman saya membuat landing page UMKM dan dashboard. Portofolio ada di profil.', 1200000, 'pending', (now() + interval '-4 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005004'::uuid, '5eed0000-0000-4000-8000-000000004002'::uuid, '5eed0000-0000-4000-8000-000000001004'::uuid, 'Saya biasa pakai React + Tailwind, siap revisi 2 kali.', 1000000, 'pending', (now() + interval '-3 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004003'::uuid, '5eed0000-0000-4000-8000-000000002006'::uuid, true, 'Admin Instagram & TikTok 1 bulan (3 konten/minggu)', 'sosmed', 'Mengelola akun Instagram dan TikTok laundry: membuat jadwal konten, caption, posting, serta membalas komentar. Materi foto/video disediakan atau diambil bersama.', array['Kalender konten 1 bulan','12 postingan terjadwal','Laporan performa akhir bulan']::text[], array['Content planning','Caption','Canva']::text[],
      500000, 800000, 'Semarang', 'hybrid', (current_date + 9), 30, 'pemula', 'open',
      'approved', null, null, 0, 'none',
      null, null, (now() + interval '-2 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005005'::uuid, '5eed0000-0000-4000-8000-000000004003'::uuid, '5eed0000-0000-4000-8000-000000001002'::uuid, 'Saya sudah mengelola 2 akun brand lokal. Bisa mulai pekan depan.', 700000, 'pending', (now() + interval '-1 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004004'::uuid, '5eed0000-0000-4000-8000-000000002004'::uuid, true, 'Riset kompetitor & survei 30 calon pelanggan restoran', 'data', 'Kami ingin memahami harga, fitur, dan kelemahan 5 kompetitor serta menjaring masukan 30 pemilik restoran. Output berupa laporan ringkas dan rekap data.', array['Matriks 5 kompetitor','Rekap jawaban 30 responden (xlsx)','Laporan ringkas 8–10 slide']::text[], array['Riset pasar','Excel','Presentasi']::text[],
      600000, 900000, 'Semarang', 'remote', (current_date + 18), 14, 'pemula', 'open',
      'approved', null, null, 0, 'none',
      null, null, (now() + interval '-4 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004005'::uuid, '5eed0000-0000-4000-8000-000000002002'::uuid, true, 'Terjemahan katalog produk Indonesia ke Inggris (20 halaman)', 'bahasa', 'Menerjemahkan katalog batik beserta deskripsi bahan dan perawatan. Gaya bahasa profesional namun hangat, istilah batik tetap dipertahankan dengan penjelasan singkat.', array['Dokumen terjemahan (docx)','Daftar istilah batik','1x revisi']::text[], array['Penerjemahan ID–EN','Proofreading']::text[],
      350000, 500000, 'Kendal', 'remote', (current_date + 10), 7, 'pemula', 'open',
      'approved', null, null, 0, 'none',
      null, null, (now() + interval '-6 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005006'::uuid, '5eed0000-0000-4000-8000-000000004005'::uuid, '5eed0000-0000-4000-8000-000000001006'::uuid, 'Saya mahasiswa Sastra Inggris dan terbiasa menerjemahkan dokumen produk.', 450000, 'pending', (now() + interval '-5 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004006'::uuid, '5eed0000-0000-4000-8000-000000002005'::uuid, true, 'Panitia lapangan Festival Pesisir (2 hari)', 'event', 'Membutuhkan 6 panitia untuk registrasi peserta, pengarahan lokasi, dan dokumentasi ringan pada festival bersih pantai. Konsumsi dan transport lokal ditanggung.', array['Hadir 2 hari penuh','Mengelola meja registrasi','Dokumentasi foto kegiatan']::text[], array['Komunikasi','Registrasi','Dokumentasi']::text[],
      300000, 400000, 'Demak', 'onsite', (current_date + 26), 2, 'pemula', 'open',
      'approved', null, null, 0, 'none',
      null, null, (now() + interval '-1 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004007'::uuid, '5eed0000-0000-4000-8000-000000002001'::uuid, true, 'Copywriting: 10 caption + 3 artikel blog tentang kopi', 'konten', 'Menulis 10 caption Instagram dan 3 artikel blog (600–800 kata) tentang edukasi kopi susu dan cerita di balik gerai kami. Gaya santai dan relevan untuk anak muda.', array['10 caption','3 artikel 600–800 kata','Ide judul & kata kunci SEO dasar']::text[], array['Copywriting','SEO dasar']::text[],
      300000, 500000, 'Semarang', 'remote', (current_date + 14), 10, 'pemula', 'open',
      'approved', null, null, 0, 'none',
      null, null, (now() + interval '-2 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005007'::uuid, '5eed0000-0000-4000-8000-000000004007'::uuid, '5eed0000-0000-4000-8000-000000001002'::uuid, 'Saya suka menulis tentang F&B. Contoh tulisan bisa saya kirim.', 400000, 'pending', (now() + interval '-1 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004008'::uuid, '5eed0000-0000-4000-8000-000000002006'::uuid, true, 'Redesain logo dan stiker kemasan laundry', 'desain', 'Logo saat ini kurang terbaca. Butuh logo baru yang modern dan stiker kemasan untuk plastik laundry serta hanger tag.', array['Logo (PNG & vektor)','Desain stiker kemasan','Mini brand guideline']::text[], array['Logo','Ilustrator','Kemasan']::text[],
      700000, 1200000, 'Semarang', 'remote', (current_date + 20), 14, 'menengah', 'open',
      'approved', null, null, 0, 'none',
      null, null, (now() + interval '-7 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005008'::uuid, '5eed0000-0000-4000-8000-000000004008'::uuid, '5eed0000-0000-4000-8000-000000001003'::uuid, 'Saya bisa mengerjakan paket logo dan kemasan sekaligus.', 950000, 'pending', (now() + interval '-6 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005009'::uuid, '5eed0000-0000-4000-8000-000000004008'::uuid, '5eed0000-0000-4000-8000-000000001001'::uuid, 'Saya bisa bantu riset visual dan eksplorasi 3 konsep logo.', 850000, 'pending', (now() + interval '-5 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004009'::uuid, '5eed0000-0000-4000-8000-000000002004'::uuid, true, 'Website company profile AgriLink', 'web', 'Website company profile 5 halaman (Beranda, Tentang, Layanan, Mitra, Kontak) dengan CMS sederhana untuk memperbarui berita.', array['5 halaman responsif','Form kontak tersambung email','Panduan memperbarui konten']::text[], array['React','Supabase','UI Design']::text[],
      1000000, 1500000, 'Semarang', 'remote', (current_date + 11), 21, 'menengah', 'in_progress',
      'approved', null, '5eed0000-0000-4000-8000-000000001001'::uuid, 1200000, 'held',
      null, null, (now() + interval '-16 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005010'::uuid, '5eed0000-0000-4000-8000-000000004009'::uuid, '5eed0000-0000-4000-8000-000000001001'::uuid, 'Saya siap mengerjakan bertahap per halaman.', 1200000, 'accepted', (now() + interval '-14 days'));
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004009'::uuid, 'Wireframe & desain disetujui', 1, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004009'::uuid, 'Halaman Beranda & Tentang', 2, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004009'::uuid, 'Halaman Layanan, Mitra, Kontak', 3, false);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004009'::uuid, 'Uji coba & serah terima', 4, false);
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004010'::uuid, '5eed0000-0000-4000-8000-000000002001'::uuid, true, 'Konten TikTok 8 video promosi menu baru', 'sosmed', 'Membuat 8 video pendek (15–30 detik) untuk TikTok dan Reels dengan hook kuat. Bahan video direkam bersama barista.', array['8 video final 9:16','Naskah singkat per video','Musik bebas hak cipta']::text[], array['CapCut','Video pendek','Storytelling']::text[],
      600000, 900000, 'Semarang', 'hybrid', (current_date + 6), 14, 'menengah', 'in_progress',
      'approved', null, '5eed0000-0000-4000-8000-000000001002'::uuid, 800000, 'held',
      null, null, (now() + interval '-13 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005011'::uuid, '5eed0000-0000-4000-8000-000000004010'::uuid, '5eed0000-0000-4000-8000-000000001002'::uuid, 'Saya sudah terbiasa membuat konten video pendek.', 800000, 'accepted', (now() + interval '-12 days'));
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004010'::uuid, 'Konsep & naskah', 1, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004010'::uuid, 'Pengambilan video', 2, false);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004010'::uuid, 'Penyuntingan 8 video', 3, false);
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004011'::uuid, '5eed0000-0000-4000-8000-000000002001'::uuid, true, 'Desain menu digital (QR) 2 gerai', 'desain', 'Menu digital yang bisa diakses lewat QR code di meja, mudah dibaca di ponsel, dan konsisten dengan identitas Kopi Senja.', array['Desain menu 2 gerai','QR code siap cetak','File sumber']::text[], array['Figma','UI Design','Print']::text[],
      500000, 700000, 'Semarang', 'remote', (current_date + 3), 10, 'pemula', 'review',
      'approved', null, '5eed0000-0000-4000-8000-000000001001'::uuid, 600000, 'held',
      (now() + interval '-1 days'), null, (now() + interval '-12 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005012'::uuid, '5eed0000-0000-4000-8000-000000004011'::uuid, '5eed0000-0000-4000-8000-000000001001'::uuid, 'Saya bisa selesaikan dalam 10 hari.', 600000, 'accepted', (now() + interval '-11 days'));
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004011'::uuid, 'Konsep & moodboard', 1, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004011'::uuid, 'Desain menu', 2, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004011'::uuid, 'Revisi & finalisasi', 3, true);
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004012'::uuid, '5eed0000-0000-4000-8000-000000002001'::uuid, true, 'Poster promo Grand Opening gerai kedua', 'desain', 'Poster promo ukuran A3 dan versi Instagram Story untuk pembukaan gerai kedua.', array['Poster A3','Versi Story 9:16','File sumber']::text[], array['Poster','Canva']::text[],
      300000, 400000, 'Semarang', 'remote', (current_date + -40), 5, 'pemula', 'completed',
      'approved', null, '5eed0000-0000-4000-8000-000000001001'::uuid, 350000, 'released',
      null, (now() + interval '-41 days'), (now() + interval '-52 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005013'::uuid, '5eed0000-0000-4000-8000-000000004012'::uuid, '5eed0000-0000-4000-8000-000000001001'::uuid, 'Siap mengerjakan.', 350000, 'accepted', (now() + interval '-50 days'));
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004012'::uuid, 'Konsep', 1, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004012'::uuid, 'Desain', 2, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004012'::uuid, 'Final', 3, true);
  insert into public.reviews (project_id, student_id, reviewer_id, rating, body, created_at)
    values ('5eed0000-0000-4000-8000-000000004012'::uuid, '5eed0000-0000-4000-8000-000000001001'::uuid, '5eed0000-0000-4000-8000-000000002001'::uuid, 5, 'Hasilnya rapi dan cepat. Komunikasinya enak, revisinya juga sigap.', (now() + interval '-41 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004013'::uuid, '5eed0000-0000-4000-8000-000000002004'::uuid, true, 'Dashboard laporan penjualan mingguan', 'web', 'Mengubah rekap penjualan di Excel menjadi dashboard web sederhana dengan grafik dan filter periode.', array['Dashboard web','Impor data CSV','Dokumentasi singkat']::text[], array['React','Chart','CSV']::text[],
      800000, 1000000, 'Semarang', 'remote', (current_date + -28), 14, 'menengah', 'completed',
      'approved', null, '5eed0000-0000-4000-8000-000000001001'::uuid, 900000, 'released',
      null, (now() + interval '-29 days'), (now() + interval '-48 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005014'::uuid, '5eed0000-0000-4000-8000-000000004013'::uuid, '5eed0000-0000-4000-8000-000000001001'::uuid, 'Saya pernah membuat dashboard serupa.', 900000, 'accepted', (now() + interval '-46 days'));
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004013'::uuid, 'Desain dashboard', 1, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004013'::uuid, 'Implementasi', 2, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004013'::uuid, 'Uji & serah terima', 3, true);
  insert into public.reviews (project_id, student_id, reviewer_id, rating, body, created_at)
    values ('5eed0000-0000-4000-8000-000000004013'::uuid, '5eed0000-0000-4000-8000-000000001001'::uuid, '5eed0000-0000-4000-8000-000000002004'::uuid, 4, 'Sesuai kebutuhan. Fitur filter sangat membantu tim kami.', (now() + interval '-29 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004014'::uuid, '5eed0000-0000-4000-8000-000000002001'::uuid, true, 'Paket foto produk menu & logo ringan', 'desain', 'Penyuntingan 30 foto produk dan pembuatan watermark logo untuk dipakai di media sosial.', array['30 foto disunting','Watermark logo']::text[], array['Photoshop','Lightroom']::text[],
      250000, 350000, 'Semarang', 'remote', (current_date + -60), 5, 'pemula', 'completed',
      'approved', null, '5eed0000-0000-4000-8000-000000001003'::uuid, 300000, 'released',
      null, (now() + interval '-61 days'), (now() + interval '-72 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005015'::uuid, '5eed0000-0000-4000-8000-000000004014'::uuid, '5eed0000-0000-4000-8000-000000001003'::uuid, 'Siap.', 300000, 'accepted', (now() + interval '-70 days'));
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004014'::uuid, 'Seleksi foto', 1, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004014'::uuid, 'Penyuntingan', 2, true);
  insert into public.reviews (project_id, student_id, reviewer_id, rating, body, created_at)
    values ('5eed0000-0000-4000-8000-000000004014'::uuid, '5eed0000-0000-4000-8000-000000001003'::uuid, '5eed0000-0000-4000-8000-000000002001'::uuid, 5, 'Warna fotonya jadi jauh lebih hidup.', (now() + interval '-61 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004015'::uuid, '5eed0000-0000-4000-8000-000000002002'::uuid, true, 'Rekap & analisis penjualan batik 2 tahun', 'data', 'Membersihkan data penjualan dan membuat analisis produk terlaris per musim.', array['Dataset bersih','Laporan analisis']::text[], array['Excel','Analisis data']::text[],
      500000, 700000, 'Kendal', 'remote', (current_date + -35), 10, 'menengah', 'completed',
      'approved', null, '5eed0000-0000-4000-8000-000000001005'::uuid, 600000, 'released',
      null, (now() + interval '-36 days'), (now() + interval '-50 days'));
  insert into public.applications (id, project_id, student_id, message, price, status, created_at)
    values ('5eed0000-0000-4000-8000-000000005016'::uuid, '5eed0000-0000-4000-8000-000000004015'::uuid, '5eed0000-0000-4000-8000-000000001005'::uuid, 'Siap dikerjakan.', 600000, 'accepted', (now() + interval '-48 days'));
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004015'::uuid, 'Pembersihan data', 1, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004015'::uuid, 'Analisis', 2, true);
  insert into public.milestones (project_id, title, position, done) values ('5eed0000-0000-4000-8000-000000004015'::uuid, 'Laporan', 3, true);
  insert into public.reviews (project_id, student_id, reviewer_id, rating, body, created_at)
    values ('5eed0000-0000-4000-8000-000000004015'::uuid, '5eed0000-0000-4000-8000-000000001005'::uuid, '5eed0000-0000-4000-8000-000000002002'::uuid, 5, 'Insight-nya jelas dan langsung bisa dipakai menentukan stok.', (now() + interval '-36 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004016'::uuid, '5eed0000-0000-4000-8000-000000002003'::uuid, true, 'Butuh pembuat website toko lengkap, budget kecil', 'web', 'Cari mahasiswa untuk membuat website toko online lengkap dengan pembayaran dan admin panel. Budget menyesuaikan.', array['Website toko lengkap']::text[], array['Web']::text[],
      100000, 150000, 'Semarang', 'remote', (current_date + 15), 14, 'menengah', 'open',
      'pending', null, null, 0, 'none',
      null, null, (now() + interval '-1 days'));
  insert into public.projects (id, client_id, is_demo, title, category, description, deliverables, skills, budget_min, budget_max,
      city, mode, deadline, duration_days, level, status, moderation, flag_reason, hired_student_id, price, escrow,
      submitted_at, completed_at, created_at)
    values ('5eed0000-0000-4000-8000-000000004017'::uuid, '5eed0000-0000-4000-8000-000000002003'::uuid, true, 'Admin sosmed full time, bayaran per bulan Rp50 ribu', 'sosmed', 'Mengelola 5 akun media sosial setiap hari termasuk akhir pekan.', array['Posting harian','Balas komentar']::text[], array['Sosmed']::text[],
      50000, 50000, 'Semarang', 'remote', (current_date + 8), 30, 'pemula', 'open',
      'flagged', 'Dilaporkan mahasiswa: budget tidak sebanding dengan beban kerja.', null, 0, 'none',
      null, null, (now() + interval '-3 days'));
  insert into public.disputes (id, project_id, opened_by, opened_role, reason, status, resolution, created_at)
    values ('5eed0000-0000-4000-8000-000000006001'::uuid, '5eed0000-0000-4000-8000-000000004010'::uuid, '5eed0000-0000-4000-8000-000000002001'::uuid, 'klien', 'Video ke-3 sampai ke-5 belum sesuai arahan dan revisi kedua belum dikirim melewati tenggat yang disepakati.', 'open', null, (now() + interval '-2 days'));
  insert into public.payouts (id, student_id, amount, created_at) values ('5eed0000-0000-4000-8000-000000007001'::uuid, '5eed0000-0000-4000-8000-000000001001'::uuid, 500000, (now() + interval '-27 days'));
end;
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
    ('5eed0000-0000-4000-8000-000000001001'::uuid, 'mahasiswa@slance.test', '{"role":"mahasiswa","full_name":"Nadia Safitri"}'::jsonb, '{"provider":"email","providers":["email"],"is_demo":true}'::jsonb),
    ('5eed0000-0000-4000-8000-000000002001'::uuid, 'klien@slance.test', '{"role":"klien","full_name":"Rina Wulandari"}'::jsonb, '{"provider":"email","providers":["email"],"is_demo":true}'::jsonb),
    ('5eed0000-0000-4000-8000-000000003001'::uuid, 'admin@slance.test', '{"full_name":"Admin SLance"}'::jsonb, '{"provider":"email","providers":["email"],"role":"admin","is_demo":true}'::jsonb)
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
