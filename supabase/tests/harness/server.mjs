// Server tiruan Supabase untuk uji lokal: Auth (GoTrue), REST /rpc (PostgREST), Storage — di atas PGlite.
// Menjalankan migrasi sungguhan, sehingga aturan keamanan yang diuji sama dengan di produksi.
// Jalankan: node supabase/tests/harness/server.mjs   (port 54321)
import http from "node:http";
import crypto from "node:crypto";
import { openDb } from "./db.mjs";

const PORT = Number(process.env.PORT || 54321);
const db = await openDb();
const refreshStore = new Map(); // refresh_token -> user id
const objects = new Map(); // "bucket/path" -> Buffer
let lock = Promise.resolve();
const serial = (fn) => (lock = lock.then(fn, fn));

const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
const makeJwt = (user) => `${b64({ alg: "HS256", typ: "JWT" })}.${b64({ sub: user.id, email: user.email, role: "authenticated", aud: "authenticated", exp: Math.floor(Date.now() / 1000) + 3600 })}.sig`;
const subOf = (req) => {
  const m = /^Bearer (.+)$/.exec(req.headers.authorization || "");
  if (!m) return null;
  const parts = m[1].split(".");
  if (parts.length !== 3) return null;
  try { const p = JSON.parse(Buffer.from(parts[1], "base64url").toString()); return p.sub || null; } catch { return null; }
};

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, apikey, content-type, x-client-info, prefer, accept-profile, content-profile, x-supabase-api-version, cache-control, x-upsert",
  "access-control-allow-methods": "GET, POST, PUT, DELETE, OPTIONS",
  "access-control-expose-headers": "content-range",
};
const send = (res, status, body, extra = {}) => {
  res.writeHead(status, { ...cors, "content-type": "application/json", ...extra });
  res.end(body === undefined ? "" : JSON.stringify(body));
};
const readBody = (req) => new Promise((resolve) => { const c = []; req.on("data", (d) => c.push(d)); req.on("end", () => resolve(Buffer.concat(c))); });

const userRow = async (id) => (await db.query(`select id, email, raw_app_meta_data, raw_user_meta_data, created_at from auth.users where id = $1`, [id])).rows[0];
const userJson = (u) => ({ id: u.id, aud: "authenticated", role: "authenticated", email: u.email, email_confirmed_at: new Date().toISOString(), app_metadata: u.raw_app_meta_data || {}, user_metadata: u.raw_user_meta_data || {}, identities: [{ id: u.id, provider: "email" }], created_at: new Date(u.created_at).toISOString() });
const session = (u) => {
  const refresh = crypto.randomBytes(12).toString("hex");
  refreshStore.set(refresh, u.id);
  return { access_token: makeJwt(u), token_type: "bearer", expires_in: 3600, expires_at: Math.floor(Date.now() / 1000) + 3600, refresh_token: refresh, user: userJson(u) };
};

async function asRole(uid, fn) {
  await db.exec("begin");
  try {
    await db.exec(`set local role ${uid ? "authenticated" : "anon"}`);
    await db.query(`select set_config('request.jwt.claim.sub', $1, true)`, [uid || ""]);
    const out = await fn();
    await db.exec("commit");
    return out;
  } catch (e) { await db.exec("rollback"); throw e; }
}

const pgError = (e) => ({ code: e.code || "P0001", message: e.message, details: e.detail || null, hint: e.hint || null });
const httpFor = (code) => (code === "42501" ? 403 : code === "28000" ? 401 : 400);

