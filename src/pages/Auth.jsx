import { useState } from "react";
import { Link, Navigate, useNavigate, useParams, useSearchParams } from "react-router-dom";
import { ArrowRight, Briefcase, GraduationCap, Info, ShieldCheck, Upload, CheckCircle2, Eye, EyeOff, FlaskConical, Mail } from "lucide-react";
import { Field, Logo } from "../components/ui";
import { homeFor } from "../components/Layout";
import { useStore, useToast } from "../store/StoreContext";
import { campuses, cities, demoAccounts, demoPassword, isCampusEmail } from "../config";
import { cn } from "../lib/format";

function AuthShell({ title, desc, children, wide }) {
  return (
    <div className="grid min-h-[calc(100vh-4rem)] lg:grid-cols-[0.9fr_1.1fr]">
      <aside className="relative hidden overflow-hidden bg-navy-950 p-10 text-white lg:flex lg:flex-col lg:justify-between">
        <div className="bg-dots absolute inset-0" aria-hidden="true" />
        <div className="relative"><Logo variant="wordmark" light className="h-8" /></div>
        <div className="relative">
          <p className="text-3xl leading-tight font-extrabold">Skill jadi karya,<br /><span className="text-gold-400">karya jadi cuan.</span></p>
          <ul className="mt-8 space-y-3 text-sm text-navy-200">
            {["Hanya mahasiswa terverifikasi", "Dana aman lewat Safe Escrow", "Portofolio tersusun otomatis"].map((t) => (
              <li key={t} className="flex items-center gap-2.5"><CheckCircle2 size={16} className="text-emerald-400" /> {t}</li>
            ))}
          </ul>
        </div>
        <p className="relative text-xs text-navy-400">Tahap uji coba · data simulasi tersedia</p>
      </aside>
      <div className="flex items-center justify-center bg-white px-5 py-10 sm:px-8">
        <div className={cn("w-full", wide ? "max-w-xl" : "max-w-md")}>
          <h1 className="text-2xl font-extrabold tracking-tight text-navy-900 sm:text-3xl">{title}</h1>
          <p className="mt-2 text-sm text-navy-600">{desc}</p>
          <div className="mt-7">{children}</div>
        </div>
      </div>
    </div>
  );
}


const roleMeta = {
  mahasiswa: { i: GraduationCap, t: "Mahasiswa (freelancer)", d: "Cari project, bangun portofolio, tarik penghasilan", tone: "bg-brand-100 text-brand-700" },
  klien: { i: Briefcase, t: "Klien (UMKM / startup / komunitas)", d: "Posting project, pilih mahasiswa, danai escrow", tone: "bg-gold-100 text-amber-700" },
  admin: { i: ShieldCheck, t: "Admin SLance", d: "Verifikasi, moderasi, escrow dan sengketa", tone: "bg-navy-100 text-navy-800" },
};

function PasswordInput({ value, onChange, autoComplete = "current-password", id, ...rest }) {
  const [show, setShow] = useState(false);
  return (
    <div className="relative">
      <input id={id} className="input !pr-11" type={show ? "text" : "password"} value={value} onChange={onChange} autoComplete={autoComplete} {...rest} />
      <button type="button" onClick={() => setShow((x) => !x)} className="absolute inset-y-0 right-0 flex w-11 cursor-pointer items-center justify-center text-navy-500 hover:text-navy-800" aria-label={show ? "Sembunyikan kata sandi" : "Tampilkan kata sandi"}>
        {show ? <EyeOff size={18} /> : <Eye size={18} />}
      </button>
    </div>
  );
}

/* ---------------- Pilih peran masuk ---------------- */
export function LoginHub() {
  const { role, session } = useStore();
  if (session && role) return <Navigate to={homeFor(role)} replace />;
  return (
    <AuthShell title="Masuk ke SLance" desc="Pilih peranmu. Setiap peran punya pintu masuk sendiri.">
      <div className="space-y-3">
        {Object.entries(roleMeta).map(([r, o]) => (
          <Link key={r} to={`/masuk/${r}`} className="card card-pad flex w-full items-center gap-4 text-left transition hover:border-brand-400 hover:shadow-pop">
            <span className={cn("flex size-12 shrink-0 items-center justify-center rounded-2xl", o.tone)}><o.i size={24} /></span>
            <span className="min-w-0 flex-1">
              <span className="block font-extrabold text-navy-900">{o.t}</span>
              <span className="block text-sm text-navy-600">{o.d}</span>
            </span>
            <ArrowRight size={18} className="shrink-0 text-navy-400" />
          </Link>
        ))}
      </div>
      <p className="mt-6 text-center text-sm text-navy-600">Belum punya akun? <Link to="/daftar" className="font-bold text-brand-700 hover:underline">Daftar sekarang</Link></p>
    </AuthShell>
  );
}

