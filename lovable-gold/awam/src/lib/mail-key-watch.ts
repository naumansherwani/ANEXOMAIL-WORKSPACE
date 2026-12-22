/**
 * The mail key record, checked on the person's OWN device (SQL E261, 22 Dec 2026; his words: "User ka device record khud jaanche: YEH PROPOSED KI JAGA HAAN HAI",
 * "YEH FORAN BANDH HOGI 2MIN MAX RAKHO"). Shared by the Business Premium screen and the Business Max screen; the two screens themselves are separate files.
 *
 * PROOF ON THIS DEVICE, five checks, each with its own answer; one failed check stops the rest and no tick is shown:
 *   1. the line names THIS mailbox (SHA-256 of the address) and THIS key, and chained to the line before it hashes to the SHA-256 AND SHA-512 the database wrote;
 *   2. the RFC 9162 inclusion proof leads from the line to the root of the SIGNED head of the key log;
 *   3. the head text is the fixed text, its SHA-512 is the one stored, and the Ed25519 signature of the engine verifies;
 *   4. the ML-DSA-65 (post-quantum) signature verifies too; one alone is never enough, and a signature dated in the future is refused;
 *   5. THIS DEVICE IS A WITNESS: it keeps the newest head it checked and asks the RFC 9162 consistency proof from that head to the newer one, so it sees for itself
 *      that nothing was removed or rewritten. A server that shows a SHORTER record is refused.
 * KEY WATCH: the device remembers the fingerprint of the person's key and compares it with what the world is given. A difference is a red alert.
 * FRESH ANSWERS: an answer that hands out a key carries its own time and lives two minutes at most (Business Max: thirty seconds); an older answer is never used.
 * The kernel (Rust WASM) does every hash and both signature checks. The doors are engine only (server/rust/dnsauth_glue.rs) and travel the signed mail. road.
 */
import { rpc } from "@/lib/rpc";
import { getKernel } from "@/lib/kernel/boot";
import type { Kernel } from "@/lib/kernel/kernel";
import { statementKeys, type AnswerKeys } from "@/lib/answer-verify";
import { consistencyOk, inclusionOk } from "@/lib/meeting-record";

export const KEY_LOG_HEAD_PATH = "/mail-key-log-head";
export const KEY_LOG_HEAD_DOMAIN = "anexo-mail-key-log-head-v1";
export const KEY_LOG_LINE_DOMAIN = "anexo-mail-key-log-v1";
export const CONTACT_CODE_DOMAIN = "anexo-contact-code-v1";
/** His word: a key answer is never used after two minutes, whatever the server says. */
export const ANSWER_LIFE_CAP_S = 120;
export const FUTURE_SKEW_S = 300;

export type KeyLogHead = { tree_size: number; root: string; last512: string; head512: string; sig: string; kid: string; nonce: string; path: string; text: string; ledger_seq?: number };
export type KeyLine = {
  seq: number; index: number; kind: string; addr256: string; ver: number; fp: string; key256: string; key512: string; text: string;
  prev256: string; h256: string; prev512: string; h512: string; path: string[] | null; head: KeyLogHead | null;
};
export type WatchAlert = { id: string; seen_fp: string; world_fp: string; at: string };
export type HistoryLine = { ver: number; kind: string; fp: string; seq: number; at: string; reason: string | null };
export type WatchAnswer = {
  ok: boolean; reason?: string; plan: string; advised_strength: "standard" | "highest"; address: string; mine: boolean; world_fp: string; key_id: string | null; ver: number;
  as_of: number; matches: boolean | null; alerts: WatchAlert[]; log_agrees: boolean; line: KeyLine | null; history: HistoryLine[];
};
export type FreshAnswer = { ok: boolean; reason?: string; fp: string; key: string; key256: string; key512: string; ver: number; as_of: number; max_age_s: number; expires: number; line: KeyLine | null };
export type LogConsistency = { ok: boolean; reason?: string; same?: boolean; first: number; second: number; first_root: string; second_root: string; proof: string[] };
export type SeenHead = { size: number; root: string };
export type StepState = "ok" | "fail" | "skip";
export type ProofResult = { ok: boolean; steps: [StepState, StepState, StepState, StepState, StepState]; reason: string | null; witness: "first_look" | "same" | "grown" | null };

export const PROOF_STEPS: readonly [string, string][] = [
  ["The line follows the line before it", "SHA-256 and SHA-512 chain, for this mailbox and this key"],
  ["The line is inside the signed record", "inclusion proof, RFC 9162"],
  ["First signature", "Ed25519"],
  ["Second signature", "ML-DSA-65, post-quantum"],
  ["Nothing was removed since your last look", "this device keeps what it saw and compares"],
];

