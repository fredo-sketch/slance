import { useEffect, useState } from "react";
import { Link, useParams } from "react-router-dom";
import { Award, BadgeCheck, ClipboardCheck, FlaskConical, Lock } from "lucide-react";
import { Avatar, Empty, Logo, Stars } from "../components/ui";
import { CategoryIcon } from "../components/ProjectParts";
import { supabase } from "../lib/supabase";
import { badgesFromCounts } from "../lib/selectors";
import { brand, categoryById, demoAccounts, demoPassword } from "../config";
import { formatDate } from "../lib/format";

function Page({ title, children, narrow = true }) {
  useEffect(() => { document.title = `${title} · SLance`; }, [title]);
  return <div className={`container-x py-12 ${narrow ? "max-w-3xl" : ""}`}>{children}</div>;
}

/* ---------------- Portofolio publik /p/:username ---------------- */
export function PublicPortfolio() {
  const { username } = useParams();
  const [state, setState] = useState({ loading: true, data: null, error: "" });
  useEffect(() => {
    let alive = true;
    supabase.rpc("get_public_portfolio", { p_username: username }).then(({ data, error }) => {
      if (alive) setState({ loading: false, data: data || null, error: error ? "Tidak dapat memuat portofolio. Coba lagi nanti." : "" });
    });
    return () => { alive = false; };
  }, [username]);
  const { loading, data, error } = state;
  useEffect(() => { if (data) document.title = `${data.name} · Portofolio SLance`; }, [data]);

  if (loading) return <Page title="Portofolio"><div className="mx-auto size-8 animate-spin rounded-full border-[3px] border-navy-200 border-t-brand-600" role="progressbar" aria-label="Memuat" /></Page>;
  if (error || !data) return <Page title="Portofolio"><Empty icon={Lock} title={error || "Portofolio tidak ditemukan"} desc="Portofolio hanya tampil untuk mahasiswa yang sudah terverifikasi." action={<Link to="/" className="btn btn-primary">Ke beranda</Link>} /></Page>;

  const rep = data.reputation || { completed: 0, rating: null, byCategory: {} };
  const badges = badgesFromCounts(rep.byCategory).filter((b) => b.level);
  return (
    <Page title={data.name} narrow={false}>
      <div className="card mx-auto max-w-4xl overflow-hidden">
        <div className="bg-navy-900 p-6 text-white sm:p-8">
          <div className="flex flex-wrap items-center gap-5">
            <Avatar name={data.name} size={72} className="!bg-brand-600" />
            <div className="min-w-0 flex-1">
              <h1 className="text-2xl font-extrabold">{data.name}</h1>
              <p className="text-sm text-navy-200">{data.major} · {data.campus} · Semester {data.semester}</p>
            </div>
            <span className="badge bg-white/10 text-white"><BadgeCheck size={14} className="text-emerald-400" /> Mahasiswa terverifikasi</span>
          </div>
          {data.bio && <p className="mt-5 max-w-2xl text-sm leading-relaxed text-navy-100">{data.bio}</p>}
          <dl className="mt-6 grid grid-cols-3 gap-4 text-center sm:max-w-md">
            <div><dd className="text-2xl font-extrabold">{rep.completed}</dd><dt className="text-xs text-navy-300">Project selesai</dt></div>
            <div><dd className="text-2xl font-extrabold">{rep.rating ? Number(rep.rating).toFixed(1) : "-"}</dd><dt className="text-xs text-navy-300">Rating</dt></div>
            <div><dd className="text-2xl font-extrabold">{badges.length}</dd><dt className="text-xs text-navy-300">Skill badge</dt></div>
          </dl>
        </div>
        <div className="p-6 sm:p-8">
          {badges.length > 0 && <div className="mb-8 flex flex-wrap gap-2">{badges.map((b) => <span key={b.category} className="badge badge-navy !px-3 !py-1.5"><Award size={14} style={{ color: b.level.color }} /> {b.short} · {b.level.label}</span>)}</div>}
          <h2 className="text-lg font-extrabold">Karya & project</h2>
          {data.works.length === 0 ? <div className="mt-4"><Empty title="Belum ada project selesai" desc="Karya akan muncul di sini setelah project pertama selesai." /></div> : (
            <div className="mt-4 grid gap-4 md:grid-cols-2">
              {data.works.map((w, i) => (
                <article key={i} className="rounded-2xl border border-navy-100 p-5">
                  <span className="flex size-10 items-center justify-center rounded-xl bg-brand-100 text-brand-700"><CategoryIcon id={w.category} /></span>
                  <h3 className="mt-3 font-bold">{w.title}</h3>
                  <p className="text-xs text-navy-500">{categoryById[w.category]?.label} · selesai {formatDate(w.completedAt, { month: "long", year: "numeric" })}</p>
                  {w.rating && <figure className="mt-4 rounded-xl bg-navy-50 p-3.5"><Stars value={w.rating} />{w.text && <blockquote className="mt-1.5 text-sm text-navy-700">“{w.text}”</blockquote>}</figure>}
                </article>
              ))}
            </div>
          )}
        </div>
      </div>
      <p className="mt-6 text-center text-xs text-navy-500">Portofolio ini dibuat otomatis oleh <Link to="/" className="font-bold text-brand-700">SLance</Link> dari project selesai dan ulasan klien.</p>
    </Page>
  );
}