/* ---------------- Masuk per peran ---------------- */
export function Login() {
  const { role: target } = useParams();
  const { actions, role, session } = useStore();
  const nav = useNavigate();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const meta = roleMeta[target];
  const demo = demoAccounts[target];

  if (!meta) return <Navigate to="/masuk" replace />;
  if (session && role && !busy) return <Navigate to={homeFor(role)} replace />;

  const fill = () => { setEmail(demo.email); setPassword(demoPassword); setError(""); };
  const submit = async (ev) => {
    ev.preventDefault();
    setError("");
    if (!email.trim() || !password) return setError("Isi email dan kata sandi.");
    setBusy(true);
    try {
      const res = await actions.signIn(email, password);
      if (res.role !== target) {
        await actions.signOut();
        setError(`Akun ini terdaftar sebagai ${roleMeta[res.role]?.t || res.role}, bukan ${meta.t}. Gunakan pintu masuk yang sesuai.`);
        return;
      }
      nav(homeFor(res.role), { replace: true });
    } catch (e) {
      setError(e.message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <AuthShell title={`Masuk · ${meta.t.split(" (")[0]}`} desc={meta.d + "."}>
      <form onSubmit={submit} noValidate className="space-y-4">
        <Field label="Email" required><input className="input" type="email" value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="username" inputMode="email" /></Field>
        <Field label="Kata sandi" required><PasswordInput value={password} onChange={(e) => setPassword(e.target.value)} /></Field>
        {error && <p role="alert" className="rounded-lg bg-red-50 px-3.5 py-2.5 text-sm font-medium text-red-700">{error}</p>}
        <button type="submit" disabled={busy} className="btn btn-primary btn-lg w-full">{busy ? "Memproses…" : "Masuk"}</button>
        <div className="text-right text-sm"><Link to="/lupa-sandi" className="font-semibold text-brand-700 hover:underline">Lupa kata sandi?</Link></div>
      </form>

      {demo && (
        <div className="mt-6 rounded-2xl border border-dashed border-gold-500/60 bg-gold-100/40 p-4">
          <p className="flex items-center gap-2 text-xs font-extrabold tracking-wider text-amber-800 uppercase"><FlaskConical size={14} /> Akun uji (data simulasi)</p>
          <div className="mt-3 flex items-center gap-3 rounded-xl bg-white px-3.5 py-3 shadow-sm">
            <div className="min-w-0 flex-1 text-sm">
              <p className="truncate font-bold text-navy-900">{demo.label} · {demo.email}</p>
              <p className="truncate text-xs text-navy-500">{demo.who}</p>
            </div>
            <button type="button" onClick={fill} className="shrink-0 cursor-pointer rounded-full bg-navy-900 px-3.5 py-1.5 text-xs font-bold text-white transition hover:bg-navy-700">Isi otomatis</button>
          </div>
          <p className="mt-2.5 text-[11px] leading-relaxed text-amber-900/80">Akun uji dipakai bersama dan hanya berisi data contoh. Jangan memasukkan data pribadi yang sebenarnya.</p>
        </div>
      )}
      <div className="mt-6 flex flex-wrap items-center justify-between gap-2 text-sm text-navy-600">
        <span>{target !== "admin" && <>Belum punya akun? <Link to={`/daftar?peran=${target}`} className="font-bold text-brand-700 hover:underline">Daftar</Link></>}</span>
        <Link to="/masuk" className="font-semibold text-navy-500 hover:text-navy-800">Pilih peran lain</Link>
      </div>
    </AuthShell>
  );
}

/* ---------------- Lupa & atur ulang kata sandi ---------------- */
export function ForgotPassword() {
  const { actions } = useStore();
  const [email, setEmail] = useState("");
  const [sent, setSent] = useState(false);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const submit = async (ev) => {
    ev.preventDefault();
    setError("");
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim())) return setError("Format email belum benar.");
    setBusy(true);
    try { await actions.sendReset(email); setSent(true); } catch (e) { setError(e.message); } finally { setBusy(false); }
  };
  return (
    <AuthShell title="Lupa kata sandi" desc="Kami kirim tautan untuk membuat kata sandi baru ke emailmu.">
      {sent ? (
        <div className="rounded-xl bg-emerald-50 p-4 text-sm text-emerald-900"><p className="flex items-center gap-2 font-bold"><Mail size={16} /> Cek emailmu</p><p className="mt-1">Jika email itu terdaftar, tautan pengaturan ulang sudah dikirim. Periksa juga folder spam.</p></div>
      ) : (
        <form onSubmit={submit} noValidate className="space-y-4">
          <Field label="Email" error={error} required><input className="input" type="email" value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="email" /></Field>
          <button type="submit" disabled={busy} className="btn btn-primary btn-lg w-full">{busy ? "Mengirim…" : "Kirim tautan"}</button>
        </form>
      )}
      <p className="mt-6 text-center text-sm"><Link to="/masuk" className="font-bold text-brand-700 hover:underline">Kembali ke halaman masuk</Link></p>
    </AuthShell>
  );
}