const enc = new TextEncoder();
const HEX64 = /^[0-9a-f]{64}$/;
const HEX128 = /^[0-9a-f]{128}$/;
const KID = /^[0-9a-f]{16}$/;
const DEC = /^[1-9][0-9]{0,14}$/;
type FullKernel = Pick<Kernel, "sha256Bytes" | "answerVerify"> & Partial<Pick<Kernel, "sha512Bytes">>;
type Keys = Pick<AnswerKeys, "edPub" | "pqPub" | "kid">;

/** The head text the engine signs (equal to SQL pqc_head_text261 and dnsauth_core pqc_log_head_text). */
export function keyLogHeadText(size: number, root: string, last512: string): string {
  return `${KEY_LOG_HEAD_DOMAIN}\n${size}\n${root}\n${last512}`;
}

/** Check 1: the line is about THIS address and carries the fields it shows; SHA-256 AND SHA-512 recompute. `wantFp` = the key the line must name (null = any). */
export function keyLineOk(k: FullKernel, address: string, l: KeyLine | null, wantFp: string | null): boolean {
  if (!l || !k.sha512Bytes || !HEX64.test(l.prev256) || !HEX64.test(l.h256) || !HEX128.test(l.prev512) || !HEX128.test(l.h512)) return false;
  if (!Number.isInteger(l.seq) || l.seq < 1 || l.index !== l.seq - 1 || !Number.isInteger(l.ver) || l.ver < 1) return false;
  if (!HEX64.test(l.fp) || !HEX64.test(l.key256) || !HEX128.test(l.key512)) return false;
  if (l.addr256 !== k.sha256Bytes(enc.encode(address.trim().toLowerCase()))) return false;
  // REVIEW FIX: "none" = the world is given no key, so the newest line may NOT say active (a stale active line can never pass as a revoked key)
  if (wantFp === "none") {
    if (l.kind === "key.active") return false;
  } else if (wantFp !== null && (l.fp !== wantFp || l.kind !== "key.active")) return false;
  if (typeof l.text !== "string" || !l.text.startsWith(`${KEY_LOG_LINE_DOMAIN}\n${l.seq}\n${l.kind}\n${l.addr256}\n${l.ver}\n${l.fp}\n${l.key256}\n${l.key512}\n`)) return false;
  if (!/^[0-9]{1,16}$/.test(l.text.split("\n")[8] ?? "") || l.text.split("\n").length !== 9) return false;
  return k.sha256Bytes(enc.encode(`${l.prev256}\n${l.text}`)) === l.h256 && k.sha512Bytes(enc.encode(`${l.prev512}\n${l.text}`)) === l.h512;
}

/** Checks 3 and 4: 0 = both signatures hold; 3 = the head or the Ed25519 signature failed; 4 = the ML-DSA-65 signature failed. */
export function keyHeadCheck(k: FullKernel, keys: Keys | null, l: KeyLine, nowS: number): 0 | 3 | 4 {
  const h = l.head;
  if (!keys || !h || !k.sha512Bytes || !HEX64.test(h.root) || !HEX128.test(h.last512) || h.path !== KEY_LOG_HEAD_PATH || h.nonce !== h.root.slice(0, 32)) return 3;
  if (!Number.isInteger(h.tree_size) || h.tree_size < l.seq) return 3;
  if (h.text !== keyLogHeadText(h.tree_size, h.root, h.last512) || k.sha512Bytes(enc.encode(h.text)) !== h.head512) return 3;
  const parts = (h.sig ?? "").split(".");
  if (parts.length !== 5 || parts[0] !== "v1" || !KID.test(parts[1] ?? "") || parts[1] !== h.kid || parts[1] !== keys.kid || !DEC.test(parts[2] ?? "")) return 3;
  const ts = Number(parts[2]);
  if (ts > nowS + FUTURE_SKEW_S) return 3;
  const code = k.answerVerify({ edPub: keys.edPub, pqPub: keys.pqPub, method: "STATEMENT", path: KEY_LOG_HEAD_PATH, nonce: h.nonce, nowS: ts, skewS: 1, body: enc.encode(h.text), header: h.sig });
  return code === 0 ? 0 : code === 7 || code === 8 ? 4 : 3;
}