/* ---------------- Panduan penguji /uji ---------------- */
export function TesterGuide() {
  const steps = [
    ["Mahasiswa", "Masuk sebagai Mahasiswa → Cari project → buka salah satu → kirim lamaran dengan tawaran harga → cek “Project saya”."],
    ["Klien", "Masuk sebagai Klien → Posting project → lihat pelamar pada project yang sudah ada → pilih mahasiswa → danai escrow (simulasi)."],
    ["Admin", "Masuk sebagai Admin → setujui project yang baru diposting, verifikasi akun baru, dan coba putuskan sengketa."],
    ["Alur penuh", "Coba satu putaran: klien posting → admin setujui → mahasiswa melamar → klien pilih & danai → mahasiswa kirim hasil → klien setujui dan beri ulasan."],
  ];
  return (
    <Page title="Panduan uji coba">
      <h1 className="text-3xl font-extrabold text-navy-900">Panduan uji coba SLance</h1>
      <p className="mt-3 text-navy-600">Terima kasih sudah membantu menguji. Kamu bisa memakai akun uji di bawah (data simulasi, dipakai bersama) atau mendaftar akun sendiri. Pembayaran dan escrow masih simulasi: tidak ada uang sungguhan yang berpindah.</p>

      <section className="mt-8 rounded-2xl border border-dashed border-gold-500/60 bg-gold-100/40 p-5">
        <h2 className="flex items-center gap-2 font-extrabold text-amber-900"><FlaskConical size={18} /> Akun uji</h2>
        <ul className="mt-3 space-y-2 text-sm">
          {Object.entries(demoAccounts).map(([r, a]) => (
            <li key={r} className="flex flex-wrap items-center justify-between gap-2 rounded-xl bg-white px-4 py-3">
              <span><b>{a.label}</b> · <code>{a.email}</code></span>
              <Link to={`/masuk/${r}`} className="btn btn-outline btn-sm">Masuk</Link>
            </li>
          ))}
        </ul>
        <p className="mt-3 text-xs text-amber-900/80">Kata sandi: <code className="font-mono font-bold">{demoPassword}</code>. Admin uji punya tombol “Reset data uji” untuk mengembalikan data contoh.</p>
      </section>

      <section className="mt-8">
        <h2 className="flex items-center gap-2 text-xl font-extrabold"><ClipboardCheck size={20} /> Yang bisa dicoba</h2>
        <ol className="mt-4 space-y-3">
          {steps.map(([t, d], i) => (
            <li key={t} className="card card-pad flex gap-4"><span className="flex size-8 shrink-0 items-center justify-center rounded-full bg-navy-900 text-sm font-bold text-white">{i + 1}</span><div><p className="font-bold">{t}</p><p className="text-sm text-navy-600">{d}</p></div></li>
          ))}
        </ol>
      </section>
      <p className="mt-8 text-sm text-navy-600">Menemukan masalah atau punya ide? Gunakan tombol <b>Beri masukan</b> di menu samping setelah masuk. Pertanyaan lain: Instagram <a className="font-bold text-brand-700" href={brand.instagram.url} target="_blank" rel="noreferrer">@slance.id</a>.</p>
    </Page>
  );
}

/* ---------------- Halaman hukum (DRAF) ---------------- */
const Draft = () => (
  <p className="mb-8 rounded-xl bg-amber-50 px-4 py-3 text-sm text-amber-900"><b>Draf.</b> Dokumen ini disusun untuk tahap uji coba dan belum ditinjau ahli hukum. Isinya akan diperbarui menjelang peluncuran resmi.</p>
);