export function ResetPassword() {
  const { actions, session, ready, role } = useStore();
  const nav = useNavigate();
  const [pw, setPw] = useState("");
  const [pw2, setPw2] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const submit = async (ev) => {
    ev.preventDefault();
    setError("");
    if (pw.length < 8) return setError("Kata sandi minimal 8 karakter.");
    if (pw !== pw2) return setError("Konfirmasi kata sandi tidak sama.");
    setBusy(true);
    try { await actions.setPassword(pw); nav(role ? homeFor(role) : "/masuk", { replace: true }); } catch (e) { setError(e.message); } finally { setBusy(false); }
  };
  return (
    <AuthShell title="Buat kata sandi baru" desc="Gunakan minimal 8 karakter.">
      {ready && !session ? (
        <div className="rounded-xl bg-amber-50 p-4 text-sm text-amber-900">Tautan tidak valid atau sudah kedaluwarsa. <Link to="/lupa-sandi" className="font-bold underline">Minta tautan baru</Link>.</div>
      ) : (
        <form onSubmit={submit} noValidate className="space-y-4">
          <Field label="Kata sandi baru" required><PasswordInput value={pw} onChange={(e) => setPw(e.target.value)} autoComplete="new-password" /></Field>
          <Field label="Ulangi kata sandi" required><PasswordInput value={pw2} onChange={(e) => setPw2(e.target.value)} autoComplete="new-password" /></Field>
          {error && <p role="alert" className="rounded-lg bg-red-50 px-3.5 py-2.5 text-sm font-medium text-red-700">{error}</p>}
          <button type="submit" disabled={busy} className="btn btn-primary btn-lg w-full">{busy ? "Menyimpan…" : "Simpan kata sandi"}</button>
        </form>
      )}
    </AuthShell>
  );
}

