import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from "react";
import { supabase } from "../lib/supabase";
import { calcFees, studentStats } from "../lib/selectors";

/**
 * Lapisan data SLance (Supabase).
 * - Sesi: Supabase Auth. Data: satu panggilan get_snapshot() yang sudah dibatasi server per peran.
 * - Aksi: fungsi RPC di database (semua aturan bisnis & izin diperiksa di server, bukan di sini).
 * Antarmuka useStore() sengaja dibuat sama dengan versi demo agar halaman tidak perlu tahu sumber datanya.
 */

const StoreContext = createContext(null);
const ToastContext = createContext(() => {});

const EMPTY = {
  role: null, isDemo: false, me: null, students: [], clients: [], projects: [], disputes: [], payouts: [],
  waitlist: [], feedback: [], reputation: {}, fees: { student: 0.05, client: 0.05 },
};

/** Ubah galat Supabase/PostgREST menjadi kalimat yang aman ditampilkan. */
export function friendlyError(error) {
  const msg = String(error?.message || error || "");
  if (/failed to fetch|networkerror|load failed/i.test(msg)) return "Tidak dapat terhubung ke server. Periksa koneksi internetmu lalu coba lagi.";
  if (/invalid login credentials/i.test(msg)) return "Email atau kata sandi salah.";
  if (/email not confirmed/i.test(msg)) return "Email belum dikonfirmasi. Periksa kotak masuk emailmu.";
  if (/user already registered|already been registered/i.test(msg)) return "Email ini sudah terdaftar. Silakan masuk.";
  if (/database error saving new user/i.test(msg)) return "Pendaftaran ditolak. Pastikan data sudah benar (mahasiswa wajib memakai email kampus .ac.id).";
  if (/password should be at least|weak_password/i.test(msg)) return "Kata sandi terlalu lemah. Gunakan minimal 8 karakter.";
  if (/rate limit|too many requests|over_email_send_rate_limit/i.test(msg)) return "Terlalu banyak percobaan. Tunggu beberapa menit lalu coba lagi.";
  if (/permission denied|row-level security/i.test(msg)) return "Kamu tidak punya izin untuk melakukan ini.";
  if (/jwt|refresh token/i.test(msg)) return "Sesi berakhir. Silakan masuk kembali.";
  return msg || "Terjadi kesalahan. Coba lagi.";
}