export function Privacy() {
  return (
    <Page title="Kebijakan privasi">
      <h1 className="text-3xl font-extrabold text-navy-900">Kebijakan privasi</h1>
      <div className="mt-4"><Draft /></div>
      <div className="space-y-6 text-sm leading-relaxed text-navy-700">
        <section><h2 className="text-lg font-extrabold text-navy-900">Data yang kami kumpulkan</h2><p className="mt-2">Nama, email, kata sandi (disimpan dalam bentuk terenkripsi oleh layanan autentikasi), kampus dan program studi (mahasiswa), nama usaha dan nomor WhatsApp (klien), foto KTM (mahasiswa), serta aktivitas di dalam platform seperti project, lamaran, ulasan, dan masukan yang kamu kirim. Waitlist menyimpan nama, email, dan data singkat yang kamu isi di formulir.</p></section>
        <section><h2 className="text-lg font-extrabold text-navy-900">Untuk apa data dipakai</h2><p className="mt-2">Menjalankan akun dan fitur platform, memverifikasi bahwa mahasiswa adalah mahasiswa aktif, menengahi sengketa, dan memperbaiki produk selama uji coba.</p></section>
        <section><h2 className="text-lg font-extrabold text-navy-900">Foto KTM</h2><p className="mt-2">Disimpan di penyimpanan privat. Hanya kamu dan admin SLance yang dapat membukanya, semata-mata untuk verifikasi. KTM tidak ditampilkan ke klien atau publik.</p></section>
        <section><h2 className="text-lg font-extrabold text-navy-900">Siapa yang bisa melihat apa</h2><p className="mt-2">Klien melihat nama, kampus, program studi, bio, dan rekam jejak mahasiswa yang melamar project mereka. Email dan WhatsApp baru dibagikan antara klien dan mahasiswa setelah project berjalan. Portofolio publik hanya memuat nama, kampus, bio, dan karya mahasiswa yang sudah terverifikasi.</p></section>
        <section><h2 className="text-lg font-extrabold text-navy-900">Akun uji</h2><p className="mt-2">Akun uji bersama berisi data fiktif dan terpisah dari data pengguna asli. Jangan memasukkan data pribadi yang sebenarnya ke akun uji.</p></section>
        <section><h2 className="text-lg font-extrabold text-navy-900">Penghapusan data</h2><p className="mt-2">Untuk meminta penghapusan akun dan data, hubungi kami lewat Instagram <a className="font-bold text-brand-700" href={brand.instagram.url} target="_blank" rel="noreferrer">@slance.id</a>.</p></section>
      </div>
    </Page>
  );
}

export function Terms() {
  return (
    <Page title="Ketentuan penggunaan">
      <h1 className="text-3xl font-extrabold text-navy-900">Ketentuan penggunaan</h1>
      <div className="mt-4"><Draft /></div>
      <div className="space-y-6 text-sm leading-relaxed text-navy-700">
        <section><h2 className="text-lg font-extrabold text-navy-900">Tentang SLance</h2><p className="mt-2">SLance mempertemukan mahasiswa dengan UMKM, startup, dan komunitas untuk project berskala kecil. SLance adalah perantara, bukan pemberi kerja.</p></section>
        <section><h2 className="text-lg font-extrabold text-navy-900">Tahap uji coba</h2><p className="mt-2">Platform sedang diuji. Escrow dan penarikan dana bersifat simulasi: belum ada uang sungguhan yang berpindah lewat SLance. Fitur dan data dapat berubah atau direset.</p></section>
        <section><h2 className="text-lg font-extrabold text-navy-900">Akun dan verifikasi</h2><p className="mt-2">Mahasiswa wajib memakai email kampus (.ac.id) dan mengunggah KTM yang benar. Data palsu dapat mengakibatkan akun ditolak atau dinonaktifkan.</p></section>
        <section><h2 className="text-lg font-extrabold text-navy-900">Biaya platform</h2><p className="mt-2">Klien membayar biaya layanan 5% di atas harga project, dan mahasiswa dipotong 5% dari honor. Rinciannya ditampilkan sebelum klien memilih mahasiswa dan sebelum mahasiswa melamar.</p></section>
        <section><h2 className="text-lg font-extrabold text-navy-900">Perilaku</h2><p className="mt-2">Dilarang memasang project yang melanggar hukum, menawarkan bayaran yang tidak wajar, atau menghubungi pihak lain di luar platform untuk menghindari biaya. Admin dapat menolak project dan menengahi sengketa.</p></section>
      </div>
    </Page>
  );
}
