/**
 * AWAM AW-PQC N2: the mail key made ON THIS DEVICE and a locked mail opened ON THIS DEVICE (Business Premium and Business Max).
 * His word 23 Dec 2026 00:37 PKT ("JAHAN JAHAN PE NAHI LIKHA HAI YEH EK EK WORD MUJHE CHAIYE HAIN CODE KE ANDAR"); approved demo v3 words:
 * "This mail is locked", "Only you can open it, here on this device", "Open this mail", "Opened on this device".
 *
 * - The ONE awam kernel (module mailkey@1, pinned by SHA-256) makes the RFC 9980 key from 64 random bytes of crypto.getRandomValues
 *   and opens a locked mail. It is the same Rust as the engine (server/rust/pqckey_core.rs, pqclock_core.rs).
 * - Only the PUBLIC key leaves the device (publishKey, checked again by the engine N3 and the database E260).
 * - The secret subkey stays on this device in IndexedDB, wrapped with AES-256-GCM by a NON-EXTRACTABLE WebCrypto key (also kept in IndexedDB): a script
 *   that reads the storage gets only the wrapped bytes, never the key that unwraps them.
 * - No technology word on the customer screen; plain words only.
 */
import { getKernel } from "@/lib/kernel/boot";
import type { Kernel } from "@/lib/kernel/kernel";

export type DeviceKey = { publicKey: Uint8Array; secretSubkey: Uint8Array; primaryFpr: string; subkeyFpr: string };
export type OpenedFile = { name: string; type: string; bytes: Uint8Array };
export type OpenedMail = { subject: string | null; text: string; files: OpenedFile[] };

// ------------------------------------------------------------------------------------------------------------------------------------------------
// pure parts (tested)
// ------------------------------------------------------------------------------------------------------------------------------------------------
const hex = (b: Uint8Array) => Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");

/** Splits the mailkey@1 make output: [u32 public_len][public][u32 secret_len][secret][32 primary fpr][32 subkey fpr]. null on any wrong length. */
export function splitMade(o: Uint8Array): DeviceKey | null {
  const dv = new DataView(o.buffer, o.byteOffset, o.byteLength);
  if (o.length < 8) return null;
  const pl = dv.getUint32(0);
  if (4 + pl + 4 > o.length) return null;
  const sl = dv.getUint32(4 + pl);
  if (8 + pl + sl + 64 !== o.length) return null;
  return {
    publicKey: o.slice(4, 4 + pl),
    secretSubkey: o.slice(8 + pl, 8 + pl + sl),
    primaryFpr: hex(o.slice(8 + pl + sl, 8 + pl + sl + 32)),
    subkeyFpr: hex(o.slice(8 + pl + sl + 32)),
  };
}

export const ARMOR_BEGIN = "-----BEGIN PGP MESSAGE-----";
const ARMOR_END = "-----END PGP MESSAGE-----";

/** true when a mail body is a locked mail (pure). */
export function isLockedBody(body: string | null | undefined): boolean {
  return typeof body === "string" && body.includes(ARMOR_BEGIN) && body.includes(ARMOR_END);
}

/** The binary of an armored message (pure). Header lines (with ':') and a CRC line ('=') are skipped. null when it is not one. */
export function dearmor(text: string): Uint8Array | null {
  const a = text.indexOf(ARMOR_BEGIN);
  const b = text.indexOf(ARMOR_END);
  if (a < 0 || b < a) return null;
  const lines = text.slice(a + ARMOR_BEGIN.length, b).split(/\r?\n/).map((l) => l.trim());
  const body = lines.filter((l) => l && !l.includes(":") && !l.startsWith("=")).join("");
  if (!/^[A-Za-z0-9+/]+={0,2}$/.test(body)) return null;
  try {
    const bin = atob(body);
    const out = new Uint8Array(bin.length);
    for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
    return out;
  } catch {
    return null;
  }
}

