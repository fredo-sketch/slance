// Membuka Postgres lokal (PGlite), memasang tiruan skema Supabase, lalu menjalankan semua migrasi.
import { PGlite } from "@electric-sql/pglite";
import { pgcrypto } from "@electric-sql/pglite/contrib/pgcrypto";
import { readFileSync, readdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const migrationsDir = join(here, "..", "..", "migrations");

export async function openDb({ migrate = true } = {}) {
  const db = new PGlite({ extensions: { pgcrypto } });
  await db.exec(readFileSync(join(here, "stubs.sql"), "utf8"));
  if (migrate) {
    for (const f of readdirSync(migrationsDir).filter((x) => x.endsWith(".sql")).sort()) {
      try {
        await db.exec(readFileSync(join(migrationsDir, f), "utf8"));
      } catch (e) {
        throw new Error(`Migrasi ${f} gagal: ${e.message}`);
      }
    }
  }
  return db;
}

/** Jalankan fungsi sebagai pengguna tertentu (meniru PostgREST: set role + klaim JWT). */
export async function asUser(db, uid, fn) {
  await db.exec("begin");
  try {
    await db.exec(`set local role ${uid ? "authenticated" : "anon"}`);
    await db.query(`select set_config('request.jwt.claim.sub', $1, true)`, [uid || ""]);
    const out = await fn();
    await db.exec("commit");
    return out;
  } catch (e) {
    await db.exec("rollback");
    throw e;
  }
}