/* ---------------- Daftar ---------------- */
export function Register() {
  const [params] = useSearchParams();
  const [role, setRole] = useState(params.get("peran") === "klien" ? "klien" : "mahasiswa");
  const { actions, role: current, session } = useStore();
  const toast = useToast();
  const nav = useNavigate();
  const [f, setF] = useState({ name: "", email: "", password: "", campus: "", major: "", semester: "3", city: "Semarang", bio: "", owner: "", type: "UMKM", about: "", whatsapp: "" });
  const [ktm, setKtm] = useState(null);
  const [errors, setErrors] = useState({});
  const [agree, setAgree] = useState(false);
  const [busy, setBusy] = useState(false);
  const [formError, setFormError] = useState("");
  const [checkEmail, setCheckEmail] = useState(false);

  if (session && current && !busy) return <Navigate to={homeFor(current)} replace />;
  const set = (k) => (e) => setF((s) => ({ ...s, [k]: e.target.value }));
  const isStudent = role === "mahasiswa";

  const onKtm = (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (!/^image\/(png|jpe?g|webp)$/.test(file.type) && file.type !== "application/pdf") return setErrors((x) => ({ ...x, ktm: "Gunakan file JPG, PNG, WebP, atau PDF." }));
    if (file.size > 3 * 1024 * 1024) return setErrors((x) => ({ ...x, ktm: "Ukuran file maksimal 3 MB." }));
    setErrors((x) => ({ ...x, ktm: undefined }));
    setKtm(file);
  };

  const submit = async (ev) => {
    ev.preventDefault();
    const e = {};
    if (f.name.trim().length < 2) e.name = "Isi nama.";
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(f.email.trim())) e.email = "Format email belum benar.";
    if (f.password.length < 8) e.password = "Kata sandi minimal 8 karakter.";
    if (isStudent) {
      if (!isCampusEmail(f.email)) e.email = "Wajib memakai email kampus berakhiran .ac.id.";
      if (!f.campus) e.campus = "Pilih kampus.";
      if (f.major.trim().length < 2) e.major = "Isi program studi.";
      if (!ktm) e.ktm = "Unggah foto KTM untuk verifikasi.";
    } else {
      if (f.owner.trim().length < 2) e.owner = "Isi nama pemilik / penanggung jawab.";
      if (!/^0\d{8,13}$/.test(f.whatsapp.replace(/[\s-]/g, ""))) e.whatsapp = "Isi nomor WhatsApp aktif (08xxxxxxxxxx).";
    }
    if (!agree) e.agree = "Setujui ketentuan untuk melanjutkan.";
    setErrors(e);
    setFormError("");
    if (Object.keys(e).length) return;

    setBusy(true);
    try {
      const meta = isStudent
        ? { role, full_name: f.name.trim(), campus: f.campus, major: f.major.trim(), semester: Number(f.semester), city: f.city, bio: f.bio.trim() }
        : { role, full_name: f.owner.trim(), business_name: f.name.trim(), org_type: f.type, phone: f.whatsapp.replace(/[\s-]/g, ""), city: f.city, about: f.about.trim() };
      const res = await actions.signUp({ email: f.email, password: f.password, meta });
      if (!res.hasSession) { setCheckEmail(true); return; }
      if (isStudent && ktm) {
        const ok = await actions.uploadKtm(ktm);
        if (!ok) toast("Akun dibuat, tetapi KTM belum terunggah. Unggah ulang dari halaman Profil.", "info");
      }
      toast("Pendaftaran berhasil. Akunmu menunggu verifikasi admin.");
      nav(homeFor(role), { replace: true });
    } catch (err) {
      setFormError(err.message);
    } finally {
      setBusy(false);
    }
  };

  if (checkEmail) {
    return (
      <AuthShell title="Cek emailmu" desc="Satu langkah lagi.">
        <div className="rounded-xl bg-emerald-50 p-4 text-sm text-emerald-900"><p className="flex items-center gap-2 font-bold"><Mail size={16} /> Konfirmasi email dikirim</p><p className="mt-1">Buka tautan di emailmu untuk mengaktifkan akun, lalu <Link to={`/masuk/${role}`} className="font-bold underline">masuk</Link>. Setelah masuk, unggah KTM dari halaman Profil agar akun bisa diverifikasi.</p></div>
      </AuthShell>
    );
  }

  return (
    <AuthShell wide title="Buat akun SLance" desc="Gratis. Pilih peranmu, lalu lengkapi data singkat.">
      <div className="mb-6 grid grid-cols-2 gap-2" role="tablist">
        {[["mahasiswa", "Mahasiswa", GraduationCap], ["klien", "UMKM / Startup / Komunitas", Briefcase]].map(([id, label, I]) => (
          <button key={id} type="button" role="tab" aria-selected={role === id} onClick={() => { setRole(id); setErrors({}); }} className={cn("flex cursor-pointer items-center justify-center gap-2 rounded-xl border px-3 py-3 text-sm font-bold transition", role === id ? "border-navy-900 bg-navy-900 text-white" : "border-navy-200 text-navy-700 hover:bg-navy-50")}>
            <I size={18} /> {label}
          </button>
        ))}
      </div>

      <form onSubmit={submit} noValidate className="space-y-4">
        <Field label={isStudent ? "Nama lengkap" : "Nama usaha / komunitas"} error={errors.name} required>
          <input className="input" value={f.name} onChange={set("name")} autoComplete={isStudent ? "name" : "organization"} />
        </Field>
        {!isStudent && (
          <div className="grid gap-4 sm:grid-cols-2">
            <Field label="Nama penanggung jawab" error={errors.owner} required><input className="input" value={f.owner} onChange={set("owner")} /></Field>
            <Field label="Jenis" required>
              <select className="input" value={f.type} onChange={set("type")}>
                {["UMKM", "Startup", "Komunitas", "Organisasi"].map((t) => <option key={t}>{t}</option>)}
              </select>
            </Field>
          </div>
        )}
        <Field label={isStudent ? "Email kampus" : "Email"} error={errors.email} hint={isStudent ? "Wajib berakhiran .ac.id, mis. nama@mhs.unnes.ac.id" : undefined} required>
          <input className="input" type="email" value={f.email} onChange={set("email")} autoComplete="email" />
        </Field>
        <Field label="Kata sandi" error={errors.password} hint="Minimal 8 karakter." required>
          <PasswordInput value={f.password} onChange={set("password")} autoComplete="new-password" />
        </Field>

        {isStudent ? (
          <>
            <Field label="Kampus" error={errors.campus} required>
              <select className="input" value={f.campus} onChange={set("campus")}>
                <option value="">Pilih kampus…</option>
                {campuses.map((c) => <option key={c}>{c}</option>)}
              </select>
            </Field>
            <div className="grid gap-4 sm:grid-cols-[1fr_8rem]">
              <Field label="Program studi" error={errors.major} required><input className="input" value={f.major} onChange={set("major")} placeholder="Mis. Sistem Informasi" /></Field>
              <Field label="Semester">
                <select className="input" value={f.semester} onChange={set("semester")}>{[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14].map((n) => <option key={n}>{n}</option>)}</select>
              </Field>
            </div>
            <Field label="Foto KTM" error={errors.ktm} hint="Dipakai admin untuk memastikan kamu mahasiswa aktif. JPG/PNG/WebP/PDF, maks. 3 MB. Disimpan privat." required>
              <label className={cn("flex cursor-pointer items-center gap-3 rounded-xl border border-dashed px-4 py-3.5 text-sm transition hover:bg-navy-50", ktm ? "border-emerald-400 bg-emerald-50" : "border-navy-300")}>
                {ktm ? <CheckCircle2 size={20} className="shrink-0 text-emerald-600" /> : <Upload size={20} className="shrink-0 text-navy-500" />}
                <span className="min-w-0 flex-1 truncate font-semibold text-navy-800">{ktm?.name || "Pilih file KTM…"}</span>
                <input type="file" accept="image/png,image/jpeg,image/webp,application/pdf" onChange={onKtm} className="sr-only" />
              </label>
            </Field>
          </>
        ) : (
          <>
            <Field label="WhatsApp" error={errors.whatsapp} required><input className="input" inputMode="tel" value={f.whatsapp} onChange={set("whatsapp")} placeholder="08xxxxxxxxxx" /></Field>
            <Field label="Tentang usaha (opsional)"><textarea className="input min-h-20" value={f.about} onChange={set("about")} maxLength={300} /></Field>
          </>
        )}
        <Field label="Kota">
          <select className="input" value={f.city} onChange={set("city")}>{cities.map((c) => <option key={c}>{c}</option>)}</select>
        </Field>

        <div>
          <label className="flex cursor-pointer items-start gap-2.5 text-sm text-navy-700">
            <input type="checkbox" checked={agree} onChange={(e) => setAgree(e.target.checked)} className="mt-0.5 size-4 accent-brand-600" />
            <span>Saya menyetujui <Link to="/ketentuan" target="_blank" className="font-semibold text-brand-700 underline">ketentuan penggunaan</Link> dan <Link to="/privasi" target="_blank" className="font-semibold text-brand-700 underline">kebijakan privasi</Link> SLance, termasuk verifikasi data dan komisi platform.</span>
          </label>
          {errors.agree && <p className="mt-1 text-xs font-medium text-red-600">{errors.agree}</p>}
        </div>
        {formError && <p role="alert" className="rounded-lg bg-red-50 px-3.5 py-2.5 text-sm font-medium text-red-700">{formError}</p>}
        <button type="submit" disabled={busy} className="btn btn-primary btn-lg w-full">{busy ? "Mendaftarkan…" : "Daftar"}</button>
      </form>
      <p className="mt-6 text-center text-sm text-navy-600">Sudah punya akun? <Link to={`/masuk/${role}`} className="font-bold text-brand-700 hover:underline">Masuk</Link></p>
    </AuthShell>
  );
}