function b64ToBytes(s: string): Uint8Array {
  const bin = atob(s.replace(/\s+/g, ""));
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

/** RFC 2047 encoded words (only B and Q, UTF-8) back to text (pure). */
function decodeWords(v: string): string {
  return v.replace(/=\?utf-8\?([bq])\?([^?]*)\?=/gi, (_m, kind: string, data: string) => {
    try {
      if (kind.toLowerCase() === "b") return new TextDecoder().decode(b64ToBytes(data));
      const bytes = data.replace(/_/g, " ").replace(/=([0-9a-f]{2})/gi, (_x, h: string) => String.fromCharCode(parseInt(h, 16)));
      return new TextDecoder().decode(Uint8Array.from(bytes, (c) => c.charCodeAt(0)));
    } catch {
      return data;
    }
  }).replace(/\?=\s+=\?/g, "");
}

function headers(block: string): Map<string, string> {
  const m = new Map<string, string>();
  const unfolded = block.replace(/\r?\n[ \t]+/g, " ");
  for (const line of unfolded.split(/\r?\n/)) {
    const i = line.indexOf(":");
    if (i > 0) m.set(line.slice(0, i).trim().toLowerCase(), line.slice(i + 1).trim());
  }
  return m;
}

function param(v: string, name: string): string | null {
  const star = new RegExp(`${name}\\*=UTF-8''([^;]+)`, "i").exec(v);
  if (star) {
    try {
      return decodeURIComponent(star[1].trim());
    } catch {
      /* fall through */
    }
  }
  const q = new RegExp(`${name}="([^"]*)"`, "i").exec(v) ?? new RegExp(`${name}=([^;\\s]+)`, "i").exec(v);
  return q ? q[1] : null;
}

/** The protected entity the engine locks (pqclock_core::protected_entity) back to subject, text and files (pure). A plain text lock is returned as text. */
export function parseOpened(bytes: Uint8Array): OpenedMail {
  const raw = new TextDecoder("utf-8", { fatal: false }).decode(bytes);
  if (!raw.startsWith("MIME-Version:")) return { subject: null, text: raw, files: [] };
  const split = raw.indexOf("\r\n\r\n");
  const head = headers(split < 0 ? raw : raw.slice(0, split));
  const subject = head.has("subject") ? decodeWords(head.get("subject") ?? "") : null;
  const boundary = param(head.get("content-type") ?? "", "boundary");
  if (!boundary || split < 0) return { subject, text: "", files: [] };
  const parts = raw.slice(split + 4).split(`--${boundary}`).slice(1);
  let text = "";
  const files: OpenedFile[] = [];
  for (const part of parts) {
    if (part.startsWith("--")) break;
    const p = part.replace(/^\r\n/, "");
    const cut = p.indexOf("\r\n\r\n");
    if (cut < 0) continue;
    const h = headers(p.slice(0, cut));
    const body = p.slice(cut + 4).replace(/\r\n$/, "");
    const data = (h.get("content-transfer-encoding") ?? "").toLowerCase() === "base64" ? b64ToBytes(body) : new TextEncoder().encode(body);
    const disp = h.get("content-disposition") ?? "";
    if (/attachment/i.test(disp)) {
      files.push({ name: param(disp, "filename") ?? "file", type: (h.get("content-type") ?? "application/octet-stream").split(";")[0].trim(), bytes: data });
    } else if (!text) {
      text = new TextDecoder().decode(data);
    }
  }
  return { subject, text, files };
}

/** Plain words for every refusal of the device file (no code on the screen). */
export function deviceWords(code: number | string): string {
  switch (code) {
    case 10:
    case "not_for_this_key":
      return "This mail was locked for another key. It can only be opened on the device that holds that key.";
    case 11:
    case 12:
      return "This locked mail is damaged or was changed on the way. It cannot be opened.";
    case 13:
    case "no_key":
      return "This device has no mail key yet. Make your mail key on this device in Settings, Mail security.";
    case 3:
      return "This mailbox address cannot carry a mail key.";
    case 4:
      return "The clock on this device looks wrong. Set the right time and try again.";
    case "no_storage":
      return "This browser does not let us keep the key on this device (private window or blocked site data). Use a normal window.";
    case "load":
      return "The mail key part could not be loaded. Check your connection and try again.";
    default:
      return "This could not be done on this device. Please try again.";
  }
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// the ONE awam kernel (Rule 52), module mailkey@1
// ------------------------------------------------------------------------------------------------------------------------------------------------
type MailKernel = Pick<Kernel, "mailkeyMake" | "mailkeyOpen">;

/** The site's kernel (pinned, loaded once). null when it can not run here. */
export function loadMailKey(): Promise<MailKernel | null> {
  return getKernel();
}

/** Makes the key with a loaded kernel (tested with the real file). */
export function makeWith(ex: MailKernel, address: string, seed: Uint8Array, createdS: number): DeviceKey | { error: number } {
  const addr = new TextEncoder().encode(address.trim().toLowerCase());
  const r = ex.mailkeyMake(seed, addr, createdS);
  if (!r) return { error: 1 };
  if (r.status !== 0) return { error: r.status };
  return splitMade(r.out) ?? { error: 1 };
}

/** Opens a locked mail with a loaded kernel and the secret subkey (tested with the real file). */
export function openWith(ex: MailKernel, locked: Uint8Array, secret: Uint8Array): OpenedMail | { error: number } {
  const r = ex.mailkeyOpen(locked, secret);
  if (!r) return { error: 1 };
  return r.status === 0 ? parseOpened(r.out) : { error: r.status };
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// keeping the secret on this device (IndexedDB + non-extractable AES-256-GCM)
// ------------------------------------------------------------------------------------------------------------------------------------------------
const DB = "anexo-mailkey";
type Kept = { address: string; subkeyFpr: string; primaryFpr: string; iv: Uint8Array; wrapped: ArrayBuffer; at: number };

function idb(): Promise<IDBDatabase> {
  return new Promise((res, rej) => {
    try {
      const r = indexedDB.open(DB, 1);
      r.onupgradeneeded = () => {
        r.result.createObjectStore("wrap");
        r.result.createObjectStore("keys", { keyPath: "address" });
      };
      r.onsuccess = () => res(r.result);
      r.onerror = () => rej(new Error("no_storage"));
    } catch {
      rej(new Error("no_storage"));
    }
  });
}
function tx<T>(db: IDBDatabase, store: string, mode: IDBTransactionMode, run: (s: IDBObjectStore) => IDBRequest<T>): Promise<T> {
  return new Promise((res, rej) => {
    const t = db.transaction(store, mode);
    const q = run(t.objectStore(store));
    q.onsuccess = () => res(q.result);
    q.onerror = () => rej(new Error("no_storage"));
  });
}
async function wrapKey(db: IDBDatabase): Promise<CryptoKey> {
  const have = await tx<CryptoKey | undefined>(db, "wrap", "readonly", (s) => s.get("k") as IDBRequest<CryptoKey | undefined>);
  if (have) return have;
  const k = await crypto.subtle.generateKey({ name: "AES-GCM", length: 256 }, false, ["encrypt", "decrypt"]);
  await tx(db, "wrap", "readwrite", (s) => s.put(k, "k"));
  return k;
}

export async function keepSecret(address: string, key: DeviceKey): Promise<void> {
  const db = await idb();
  const wk = await wrapKey(db);
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const wrapped = await crypto.subtle.encrypt({ name: "AES-GCM", iv, additionalData: new TextEncoder().encode(address) }, wk, key.secretSubkey as BufferSource);
  const row: Kept = { address: address.trim().toLowerCase(), subkeyFpr: key.subkeyFpr, primaryFpr: key.primaryFpr, iv, wrapped, at: Date.now() };
  await tx(db, "keys", "readwrite", (s) => s.put(row));
}

export async function keptKey(address: string): Promise<{ subkeyFpr: string; primaryFpr: string; secret: Uint8Array } | null> {
  try {
    const db = await idb();
    const a = address.trim().toLowerCase();
    const row = await tx<Kept | undefined>(db, "keys", "readonly", (s) => s.get(a) as IDBRequest<Kept | undefined>);
    if (!row) return null;
    const wk = await wrapKey(db);
    const plain = await crypto.subtle.decrypt({ name: "AES-GCM", iv: row.iv as BufferSource, additionalData: new TextEncoder().encode(a) }, wk, row.wrapped);
    return { subkeyFpr: row.subkeyFpr, primaryFpr: row.primaryFpr, secret: new Uint8Array(plain) };
  } catch {
    return null;
  }
}

/** The whole "make my key on this device" step: make, keep the secret here, and hand back the PUBLIC key (base64) for the publish door. */
export async function makeDeviceKey(address: string): Promise<{ ok: true; publicB64: string; primaryFpr: string } | { ok: false; reason: string }> {
  const ex = await loadMailKey();
  if (!ex) return { ok: false, reason: deviceWords("load") };
  const made = makeWith(ex, address, crypto.getRandomValues(new Uint8Array(64)), Math.floor(Date.now() / 1000));
  if ("error" in made) return { ok: false, reason: deviceWords(made.error) };
  try {
    await keepSecret(address, made);
  } catch {
    return { ok: false, reason: deviceWords("no_storage") };
  }
  made.secretSubkey.fill(0);
  let bin = "";
  for (const b of made.publicKey) bin += String.fromCharCode(b);
  return { ok: true, publicB64: btoa(bin), primaryFpr: made.primaryFpr };
}

/** Opens a locked mail body on this device for one of the person's own mailboxes. */
export async function openLockedMail(body: string, addresses: string[]): Promise<{ ok: true; mail: OpenedMail } | { ok: false; reason: string }> {
  const locked = dearmor(body);
  if (!locked) return { ok: false, reason: deviceWords(12) };
  const ex = await loadMailKey();
  if (!ex) return { ok: false, reason: deviceWords("load") };
  let sawKey = false;
  for (const a of addresses) {
    const k = await keptKey(a);
    if (!k) continue;
    sawKey = true;
    const r = openWith(ex, locked, k.secret);
    k.secret.fill(0);
    if (!("error" in r)) return { ok: true, mail: r };
    if (r.error !== 10) return { ok: false, reason: deviceWords(r.error) };
  }
  return { ok: false, reason: deviceWords(sawKey ? 10 : 13) };
}