async function handle(req, res) {
  const url = new URL(req.url, `http://localhost:${PORT}`);
  const p = url.pathname;
  if (req.method === "OPTIONS") { res.writeHead(204, cors); return res.end(); }
  const raw = await readBody(req);
  const isJson = (req.headers["content-type"] || "").includes("json");
  const body = isJson && raw.length ? JSON.parse(raw.toString()) : {};

  /* ---------- Auth ---------- */
  if (p === "/auth/v1/token") {
    const grant = url.searchParams.get("grant_type");
    if (grant === "password") {
      const r = await db.query(`select id from auth.users where lower(email) = lower($1) and encrypted_password = extensions.crypt($2, encrypted_password)`, [body.email || "", body.password || ""]);
      if (!r.rows[0]) return send(res, 400, { code: 400, error_code: "invalid_credentials", msg: "Invalid login credentials" });
      return send(res, 200, session(await userRow(r.rows[0].id)));
    }
    if (grant === "refresh_token") {
      const id = refreshStore.get(body.refresh_token);
      if (!id) return send(res, 400, { code: 400, error_code: "refresh_token_not_found", msg: "Invalid Refresh Token" });
      return send(res, 200, session(await userRow(id)));
    }
  }
  if (p === "/auth/v1/signup") {
    const email = String(body.email || "").trim().toLowerCase();
    if (String(body.password || "").length < 8) return send(res, 422, { code: 422, error_code: "weak_password", msg: "Password should be at least 8 characters." });
    const dup = await db.query(`select id from auth.users where lower(email) = $1`, [email]);
    if (dup.rows[0]) { const u = userJson(await userRow(dup.rows[0].id)); return send(res, 200, { ...u, identities: [] }); }
    try {
      const r = await db.query(
        `insert into auth.users (email, encrypted_password, raw_user_meta_data, raw_app_meta_data) values ($1, extensions.crypt($2, extensions.gen_salt('bf')), $3::jsonb, '{"provider":"email"}'::jsonb) returning id`,
        [email, body.password, JSON.stringify(body.data || {})],
      );
      return send(res, 200, session(await userRow(r.rows[0].id)));
    } catch { return send(res, 500, { code: 500, error_code: "unexpected_failure", msg: "Database error saving new user" }); }
  }
  if (p === "/auth/v1/user") {
    const uid = subOf(req);
    if (!uid) return send(res, 401, { code: 401, msg: "invalid JWT" });
    if (req.method === "PUT" && body.password) {
      await db.query(`update auth.users set encrypted_password = extensions.crypt($2, extensions.gen_salt('bf')) where id = $1`, [uid, body.password]);
    }
    return send(res, 200, userJson(await userRow(uid)));
  }
  if (p === "/auth/v1/logout") { res.writeHead(204, cors); return res.end(); }
  if (p === "/auth/v1/recover") { globalThis.__recover = (globalThis.__recover || 0) + 1; return send(res, 200, {}); }

  /* ---------- REST: rpc ---------- */
  const m = /^\/rest\/v1\/rpc\/([a-z_0-9]+)$/.exec(p);
  if (m && req.method === "POST") {
    const fn = m[1];
    const uid = subOf(req);
    const keys = Object.keys(body);
    const args = keys.map((k, i) => `${k} => $${i + 1}`).join(", ");
    const vals = keys.map((k) => (body[k] !== null && typeof body[k] === "object" ? JSON.stringify(body[k]) : body[k]));
    try {
      const r = await asRole(uid, () => db.query(`select public.${fn}(${args}) as r`, vals));
      const v = r.rows[0]?.r;
      return send(res, 200, v === undefined ? null : v);
    } catch (e) { return send(res, httpFor(e.code), pgError(e)); }
  }

  /* ---------- Storage ---------- */
  let sm;
  if ((sm = /^\/storage\/v1\/object\/ktm\/(.+)$/.exec(p)) && req.method === "POST") {
    const uid = subOf(req);
    const name = decodeURIComponent(sm[1]);
    try {
      await asRole(uid, () => db.query(`insert into storage.objects (bucket_id, name, owner, metadata) values ('ktm', $1, $2, $3::jsonb)`, [name, uid, JSON.stringify({ size: raw.length, mimetype: req.headers["content-type"] })]));
      objects.set(`ktm/${name}`, raw);
      return send(res, 200, { Key: `ktm/${name}`, Id: crypto.randomUUID() });
    } catch (e) { return send(res, 403, { statusCode: "403", error: "Unauthorized", message: "new row violates row-level security policy" }); }
  }
  if ((sm = /^\/storage\/v1\/object\/list\/ktm$/.exec(p)) && req.method === "POST") {
    const uid = subOf(req);
    const prefix = String(body.prefix || "");
    const r = await asRole(uid, () => db.query(`select name from storage.objects where bucket_id = 'ktm' and name like $1 order by created_at desc limit 10`, [`${prefix}/%`]));
    return send(res, 200, r.rows.map((x) => ({ name: x.name.slice(prefix.length + 1) })));
  }
  if ((sm = /^\/storage\/v1\/object\/sign\/ktm\/(.+)$/.exec(p)) && req.method === "POST") {
    const uid = subOf(req);
    const name = decodeURIComponent(sm[1]);
    const r = await asRole(uid, () => db.query(`select 1 from storage.objects where bucket_id = 'ktm' and name = $1`, [name]));
    if (!r.rows[0]) return send(res, 400, { statusCode: "404", error: "not_found", message: "Object not found" });
    return send(res, 200, { signedURL: `/object/sign/ktm/${name}?token=test` });
  }

  /* ---------- Hook uji ---------- */
  if (p === "/__test/reset-recover") { const n = globalThis.__recover || 0; return send(res, 200, { recoverCalls: n }); }
  send(res, 404, { message: "not found", path: p });
}

http.createServer((req, res) => {
  serial(() => handle(req, res)).catch((e) => { console.error("server error", e); try { send(res, 500, { message: String(e.message || e) }); } catch {} });
}).listen(PORT, "127.0.0.1", () => console.log(`Supabase tiruan siap di http://127.0.0.1:${PORT}`));