/** Check 5: the head this device kept is a prefix of the head it sees now. */
export function keyWitness(k: FullKernel, seen: SeenHead | null, h: KeyLogHead, c: LogConsistency | null): "first_look" | "same" | "grown" | null {
  if (!seen) return "first_look";
  if (seen.size === h.tree_size) return seen.root === h.root ? "same" : null;
  if (seen.size > h.tree_size || !c || c.ok !== true || c.first !== seen.size || c.second !== h.tree_size || c.first_root !== seen.root || c.second_root !== h.root) return null;
  return consistencyOk(k, c.first, c.second, c.first_root, c.second_root, c.proof) ? "grown" : null;
}

/** The five checks in order; the first failure stops the rest ("Not checked"). */
export function keyProof(k: FullKernel, keys: Keys | null, address: string, l: KeyLine | null, wantFp: string | null, nowS: number, seen: SeenHead | null, c: LogConsistency | null): ProofResult {
  const steps: ProofResult["steps"] = ["skip", "skip", "skip", "skip", "skip"];
  const stop = (i: number, reason: string): ProofResult => {
    steps[i] = "fail";
    return { ok: false, steps, reason, witness: null };
  };
  if (!keyLineOk(k, address, l, wantFp) || !l) return stop(0, "hash");
  steps[0] = "ok";
  if (!l.head || !l.path) return stop(1, "not_signed_yet");
  if (!inclusionOk(k, l.h256, l.index, l.head.tree_size, l.head.root, l.path)) return stop(1, "proof");
  steps[1] = "ok";
  const sig = keyHeadCheck(k, keys, l, nowS);
  if (sig === 3) return stop(2, keys ? "signature" : "keys");
  steps[2] = "ok";
  if (sig === 4) return stop(3, "signature");
  steps[3] = "ok";
  const witness = keyWitness(k, seen, l.head, c);
  if (!witness) return stop(4, "history");
  steps[4] = "ok";
  return { ok: true, steps, reason: null, witness };
}

