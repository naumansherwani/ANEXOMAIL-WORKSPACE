// ADMIN DESK key directory screen (BL-48 Key Transparency, part 3 + 4), pure logic: no browser, no network, unit-tested. The checking itself (RFC 9162 proofs, Ed25519 signed head) is done by the Desk's own
// Rust WebAssembly kernel (kernel key_log_view); this file only turns the kernel's closed answer into plain words. Anything that is not exactly the agreed shape is "unavailable". No phase name on screen.
export type KeyLeaf = { no: number; kind: "publish" | "rotate" | "revoke"; local: string; algo: string; fp: string };
export type KeyLogView =
  | { state: "verified"; size: number; checked: number; of: number; all: boolean; hybrid: boolean; root_b64: string; leaves: KeyLeaf[] }
  | { state: "empty" } | { state: "refused"; why: string } | { state: "unavailable" } | { state: "forbidden" };
export const UNAVAILABLE: KeyLogView = { state: "unavailable" };
/** Most proofs one screen asks for; with a longer log the newest ones are checked and the line says so. */
export const MAX_SHOWN = 200;
const rec = (x: unknown): Record<string, unknown> | null => (x && typeof x === "object" && !Array.isArray(x) ? (x as Record<string, unknown>) : null);
const int = (x: unknown): number | null => (typeof x === "number" && Number.isInteger(x) && x >= 0 ? x : null);
const WORD = /^[A-Za-z0-9_.-]{1,64}$/;

/** The kernel's answer text -> a view. Any doubt = unavailable; a kernel refusal keeps only its closed word. */
export function parseKeyView(text: string): KeyLogView {
  let j: unknown; try { j = JSON.parse(text); } catch { return UNAVAILABLE; }
  const o = rec(j); if (!o) return UNAVAILABLE;
  if (o.state === "empty") return { state: "empty" };
  if (o.state === "refused") return typeof o.why === "string" && /^[a-z_]{3,40}$/.test(o.why) ? { state: "refused", why: o.why } : UNAVAILABLE;
  if (o.state !== "verified") return UNAVAILABLE;
  const size = int(o.size), checked = int(o.checked), of = int(o.of);
  if (size === null || checked === null || of === null || of !== size || checked > of || !Array.isArray(o.leaves) || o.leaves.length !== checked || o.all !== (checked === of) || typeof o.hybrid !== "boolean") return UNAVAILABLE;
  if (typeof o.root_b64 !== "string" || !/^[A-Za-z0-9+/]{43}=$/.test(o.root_b64)) return UNAVAILABLE;
  const leaves: KeyLeaf[] = [];
  for (const l of o.leaves) {
    const r = rec(l); if (!r) return UNAVAILABLE;
    const no = int(r.no);
    if (no === null || no < 1 || no > size || (r.kind !== "publish" && r.kind !== "rotate" && r.kind !== "revoke")) return UNAVAILABLE;
    if (typeof r.local !== "string" || typeof r.algo !== "string" || typeof r.fp !== "string" || !WORD.test(r.local) || !WORD.test(r.algo) || !WORD.test(r.fp)) return UNAVAILABLE;
    leaves.push({ no, kind: r.kind, local: r.local, algo: r.algo, fp: r.fp });
  }
  return { state: "verified", size, checked, of, all: checked === of, hybrid: o.hybrid, root_b64: o.root_b64, leaves };
}
/** The first line of the card. */
export function headline(v: Extract<KeyLogView, { state: "verified" }>): string {
  return v.all ? `Key log verified ${v.checked} of ${v.of} in this browser.` : `Key log verified ${v.checked} of ${v.of} (the newest ${v.checked}) in this browser.`;
}
export const WHY: Record<string, string> = {
  head_other_key: "The key log is signed by a key this browser does not trust.", bad_head_signature: "The signature on the key log is wrong.", head_other_log: "The key log belongs to another log.",
  head_not_canonical: "The signed head of the key log is malformed.", head_fields_differ: "The key log shows one head and signed another.", proof_failed: "A key in the log could not be proven to be in it.",
  proof_for_another_head: "A proof belongs to another version of the log.", proof_root_differs: "A proof leads to a different log than the signed one.", leaf_twice: "The log answered twice for the same entry.",
  leaf_not_canonical: "A key log entry is malformed.", log_shrank: "The key log is shorter than this browser saw before.", log_forked: "The key log changed without growing.",
  past_rewritten: "The key log changed an entry this browser saw before.", bad_pinned_key: "The Resolution Hub key in this browser is unusable.",
  pq_missing: "The key log lost its post-quantum signature, which this browser has relied on before.", bad_pq_signature: "The post-quantum signature on the key log is wrong.",
  pq_other_key: "The post-quantum signature comes from a key this browser does not trust.", pq_other_algorithm: "The post-quantum signature is of another kind than agreed.", bad_pinned_pq_key: "The post-quantum Resolution Hub key in this browser is unusable.",
};
/** The second line of the card: what kind of signature the head carries. */
export const SIGNED_TWICE = "Signed twice, with a classical and a post-quantum signature, and both were checked here.";
export const SIGNED_ONCE = "Classical signature only so far; the post-quantum signature is not switched on yet.";
export const REFUSED_FALLBACK = "The key log could not be trusted.";
export const WHAT = { publish: "published", rotate: "replaced", revoke: "withdrawn" } as const;
export const NOT_YOURS = "This is for the Chairman.";
export const NOTE = "Every key the company directory serves is one entry in a signed log. This browser checks the signature and every entry itself, and also that the log only ever grows.";
/** The address as staff know it: local part only (the mail domain is the company's own). */
export function addressOf(l: KeyLeaf, domain = "anexomail.com"): string { return `${l.local}@${domain}`; }
/** Newest first, for the list. */
export function newestFirst(v: Extract<KeyLogView, { state: "verified" }>): KeyLeaf[] { return [...v.leaves].sort((a, b) => b.no - a.no); }
/** Which entry numbers to ask proofs for: all when the log is short, else the newest MAX_SHOWN. */
export function wanted(size: number): number[] {
  if (!Number.isInteger(size) || size < 1) return [];
  const from = Math.max(1, size - MAX_SHOWN + 1); const out: number[] = []; for (let i = from; i <= size; i++) out.push(i); return out;
}
/** What this browser remembers of the last verified head (JSON text), or "" . Only a well-formed one is trusted. */
export function parsePrev(text: string | null): string {
  if (!text) return ""; let j: unknown; try { j = JSON.parse(text); } catch { return ""; }
  const o = rec(j); if (!o || Object.keys(o).length !== 2) return "";
  const s = int(o.size); return s !== null && s >= 1 && typeof o.root_b64 === "string" && /^[A-Za-z0-9+/]{43}=$/.test(o.root_b64) ? JSON.stringify({ size: s, root_b64: o.root_b64 }) : "";
}