export function StoreProvider({ children }) {
  const [session, setSession] = useState(null);
  const [authReady, setAuthReady] = useState(false);
  const [snap, setSnap] = useState(EMPTY);
  const [snapState, setSnapState] = useState("idle"); // idle | loading | ready | error
  const [loadError, setLoadError] = useState("");
  const [toasts, setToasts] = useState([]);
  const timers = useRef([]);
  const alive = useRef(true);

  useEffect(() => {
    alive.current = true;
    return () => {
      alive.current = false;
      timers.current.forEach(clearTimeout);
    };
  }, []);

  const toast = useCallback((message, tone = "success") => {
    const id = Math.random().toString(36).slice(2);
    setToasts((t) => [...t.slice(-3), { id, message, tone }]);
    timers.current.push(setTimeout(() => alive.current && setToasts((t) => t.filter((x) => x.id !== id)), tone === "error" ? 6000 : 3800));
  }, []);

  /* ---- sesi ---- */
  useEffect(() => {
    let cancelled = false;
    supabase.auth.getSession().then(({ data }) => {
      if (cancelled) return;
      setSession(data.session);
      setAuthReady(true);
    });
    const { data: sub } = supabase.auth.onAuthStateChange((_event, s) => {
      setSession(s);
      setAuthReady(true);
    });
    return () => {
      cancelled = true;
      sub.subscription.unsubscribe();
    };
  }, []);

  /* ---- snapshot ---- */
  const userId = session?.user?.id || null;
  const refresh = useCallback(async ({ silent = false } = {}) => {
    if (!userId) return null;
    if (!silent) setSnapState((s) => (s === "ready" ? s : "loading"));
    const { data, error } = await supabase.rpc("get_snapshot");
    if (!alive.current) return null;
    if (error) {
      if (error.code === "28000") {
        await supabase.auth.signOut();
        return null;
      }
      setLoadError(friendlyError(error));
      setSnapState("error");
      return null;
    }
    setSnap({ ...EMPTY, ...data });
    setLoadError("");
    setSnapState("ready");
    return data;
  }, [userId]);

  useEffect(() => {
    if (!authReady) return;
    if (!userId) {
      setSnap(EMPTY);
      setSnapState("idle");
      return;
    }
    refresh();
  }, [authReady, userId, refresh]);

  /* ---- aksi ---- */
  // Menjalankan RPC, menampilkan galat sebagai toast, lalu menyegarkan data. Mengembalikan true/false.
  const run = useCallback(async (fn, args, { quiet = false } = {}) => {
    const { data, error } = await supabase.rpc(fn, args);
    if (error) {
      if (error.code === "28000") await supabase.auth.signOut();
      if (!quiet) toast(friendlyError(error), "error");
      return { ok: false, error };
    }
    await refresh({ silent: true });
    return { ok: true, data };
  }, [refresh, toast]);

  const actions = useMemo(() => ({
    /* akun */
    signIn: async (email, password) => {
      const { data, error } = await supabase.auth.signInWithPassword({ email: email.trim(), password });
      if (error) throw new Error(friendlyError(error));
      const { data: s, error: e2 } = await supabase.rpc("get_snapshot");
      if (e2) {
        await supabase.auth.signOut();
        throw new Error("Akun ini belum memiliki profil. Hubungi admin SLance.");
      }
      return { user: data.user, role: s.role };
    },
    signOut: async () => {
      await supabase.auth.signOut();
      setSnap(EMPTY);
    },
    signUp: async ({ email, password, meta }) => {
      const { data, error } = await supabase.auth.signUp({ email: email.trim().toLowerCase(), password, options: { data: meta } });
      if (error) throw new Error(friendlyError(error));
      // identities kosong = email sudah terdaftar (Supabase menyamarkan galat ini)
      if (data.user && Array.isArray(data.user.identities) && data.user.identities.length === 0) throw new Error(friendlyError("User already registered"));
      return { user: data.user, hasSession: !!data.session };
    },
    sendReset: async (email) => {
      const { error } = await supabase.auth.resetPasswordForEmail(email.trim(), { redirectTo: `${window.location.origin}/atur-sandi` });
      if (error) throw new Error(friendlyError(error));
    },
    setPassword: async (password) => {
      const { error } = await supabase.auth.updateUser({ password });
      if (error) throw new Error(friendlyError(error));
    },
    uploadKtm: async (file) => {
      const { data: u } = await supabase.auth.getUser();
      const uid = u?.user?.id;
      if (!uid) return false;
      const ext = (file.name.split(".").pop() || "jpg").toLowerCase().replace(/[^a-z0-9]/g, "").slice(0, 5) || "jpg";
      const path = `${uid}/ktm-${Date.now()}.${ext}`;
      const up = await supabase.storage.from("ktm").upload(path, file, { contentType: file.type, upsert: false });
      if (up.error) { toast(friendlyError(up.error), "error"); return false; }
      return (await run("set_ktm_path", { p_path: path })).ok;
    },
    ktmUrl: async (userIdOwner) => {
      const { data } = await supabase.storage.from("ktm").list(userIdOwner, { limit: 1, sortBy: { column: "created_at", order: "desc" } });
      const f = data?.[0];
      if (!f) return null;
      const signed = await supabase.storage.from("ktm").createSignedUrl(`${userIdOwner}/${f.name}`, 300);
      return signed.data?.signedUrl || null;
    },

    /* klien */
    postProject: async (p) => (await run("create_project", { p })).ok,
    hire: async (applicationId) => (await run("hire_student", { p_application: applicationId })).ok,
    fund: async (projectId) => (await run("fund_escrow", { p_project: projectId })).ok,
    requestRevision: async (projectId, note) => (await run("request_revision", { p_project: projectId, p_note: note })).ok,
    approve: async (projectId, rating, text) => (await run("approve_project", { p_project: projectId, p_rating: rating, p_text: text })).ok,
    cancelProject: async (projectId) => (await run("cancel_project", { p_project: projectId })).ok,
    updateClient: async (patch) => (await run("update_client_profile", { p: patch })).ok,

    /* mahasiswa */
    apply: async (projectId, { message, price }) => (await run("apply_to_project", { p_project: projectId, p_message: message, p_price: price })).ok,
    withdrawApplication: async (projectId) => (await run("withdraw_application", { p_project: projectId })).ok,
    submitWork: async (projectId) => (await run("submit_work", { p_project: projectId })).ok,
    withdraw: async (amount) => (await run("request_withdrawal", { p_amount: amount })).ok,
    updateStudent: async (patch) => (await run("update_student_profile", { p: patch })).ok,
    toggleMilestone: async (projectId, milestoneId) => {
      // perbarui tampilan lebih dulu agar terasa instan; server tetap penentu
      setSnap((s) => ({
        ...s,
        projects: s.projects.map((p) => (p.id !== projectId ? p : { ...p, milestones: p.milestones.map((m) => (m.id === milestoneId ? { ...m, done: !m.done } : m)) })),
      }));
      const r = await run("toggle_milestone", { p_milestone: milestoneId });
      if (!r.ok) refresh({ silent: true });
      return r.ok;
    },

    /* bersama */
    openDispute: async (projectId, reason) => (await run("open_dispute", { p_project: projectId, p_reason: reason })).ok,
    submitFeedback: async ({ category, rating, message, page }) =>
      (await run("submit_feedback", { p_category: category, p_rating: rating || null, p_message: message, p_page: page || null })).ok,

    /* admin */
    verifyUser: async (userId2, status) => (await run("admin_set_verification", { p_user: userId2, p_status: status })).ok,
    moderateProject: async (projectId, status) => (await run("admin_moderate_project", { p_project: projectId, p_status: status })).ok,
    resolveDispute: async (disputeId, resolution) => (await run("resolve_dispute", { p_dispute: disputeId, p_resolution: resolution })).ok,
    resetDemo: async () => (await run("reset_demo_data", {})).ok,
  }), [run, refresh, toast]);

  const value = useMemo(() => {
    const byId = (list) => new Map(list.map((x) => [x.id, x]));
    const students = byId(snap.students);
    const clients = byId(snap.clients);
    const projects = byId(snap.projects);
    return {
      ...snap,
      session,
      ready: authReady && (!userId || snapState === "ready" || snapState === "error"),
      loading: !authReady || (!!userId && snapState === "loading"),
      loadError,
      refresh,
      studentById: (id) => students.get(id),
      clientById: (id) => clients.get(id),
      projectById: (id) => projects.get(id),
      statsOf: (studentId) => studentStats(snap.projects, snap.payouts, studentId),
      reputationOf: (studentId) => snap.reputation?.[studentId] || { completed: 0, rating: null, reviews: 0, byCategory: {} },
      calcFees,
      actions,
    };
  }, [snap, session, authReady, userId, snapState, loadError, refresh, actions]);

  return (
    <StoreContext.Provider value={value}>
      <ToastContext.Provider value={toast}>
        {children}
        <div className="pointer-events-none fixed inset-x-0 bottom-4 z-[100] flex flex-col items-center gap-2 px-4" aria-live="polite" role="status">
          {toasts.map((t) => (
            <div
              key={t.id}
              className={`animate-fade-up pointer-events-auto max-w-md rounded-xl px-4 py-3 text-sm font-semibold shadow-pop ${
                t.tone === "error" ? "bg-red-600 text-white" : t.tone === "info" ? "bg-brand-700 text-white" : "bg-navy-900 text-white"
              }`}
            >
              {t.message}
            </div>
          ))}
        </div>
      </ToastContext.Provider>
    </StoreContext.Provider>
  );
}

export const useStore = () => {
  const ctx = useContext(StoreContext);
  if (!ctx) throw new Error("useStore harus dipakai di dalam StoreProvider");
  return ctx;
};
export const useToast = () => useContext(ToastContext);