export function proofWords(p: ProofResult | null): string {
  if (!p) return "Checking the record of your key...";
  if (p.ok) return p.witness === "first_look" ? "All five checks passed on this device. This device now keeps this record and compares it next time." : "All five checks passed on this device. Nothing was changed since your last look.";
  if (p.reason === "not_signed_yet") return "The record is being signed. Please try again in a moment.";
  if (p.reason === "history") return "The record on the server does not continue the one this device saw before. No tick is shown. Write to resolved@anexomail.com and keep this screen.";
  return "The check stopped. No tick is shown. Write to resolved@anexomail.com and keep this screen.";
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// FRESH ANSWERS: two minutes at most, whatever the server says
// ------------------------------------------------------------------------------------------------------------------------------------------------
/** true only while a key answer may still be used on this device. */
export function freshUsable(a: Pick<FreshAnswer, "ok" | "as_of" | "max_age_s" | "expires"> | null, nowS: number): boolean {
  if (!a || a.ok !== true || !Number.isInteger(a.as_of) || !Number.isInteger(a.max_age_s) || a.max_age_s < 1) return false;
  const life = Math.min(a.max_age_s, ANSWER_LIFE_CAP_S);
  if (a.expires !== a.as_of + a.max_age_s || a.as_of > nowS + FUTURE_SKEW_S) return false;
  return nowS < a.as_of + life;
}

function b64Bytes(s: string): Uint8Array | null {
  try {
    return Uint8Array.from(atob(s.replace(/\s+/g, "")), (c) => c.charCodeAt(0));
  } catch {
    return null;
  }
}

/** A sender's device before it uses a key: the answer is still fresh, the key bytes are the bytes the signed record names, and the record itself holds. */
export function freshAnswerOk(k: FullKernel, keys: Keys | null, address: string, a: FreshAnswer | null, nowS: number): boolean {
  if (!a || !freshUsable(a, nowS) || !k.sha512Bytes || !a.line || a.line.ver !== a.ver) return false;
  const bytes = b64Bytes(a.key ?? "");
  if (!bytes || k.sha256Bytes(bytes) !== a.key256 || k.sha512Bytes(bytes) !== a.key512 || a.line.key256 !== a.key256 || a.line.key512 !== a.key512) return false;
  return keyProof(k, keys, address, a.line, a.fp, nowS, null, null).ok;
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// KEY WATCH and the contact code
// ------------------------------------------------------------------------------------------------------------------------------------------------
export type WatchState = "no_key" | "first_look" | "matches" | "changed";
/** What the watch says: `remembered` = the fingerprint this device kept ("" = nothing kept yet). */
export function watchState(remembered: string, worldFp: string): WatchState {
  // REVIEW FIX: a key this device saw REVOKED is remembered as "none"; a key that appears afterwards without the owner is a change, never a silent first look
  if (remembered === "none") return worldFp === "none" ? "no_key" : "changed";
  if (!HEX64.test(remembered)) return worldFp === "none" ? "no_key" : "first_look";
  return remembered === worldFp ? "matches" : "changed";
}

/** Twelve groups of five digits that two people read to each other (equal to SQL pqc_contact_code261); the same on both sides. null = no code. */
export function contactCode(k: FullKernel, a: string, b: string): string | null {
  let lo = (a ?? "").toLowerCase();
  let hi = (b ?? "").toLowerCase();
  if (!HEX64.test(lo) || !HEX64.test(hi) || lo === hi || !k.sha512Bytes) return null;
  if (lo > hi) [lo, hi] = [hi, lo];
  const h = k.sha512Bytes(enc.encode(`${CONTACT_CODE_DOMAIN}\n${lo}\n${hi}`));
  const out: string[] = [];
  for (let i = 0; i < 12; i++) {
    let v = 0;
    for (let j = 0; j < 5; j++) v = v * 256 + parseInt(h.slice((i * 5 + j) * 2, (i * 5 + j) * 2 + 2), 16);
    out.push(String(v % 100000).padStart(5, "0"));
  }
  return out.join(" ");
}

/** A fingerprint in groups of four, as the screen shows it. */
export function fpGroups(fp: string): string {
  return (fp.match(/.{1,4}/g) ?? []).join(" ");
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// what this device keeps (a per-browser convenience; without it every look is a first look, never an error)
// ------------------------------------------------------------------------------------------------------------------------------------------------
const HEAD_KEY = "ax.mailkey.loghead";
const fpKey = (addr256: string) => `ax.mailkey.fp.${addr256}`;
function safeStore(): Storage | null {
  try {
    return typeof localStorage === "undefined" ? null : localStorage;
  } catch {
    return null;
  }
}
export function readSeenHead(store: Pick<Storage, "getItem"> | null = safeStore()): SeenHead | null {
  try {
    const v = JSON.parse(store?.getItem(HEAD_KEY) ?? "null") as SeenHead | null;
    return v && Number.isInteger(v.size) && v.size >= 1 && HEX64.test(v.root) ? v : null;
  } catch {
    return null;
  }
}
export function writeSeenHead(h: SeenHead, store: Pick<Storage, "setItem"> | null = safeStore()): void {
  try {
    store?.setItem(HEAD_KEY, JSON.stringify({ size: h.size, root: h.root }));
  } catch {
    /* a browser without storage starts fresh next time */
  }
}
export function readKeptFp(addr256: string, store: Pick<Storage, "getItem"> | null = safeStore()): string {
  try {
    const v = store?.getItem(fpKey(addr256)) ?? "";
    return HEX64.test(v) || v === "none" ? v : "";
  } catch {
    return "";
  }
}
export function writeKeptFp(addr256: string, fp: string, store: Pick<Storage, "setItem" | "removeItem"> | null = safeStore()): void {
  try {
    if (HEX64.test(fp) || fp === "none") store?.setItem(fpKey(addr256), fp);
    else store?.removeItem(fpKey(addr256));
  } catch {
    /* nothing kept */
  }
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// the doors (engine only, on the signed road)
// ------------------------------------------------------------------------------------------------------------------------------------------------
export type KeyMailbox = { address_id: string; address: string; mine: boolean; key: { id: string; fp: string; primary: string; published: string; ledger_seq: number } | null; history: number };
export type KeyList = { ok: boolean; entitled: boolean; manager: boolean; mailboxes: KeyMailbox[] };
export const fetchKeyList = () => rpc<KeyList>("mail.pqc.list", {});
export const fetchWatch = (address_id: string, seen_fp: string) => rpc<WatchAnswer>("mail.pqc.watch", { address_id, seen_fp });
export const fetchLogConsistency = (first: number, second: number) => rpc<LogConsistency>("mail.pqc.consistency", { first: String(first), second: String(second) });
export const answerAlert = (alert_id: string, answer: "it_was_me" | "not_me") => rpc<{ ok: boolean; answer: string }>("mail.pqc.answer", { alert_id, answer });
export const publishKey = (address_id: string, key: string) => rpc<{ ok: boolean; fp: string; primary?: string; unchanged?: boolean }>("mail.pqc.publish", { address_id, key });
export const revokeKey = (key_id: string, reason: string) => rpc<{ ok: boolean; fp: string }>("mail.pqc.revoke", { key_id, reason });
export const fetchFreshKey = (address: string) => rpc<FreshAnswer>("mail.pqc.lookup", { address });

/** A public key file as base64 for the publish door: a binary file is encoded, an armored (.asc) file gives its body. A file that holds a private key is refused here already. */
export function keyFileBase64(bytes: Uint8Array): { key: string | null; reason: string | null } {
  if (bytes.length < 64 || bytes.length > 65_536) return { key: null, reason: "This file is not a public key file." };
  const head = new TextDecoder("utf-8", { fatal: false }).decode(bytes.slice(0, 64));
  if (head.includes("PRIVATE KEY")) return { key: null, reason: "This file holds a private key. Upload only the public key. Your private key must stay on your device." };
  if (head.startsWith("-----BEGIN PGP PUBLIC KEY BLOCK-----")) {
    const text = new TextDecoder().decode(bytes);
    const body = text.split(/\r?\n/).filter((l) => l && !l.startsWith("-----") && !l.includes(":") && !l.startsWith("=")).join("");
    return /^[A-Za-z0-9+/=]+$/.test(body) ? { key: body, reason: null } : { key: null, reason: "This file is not a public key file." };
  }
  let bin = "";
  for (const b of bytes) bin += String.fromCharCode(b);
  return { key: btoa(bin), reason: null };
}

/** One look of the watch and one run of the proof for a mailbox. Any failure on the way = no tick. A passed proof moves this device's kept head forward. */
export type MailKeyLook = { watch: WatchAnswer | null; proof: ProofResult | null; kept: string; state: WatchState | null; addr256: string };
export async function checkMailKey(addressId: string, address: string): Promise<MailKeyLook> {
  try {
    const k = await getKernel();
    if (!k) return { watch: null, proof: null, kept: "", state: null, addr256: "" };
    const addr256 = k.sha256Bytes(enc.encode(address.trim().toLowerCase()));
    const kept = readKeptFp(addr256);
    // the server takes only a fingerprint or nothing; "none" stays on this device and the device itself says changed
    const [keys, watch] = await Promise.all([statementKeys(), fetchWatch(addressId, kept === "none" ? "" : kept)]);
    if (watch?.ok !== true) return { watch: null, proof: null, kept, state: null, addr256 };
    const state = watchState(kept, watch.world_fp);
    // the first look of the OWNER's device: it now remembers the key the world is given
    if (state === "first_look" && watch.mine) writeKeptFp(addr256, watch.world_fp);
    if (!watch.line) return { watch, proof: null, kept, state, addr256 };
    const seen = readSeenHead();
    const head = watch.line.head;
    const cons = seen && head && seen.size < head.tree_size ? await fetchLogConsistency(seen.size, head.tree_size).catch(() => null) : null;
    let proof = keyProof(k, keys, address, watch.line, watch.world_fp, Math.floor(Date.now() / 1000), seen, cons);
    // REVIEW FIX: the server's own word that the log and the directory disagree is never shown as a tick
    if (watch.log_agrees === false) proof = { ok: false, steps: ["fail", "skip", "skip", "skip", "skip"], reason: "log", witness: null };
    if (proof.ok && head) writeSeenHead({ size: head.tree_size, root: head.root });
    return { watch, proof, kept, state, addr256 };
  } catch {
    return { watch: null, proof: null, kept: "", state: null, addr256: "" };
  }
}

/** KEY WATCH AT EVERY SIGN-IN (demo v2 approved, line 27): true when the owner must be told (red alert): the key changed behind his back, an alert is open, or the record failed. */
export function watchNeedsOwner(look: MailKeyLook): boolean {
  if (!look.watch || !look.watch.mine) return false;
  if (look.state === "changed") return true;
  if (look.watch.alerts.length > 0) return true;
  return look.proof !== null && !look.proof.ok && look.proof.reason !== "not_signed_yet";
}

/** The receipt as text the person can keep. */
export function keyReceiptFile(address: string, l: KeyLine): string {
  return JSON.stringify({ kind: "anexomail-mail-key-receipt", version: 1, alg: "ed25519+ml-dsa-65", rule: "both_must_verify", address,
    line: { seq: l.seq, text: l.text, prev256: l.prev256, h256: l.h256, prev512: l.prev512, h512: l.h512 }, proof: { index: l.index, path: l.path }, head: l.head }, null, 2);
}
