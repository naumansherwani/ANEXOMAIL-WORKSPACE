/**
 * P4 AW-R52-A (Rule 52): the Rust WASM kernel in the browser checks every answer of a verified door.
 * The server (server/rust/ansign_glue.rs) signs the answer with Ed25519 AND ML-DSA-65; the kernel (answer@1) checks BOTH.
 * A failed check shows "Data unavailable", never a number: the answer is dropped and the error is NOT one that falls back to the old Bun path.
 *
 * P4-4 (his word 11 Dec 2026): HMAC is part of the check. The browser sends its E90 session ticket (x-ax-ticket); the server answers with x-ax-mac = HMAC-SHA256 over the
 * same lines plus the whole x-ax-sig header, made with the session key of that ticket. The kernel (hmac@1, constant time) checks it AFTER both signatures. No ticket, no MAC,
 * a wrong MAC or a wrong key all end in "Data unavailable" and never in the old Bun path.
 *
 * ORG-S1 (11 Dec 2026): the Org doors (org.*) are verified the same way, after the Rust Org twins were seen live; a failed Org check is Data unavailable (status 598), never Bun.
 *
 * ORG-S3W (his word 13 Dec 2026: the footer promise is WebTransport, joined with HTTP/3): a verified door is asked FIRST over the kernel's WebTransport/QUIC session.
 * The engine puts the same two signatures and the same HMAC inside the frame (server/rust/wtrpc_glue.rs, ansign_glue.rs sign_for_wt) and this file runs the SAME three
 * checks on it. Only when there is no WebTransport session (a browser or network without it, the first moments of a page, an older engine) is the signed HTTP/3 call made.
 * A WebTransport answer that FAILS its check is Data unavailable; it is never asked again over another road and never reaches Bun.
 *
 * Honest limits: only the doors in VERIFIED_PREFIXES are verified (they match ansign_core.rs, a test keeps both lists equal); the keys are fetched from
 * GET /rpc/answer-keys over TLS on first use and, in the built site, accepted ONLY when their SHA-256 is pinned (P4-6, src/lib/answer-key-pin.ts).
 */
import { PINNED_ANSWER_KEYS, PINNED_ANSWER_KEYS_SHA512, PIN_ENFORCED, answerKeysPinned } from "./answer-key-pin";
import { wantsMessageSignatures } from "./sig-mode";
import { ApiError, plainServerMessage, sessionToken } from "./api";
import { answerSession, getKernel, kernelRpcSigned, noteSignedHttp } from "./kernel/boot";
import type { Kernel } from "./kernel/kernel";

/** Doors whose answers are verified. Equal to SIGNED_PREFIXES in server/rust/ansign_core.rs (without the /rpc/ part). */
const FIRST_VERIFIED: readonly string[] = ["dashboard.", "org."];
/** WT-ALL (13 Dec 2026): the other Rust areas of the Business screens. Equal to SIGNED_AREAS in server/rust/ansign_core.rs. */
const AREA_S1: readonly string[] = ["mail.", "calendar.", "crm.", "work.", "people.", "analytics.", "team.", "security.", "contacts.", "workspace.", "storage.", "companies.", "search.", "file.", "session."];
/** S2 and S3 (13 Dec 2026): the account doors after sign-in (me.*) joined the signed areas. */
const AREA_VERIFIED: readonly string[] = [...AREA_S1, "me."];
/** Wave B1 (13 Dec 2026, AW-FOUNDATION): the settings doors joined the signed areas. Equal to SIGNED_AREAS_B in server/rust/ansign_core.rs (a test keeps them equal). */
export const AREA_B1: readonly string[] = ["settings."];
export const VERIFIED_PREFIXES: readonly string[] = [...FIRST_VERIFIED, ...AREA_VERIFIED, ...AREA_B1];
/** S1b (13 Dec 2026): the two sign-in doors that run BEFORE a session exists. Exact names only; equal to SIGNED_EXACT in server/rust/ansign_core.rs (a test keeps them equal). */
export const PUBLIC_VERIFIED: readonly string[] = ["auth.login", "auth.refresh", "auth.recovery.password", "auth.recovery.link"];

/** Device-bound sessions (SQL E273, his 24 Dec 2026 word: enforce): the renewal of a sign-in is the ONE public call that carries this site's own cookies,
 *  so a browser that bound the session to this device can show it. Every other public door stays without cookies. */
export function publicCredentials(proc: string): RequestCredentials {
  return proc === "auth.refresh" ? "same-origin" : "omit";
}
/** S2 and S3 (13 Dec 2026): every other door before sign-in. Equal to SIGNED_EXACT_S2 in server/rust/ansign_core.rs (a test keeps them equal). They need the key page to say "acct":1. */
export const PUBLIC_VERIFIED_S2: readonly string[] = ["auth.signup", "auth.signup.appeal", "auth.forgot", "auth.reset", "auth.link.send", "auth.link.verify", "auth.passkey.options", "auth.passkey.verify", "auth.recovery.redeem"];
/** S4 (16 Dec 2026): the social / PKCE sign-in callback. Equal to SIGNED_EXACT_S4 in server/rust/ansign_core.rs (a test keeps them equal). */
export const PUBLIC_VERIFIED_S4: readonly string[] = ["auth.oauth.callback"];
/** S2 and S3 (13 Dec 2026): the passkey doors that need a session. Exact names; equal to SIGNED_EXACT_AFTER in server/rust/ansign_core.rs (a test keeps them equal). */
/** F6 "Verified price only" (his 17 Dec 2026 00:38 word): the person's own plan and price. Exact name; equal to SIGNED_EXACT_PRICE in server/rust/ansign_core.rs (a test keeps them equal). Verified only when the key page says "price":1. */
/** B1 line 26 (21 Dec 2026): billing.settle, the checkout-done answer, is checked too (equal to SIGNED_EXACT_PRICE, a test keeps them equal). */
export const PRICE_VERIFIED: readonly string[] = ["billing.subscription", "billing.receipts", "billing.receipt", "billing.settle", "billing.rhythm"];
/** M3 (21 Dec 2026): the customer's own Move-In doors. Exact names; equal to SIGNED_EXACT_MOVEIN in server/rust/ansign_core.rs (a test keeps them equal). */
export const MOVEIN_VERIFIED: readonly string[] = ["movein.deal", "movein.answers.set", "movein.plan.reply", "movein.receipts", "movein.receipt"];
/** K11.2 (his 26 Dec 2026 words): every awam door that was still unsigned. Exact names; equal to SIGNED_EXACT_K2 in server/rust/ansign_core.rs (a test keeps them equal).
 *  With a session: the four proofs. Without one (a sign-up step before the first sign-in): both signatures over the nonce. Verified only when the key page says "k2":1. */
export const K2_VERIFIED: readonly string[] = ["account.delete.cancel", "account.delete.request", "account.delete.state", "account.export.ticket", "account.integrity.appeal", "account.integrity.me", "account.signup.activate", "account.signup.address", "account.signup.claim", "account.signup.events", "account.signup.holds", "account.signup.security", "account.signup.start", "account.signup.state", "appeal.evidence.limits", "appeal.evidence.list", "appeal.evidence.remove", "booking.host.cancel", "booking.list", "booking.page.delete", "booking.page.get", "booking.page.set", "caldav.apppw.create", "caldav.apppw.list", "caldav.apppw.revoke", "caldav.feed.create", "caldav.feed.list", "caldav.feed.revoke", "commit.economics", "commit.rate", "commit.record", "commit.verify", "emoji.pack.add", "emoji.pack.alt", "emoji.pack.get", "emoji.pack.list", "emoji.pack.remove", "locale.pref", "locale.pref.set", "locale.uipref", "locale.uipref.set", "migration.cancel", "migration.list", "migration.providers", "migration.resume", "migration.start", "migration.verify", "outbox.send", "signx.country.set", "signx.phones.add", "billing.state", "billing.stateHealth", "support.sla", "auth.session", "billing.changePlan", "billing.portal", "billing.previewChange", "billing.saveTax", "perf.runQuery"];
/** K11.2: the public doors (no session at all). Equal to SIGNED_EXACT_K2P in server/rust/ansign_core.rs. Both signatures over the nonce, no mac. */
export const K2P_VERIFIED: readonly string[] = ["booking.public.book", "booking.public.page", "booking.public.slots", "booking.manage.cancel", "booking.manage.lookup", "booking.manage.reschedule", "status.public", "locale.bundle", "movein.capacity", "movein.request", "signx.check", "signx.policy", "signx.token"];
/** K11.3.D (28 Dec 2026): the last awam doors that left the old Bun server. Session doors, the four proofs. Equal to SIGNED_EXACT_K3 in server/rust/ansign_core.rs. */
export const K3_VERIFIED: readonly string[] = ["signup.join", "signup.first", "billing.claimGuest", "admin.health", "admin.heal", "admin.storage", "admin.incidents", "admin.monitoring", "admin.logs", "admin.reports", "admin.generateReport", "admin.diagnostics", "admin.runDiagnostics", "perf.dashboard", "perf.budgets", "perf.prefetch", "perf.search", "perf.devices", "perf.regressions", "account.integrity.state", "account.integrity.queue", "account.integrity.evaluate", "account.integrity.warn", "account.integrity.block", "account.integrity.release", "account.integrity.export", "account.integrity.identity", "account.integrity.identity.decide", "account.integrity.identity.hold", "account.integrity.identity.gate", "account.integrity.identity.evasion", "account.integrity.identity.domain", "appeal.device.open", "consent.inbox", "consent.issue", "consent.decide", "consent.revoke", "consent.receipts", "billing.intent", "billing.invoices", "commit.list", "commit.rateSet", "commit.status", "integrations.providers", "integrations.connections", "integrations.connect", "integrations.disconnect", "integrations.delivery", "integrations.migrations", "integrations.startMigration", "integrations.controlMigration", "integrations.exports", "integrations.export", "integrations.leoActions"];
/** K11.3.D: the page fault reports. Public, both signatures over the nonce. Equal to SIGNED_EXACT_K3P in server/rust/ansign_core.rs. */
export const K3P_VERIFIED: readonly string[] = ["fault.report", "fault.trigger", "billing.checkoutStatus", "sky.weather", "signup.plans", "signup.open", "signup.state", "signup.checkout", "signup.passkey.options", "signup.passkey.verify", "signup.forget", "billing.guestIntent", "revenue.lead"];
/** 1 Jan 2027: the members of the two K3 lists that joined later. An engine signs them only when its key page says "k4":1; with an older one the plain road answers. */
export const K4_LATER: readonly string[] = ["billing.intent", "billing.invoices", "commit.list", "commit.rateSet", "commit.status", "integrations.providers", "integrations.connections", "integrations.connect", "integrations.disconnect", "integrations.delivery", "integrations.migrations", "integrations.startMigration", "integrations.controlMigration", "integrations.exports", "integrations.export", "integrations.leoActions", "billing.guestIntent", "revenue.lead"];
export const AFTER_VERIFIED: readonly string[] = ["auth.passkey.status", "auth.passkey.list", "auth.passkey.delete", "auth.passkey.register.options", "auth.passkey.register.verify", "auth.recovery.generate"];
export const DATA_UNAVAILABLE = "Data unavailable";
export const ANSWER_UNVERIFIED_CODE = "answer_unverified";
/** Not one of the statuses that may fall back to Bun (404, 501, 502, 503, 0): an answer that fails its check never reaches the old path. */
export const ANSWER_UNVERIFIED_STATUS = 598;
export const SKEW_S = 120;
/** Same text as MAC_DOMAIN in server/rust/ansign_core.rs (a test keeps both equal). */
export const MAC_DOMAIN = "anexo-awam-answer-mac-v1";
export const TICKET_HEADER = "x-ax-ticket";
export const MAC_HEADER = "x-ax-mac";
/** THE SEAL (his word 13 Dec 2026: add SHA-256 + SHA-512 to the proofs). Same texts as SEAL_DOMAIN, SEAL_HEADER and SEAL_ALG in server/rust/ansign_core.rs (a test keeps them equal). */
export const SEAL_DOMAIN = "anexo-awam-answer-seal-v2";
export const SEAL_HEADER = "x-ax-seal";
export const SEAL_ALG = "hmac-sha512(sha-256+sha-512)";
/** AW-HTTPSIG: the request field that asks for the RFC 9421 members (RFC 9421 section 5.1) and its one exact value. Equal to h9421_accept in server/rust/ansign_core.rs (a test keeps them equal). */
export const ACCEPT_SIGNATURE_HEADER = "accept-signature";
export const H9421_COVERED = '("@status" "content-type" "content-digest" "@method";req "@path";req)';
export const ACCEPT_SIGNATURE = `ax=${H9421_COVERED};tag="anexo-awam-answer", axpq=${H9421_COVERED};tag="anexo-awam-answer-pq"`;

export function isVerifiedProcedure(procedure: string): boolean {
  const p = procedure.replace(/^\//, "");
  return VERIFIED_PREFIXES.some((x) => p.startsWith(x)) && /^[A-Za-z0-9._-]{1,120}$/.test(p);
}

export function newNonce(): string {
  const b = new Uint8Array(16);
  crypto.getRandomValues(b);
  return Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");
}

export type AnswerKeys = { kid: string; edPub: Uint8Array; pqPub: Uint8Array; /** the engine signs WebTransport frames (keys page "wt":1); an older engine does not, so the WebTransport road is not used with it */ wt: boolean; /** the engine seals its answers (key page "seal"): the browser then REQUIRES the seal on every verified answer */ seal: boolean; /** S1b: the engine signs the two sign-in doors (key page "pre":1). An engine without it is never asked for them: the old road answers. */ pre: boolean; /** S2 and S3: the engine has the account doors (key page "acct":1): sign-up, forgot, reset, sign-in link, signed passkey doors and me.*. */ acct: boolean; /** F6: the engine signs the plan and price answer (key page "price":1). */ price: boolean; /** M3: the engine signs the customer Move-In doors (key page "movein":1). */ movein: boolean; /** K11.2: the engine signs every remaining awam door (key page "k2":1). */ k2: boolean; /** K11.3.D: the engine signs the K3 doors (key page "k3":1). */ k3: boolean; /** 1 Jan 2027: the engine signs the later members too (key page "k4":1). */ k4?: boolean; /** AW-HTTPSIG: the engine answers an Accept-Signature ask with the literal RFC 9421 fields (key page "h9421":1). */ h9421?: boolean };

function b64urlToBytes(s: string): Uint8Array {
  const pad = "=".repeat((4 - (s.length % 4)) % 4);
  const bin = atob(s.replace(/-/g, "+").replace(/_/g, "/") + pad);
  return Uint8Array.from(bin, (c) => c.charCodeAt(0));
}

export type VerifyDeps = {
  fetchFn: typeof fetch;
  kernel: () => Promise<(Pick<Kernel, "answerVerify" | "sha256Bytes" | "hmacVerify"> & Partial<Pick<Kernel, "sha512Bytes" | "hmac512Verify" | "answer9421Verify">>) | null>;
  /** The E90 session ticket and key (P4-4). null = none: the answer is refused. */
  session: () => Promise<{ ticket: string; key: Uint8Array } | null>;
  nonce: () => string;
  nowS: () => number;
  /** 27 Dec 2026: a clock that only runs forward (performance.now) to time the call itself; absent = the device clock alone decides (old tests). */
  steadyMs?: () => number;
  base: string;
  token: () => string | null;
  /** ORG-S3W: the WebTransport road. null = not available for this call (the signed HTTP/3 call is made). Absent in old tests = HTTP only. */
  wt?: (proc: string, input: unknown, nonce: string, h9421?: boolean) => Promise<{ status: number; raw: Uint8Array; sig: string; mac: string; seal?: string; digest?: string; sigInput?: string; signature?: string } | "unsigned" | null>;
  /** AW-HTTPSIG: true = this session's package gets the RFC 9421 layer (Business and above). Absent = no (Basic, Pro, old tests). */
  want9421?: () => boolean;
  /** Counts a verified call that used the HTTP/3 road (diagnostics only). */
  onHttp?: () => void;
  /** P4-6: the pinned key fingerprints to enforce. Absent = the built site's list (PINNED_ANSWER_KEYS) when PIN_ENFORCED, none in unit tests. */
  pins?: readonly string[];
  /** P4-6 review: the SHA-512 pins that must ALSO match when pins is given (absent = SHA-256 only, old tests). */
  pins512?: readonly string[];
};

let keysPromise: Promise<AnswerKeys> | null = null;

async function loadKeys(d: VerifyDeps): Promise<AnswerKeys> {
  const res = await d.fetchFn(`${d.base}/rpc/answer-keys`, { method: "GET", cache: "no-store" });
  if (!res.ok) throw new Error("keys");
  const j = (await res.json()) as { alg?: string; kid?: string; ed25519?: string; ml_dsa_65?: string; wt?: number; seal?: string; pre?: number; acct?: number; price?: number; movein?: number; k2?: number; k3?: number; k4?: number; h9421?: number };
  if (j.alg !== "ed25519+ml-dsa-65" || !j.kid || !j.ed25519 || !j.ml_dsa_65) throw new Error("keys");
  const edPub = b64urlToBytes(j.ed25519);
  const pqPub = b64urlToBytes(j.ml_dsa_65);
  // P4-6: the keys must be the pinned keys (built site); a swapped key page is refused = Data unavailable, never trusted.
  const pins = d.pins ?? (PIN_ENFORCED ? PINNED_ANSWER_KEYS : null);
  const pins512 = d.pins ? d.pins512 : PIN_ENFORCED ? PINNED_ANSWER_KEYS_SHA512 : undefined;
  if (pins && !(await answerKeysPinned(j.kid, edPub, pqPub, pins, pins512))) {
    // Key rotation lesson (a 2026 JWKS outage write-up): a refused key must leave a trace, never a silent "signature invalid". Public data only.
    try { console.warn(`[anexomail] answer keys refused: key id ${String(j.kid).slice(0, 16)} is not pinned in this page; the next call asks the key page again`); } catch { /* no console */ }
    throw new Error("keys_not_pinned");
  }
  return { kid: j.kid, edPub, pqPub, wt: j.wt === 1, seal: j.seal === SEAL_ALG, pre: j.pre === 1, acct: j.acct === 1, price: j.price === 1, movein: j.movein === 1, k2: j.k2 === 1, k3: j.k3 === 1, k4: j.k4 === 1, h9421: j.h9421 === 1 };
}

/** REVIEW FIX (no downgrade): once this page has seen an engine that answers the RFC 9421 ask, a later key page without it does not switch the layer off. */
let seen9421 = false;

export function resetAnswerKeys(): void {
  keysPromise = null;
  seen9421 = false;
}

/** C4 (17 Dec 2026): the published answer keys for a STATEMENT of the engine (the signed head of the meeting record). Fetched once per page, the same
 *  promise the answer check uses; any failure = null (the screen then shows no tick, never a guess). */
export async function statementKeys(fetchFn: typeof fetch = (u, i) => fetch(u, i)): Promise<AnswerKeys | null> {
  try {
    if (!keysPromise) keysPromise = loadKeys({ fetchFn, base: BASE } as VerifyDeps);
    return await keysPromise;
  } catch {
    keysPromise = null;
    return null;
  }
}

/** The lines the seal covers: door, call, time, SHA-256 AND SHA-512 of the answer bytes, the whole signature text, the whole mac text. Equal to seal_message in server/rust/ansign_core.rs. */
export function sealMessage(path: string, nonce: string, ts: number, bodySha256Hex: string, bodySha512Hex: string, sigHeader: string, macHeader: string): string {
  return `${SEAL_DOMAIN}\nPOST\n${path}\n${nonce}\n${ts}\n${bodySha256Hex}\n${bodySha512Hex}\n${sigHeader}\n${macHeader}`;
}

/** The lines the HMAC covers: the same six lines as the signatures, then the whole x-ax-sig header. Equal to mac_message in server/rust/ansign_core.rs. */
export function macMessage(path: string, nonce: string, ts: number, bodySha256Hex: string, sigHeader: string): string {
  return `${MAC_DOMAIN}\nPOST\n${path}\n${nonce}\n${ts}\n${bodySha256Hex}\n${sigHeader}`;
}

function hexToBytes(h: string): Uint8Array | null {
  if (!/^[0-9a-f]{64}$/.test(h)) return null;
  return Uint8Array.from(h.match(/../g) ?? [], (x) => parseInt(x, 16));
}

const unavailable = (why: string) => new ApiError(`${DATA_UNAVAILABLE}`, ANSWER_UNVERIFIED_STATUS, `${ANSWER_UNVERIFIED_CODE}:${why}`);

/** A DEVICE WITH A WRONG CLOCK (27 Dec 2026, his question "MASHWARA DO"): the two minute window is NOT made wider. An answer is fresh when it is signed over
 *  the nonce this page made for this one call (128 random bits, never used twice) and arrived within two minutes of asking, timed by a clock that only runs
 *  forward. Then the server's own signed time is the right time, and the device clock is what is wrong. The signatures, the mac and the seal all cover that
 *  time and that nonce, so a recorded answer still fails (other nonce) and a changed time still fails (signature). A slow answer keeps the device clock. */
export function answerNow(signedTs: number, deviceNowS: number, askedMs: number | undefined, gotMs: number | undefined): number {
  if (!Number.isSafeInteger(signedTs) || signedTs <= 0 || Math.abs(deviceNowS - signedTs) <= SKEW_S) return deviceNowS;
  if (askedMs === undefined || gotMs === undefined) return deviceNowS;
  const took = gotMs - askedMs;
  return Number.isFinite(took) && took >= 0 && took <= SKEW_S * 1000 ? signedTs : deviceNowS;
}

/** One signed call: the answer is returned only when the kernel confirms both signatures. */
export async function rpcVerifiedWith<T>(d: VerifyDeps, procedure: string, input?: unknown): Promise<T> {
  const proc = procedure.replace(/^\//, "");
  const path = `/rpc/${proc}`;
  const nonce = d.nonce();
  // P4-4: no session ticket, no answer that can be trusted: the call is not even made.
  const session = await d.session();
  if (!session) throw unavailable("no_ticket");

  // The keys come first: they also say whether this engine signs WebTransport frames (an older engine does not, and is asked over HTTP/3 only).
  const k = await d.kernel();
  if (!k) throw unavailable("no_kernel");
  if (!keysPromise) keysPromise = loadKeys(d);
  let keys: AnswerKeys;
  try {
    keys = await keysPromise;
  } catch {
    keysPromise = null;
    throw unavailable("no_keys");
  }

  let status: number;
  let body: Uint8Array;
  let header: string;
  let macHeader: string;
  let sealHeader: string;
  // AW-HTTPSIG: asked only for a package that gets the layer AND an engine that says it answers the ask; then the three fields are REQUIRED below.
  if (keys.h9421 === true) seen9421 = true;
  const ask9421 = d.want9421?.() === true && seen9421;
  let h9421 = { digest: "", input: "", signature: "" };
  // WebTransport first. The answer is only carried here; the checks below are the same for both roads.
  const askedMs = d.steadyMs?.();
  const viaWt = d.wt && keys.wt ? await d.wt(proc, input, nonce, ask9421).catch(() => null) : null;
  // The door ran but its answer came without a proof: refused, and NOT asked again over HTTP (a write must never run twice).
  if (viaWt === "unsigned") throw unavailable("wt_unsigned");
  if (viaWt) {
    status = viaWt.status;
    body = viaWt.raw;
    header = viaWt.sig;
    macHeader = viaWt.mac;
    sealHeader = viaWt.seal ?? "";
    h9421 = { digest: viaWt.digest ?? "", input: viaWt.sigInput ?? "", signature: viaWt.signature ?? "" };
  } else {
    d.onHttp?.();
    const headers = new Headers({ "content-type": "application/json", "x-ax-nonce": nonce });
    headers.set(TICKET_HEADER, session.ticket);
    if (ask9421) headers.set(ACCEPT_SIGNATURE_HEADER, ACCEPT_SIGNATURE);
    const token = d.token();
    if (token) headers.set("authorization", `Bearer ${token}`);
    let res: Response;
    try {
      res = await d.fetchFn(`${d.base}${path}`, { method: "POST", headers, body: JSON.stringify({ input: input ?? null }) });
    } catch {
      throw new ApiError("This part is not reachable right now. Please try again in a moment.", 503, "rust_unreachable");
    }
    status = res.status;
    body = new Uint8Array(await res.arrayBuffer());
    header = res.headers.get("x-ax-sig") ?? "";
    macHeader = res.headers.get(MAC_HEADER) ?? "";
    sealHeader = res.headers.get(SEAL_HEADER) ?? "";
    h9421 = { digest: res.headers.get("content-digest") ?? "", input: res.headers.get("signature-input") ?? "", signature: res.headers.get("signature") ?? "" };
    // The gateway says the engine is down (502 or 503 with no signature at all): the door did not run. That is "engine unreachable", the same as a failed connection,
    // so a package that still has its old path keeps working while the engine restarts; Business Max shows Not available yet. Any other unsigned answer is refused below.
    if ((status === 502 || status === 503) && !header) throw new ApiError("This part is not reachable right now. Please try again in a moment.", 503, "rust_unreachable");
  }
  const ok = status >= 200 && status < 300;
  const nowS = answerNow(Number(header.split(".")[2]), d.nowS(), askedMs, d.steadyMs?.());

  const code = k.answerVerify({ edPub: keys.edPub, pqPub: keys.pqPub, method: "POST", path, nonce, nowS, skewS: SKEW_S, body, header });
  if (code !== 0) {
    // 3 = the keys changed on the server (new key id): fetch them again on the next call, this answer is still refused.
    if (code === 3) keysPromise = null;
    throw unavailable(`code_${code}`);
  }
  // Third proof (P4-4): the HMAC with the session key. Checked after both signatures, in the kernel, in constant time.
  const macHex = /^v1\.([0-9a-f]{64})$/.exec(macHeader)?.[1];
  const tag = macHex ? hexToBytes(macHex) : null;
  if (!tag) throw unavailable("mac_missing");
  const ts = Number(header.split(".")[2]);
  if (!Number.isSafeInteger(ts)) throw unavailable("mac_ts");
  const msg = new TextEncoder().encode(macMessage(path, nonce, ts, k.sha256Bytes(body), header));
  if (!k.hmacVerify(session.key, msg, tag)) throw unavailable("mac_bad");
  // Fourth proof (13 Dec 2026): THE SEAL. The kernel hashes the answer bytes with SHA-256 AND SHA-512 and checks the HMAC-SHA512 (session key) over both digests,
  // the signature text and the mac text, in constant time. Required whenever the engine says it seals; a missing or wrong seal is Data unavailable.
  if (keys.seal) {
    if (!k.sha512Bytes || !k.hmac512Verify) throw unavailable("seal_kernel");
    const sealHex = /^v2\.([0-9a-f]{128})$/.exec(sealHeader)?.[1];
    if (!sealHex) throw unavailable("seal_missing");
    const sealTag = Uint8Array.from(sealHex.match(/../g) ?? [], (x) => parseInt(x, 16));
    const sealMsg = new TextEncoder().encode(sealMessage(path, nonce, ts, k.sha256Bytes(body), k.sha512Bytes(body), header, macHeader));
    if (!k.hmac512Verify(session.key, sealMsg, sealTag)) throw unavailable("seal_bad");
  }
  // Fifth proof (AW-HTTPSIG, 22 Dec 2026): the LITERAL RFC 9421 response signature with the RFC 9530 Content-Digest, for the Business packages. The kernel rebuilds
  // the digest (SHA-256 AND SHA-512), both parameter lists and both signature bases and checks BOTH members (Ed25519 AND ML-DSA-65). Asked = required:
  // a missing field, a kernel without the module or any failed check is Data unavailable, never a second try and never the old path.
  if (ask9421) {
    if (!k.answer9421Verify) throw unavailable("h9421_kernel");
    const c9421 = k.answer9421Verify({ edPub: keys.edPub, pqPub: keys.pqPub, status, path, nonce, nowS, skewS: SKEW_S, body, digest: h9421.digest, input: h9421.input, signature: h9421.signature });
    if (c9421 !== 0) throw unavailable(`h9421_${c9421}`);
  }

  const text = new TextDecoder().decode(body);
  let json: unknown = null;
  try {
    json = text ? JSON.parse(text) : null;
  } catch {
    json = null;
  }
  if (!ok) {
    const e = (json as { error?: { code?: string; message?: string } } | null)?.error;
    throw new ApiError(plainServerMessage(e?.code, e?.message), status, e?.code);
  }
  const shaped = json as { result?: { data?: T } } | null;
  return (shaped?.result?.data ?? (json as T)) as T;
}

/** S1b: the Rust sign-in door is not ready here (older engine, keys page or kernel missing, engine restarting, door not installed).
 *  This is the ONLY error after which the caller may use the old sign-in road; a refused or forged answer is never one of these. */
export class SignInRoadNotReady extends Error {
  constructor(readonly why: string) {
    super(`sign-in road not ready: ${why}`);
  }
}

export type PublicDeps = Pick<VerifyDeps, "fetchFn" | "nonce" | "nowS" | "steadyMs" | "base"> & { kernel: () => Promise<Pick<Kernel, "answerVerify"> | null> };

/** S1b: one signed call to a sign-in door (no session yet, so no ticket, no mac, no seal: the kernel checks BOTH signatures over the browser's nonce).
 *  Throws SignInRoadNotReady when the old road must answer; throws Data unavailable when an answer arrived that the kernel does not accept. */
export async function rpcPublicVerifiedWith<T>(d: PublicDeps, procedure: string, input?: unknown): Promise<T> {
  const proc = procedure.replace(/^\//, "");
  // K11.2: a public door of K2P, or a K2 door asked before any session exists, takes this same road (both signatures over the nonce).
  const k2Door = K2P_VERIFIED.includes(proc) || K2_VERIFIED.includes(proc);
  const k3Door = K3P_VERIFIED.includes(proc) || K3_VERIFIED.includes(proc);
  if (!k2Door && !k3Door && !PUBLIC_VERIFIED.includes(proc) && !PUBLIC_VERIFIED_S2.includes(proc) && !PUBLIC_VERIFIED_S4.includes(proc)) throw new SignInRoadNotReady("not_a_signin_door");
  const path = `/rpc/${proc}`;
  const k = await d.kernel().catch(() => null);
  if (!k) throw new SignInRoadNotReady("no_kernel");
  if (!keysPromise) keysPromise = loadKeys(d as VerifyDeps);
  let keys: AnswerKeys;
  try {
    keys = await keysPromise;
  } catch {
    keysPromise = null;
    throw new SignInRoadNotReady("no_keys");
  }
  if (!keys.pre) throw new SignInRoadNotReady("engine_without_signin_doors");
  if ((PUBLIC_VERIFIED_S2.includes(proc) || PUBLIC_VERIFIED_S4.includes(proc)) && !keys.acct) throw new SignInRoadNotReady("engine_without_account_doors");
  if (k2Door && !keys.k2) throw new SignInRoadNotReady("engine_without_k2_doors");
  if (k3Door && (!keys.k3 || (K4_LATER.includes(proc) && !keys.k4))) throw new SignInRoadNotReady("engine_without_k3_doors");
  const nonce = d.nonce();
  const askedMs = d.steadyMs?.();
  let res: Response;
  try {
    res = await d.fetchFn(`${d.base}${path}`, { method: "POST", headers: { "content-type": "application/json", "x-ax-nonce": nonce }, body: JSON.stringify({ input: input ?? null }), credentials: publicCredentials(proc) });
  } catch {
    throw new SignInRoadNotReady("unreachable");
  }
  const status = res.status;
  const body = new Uint8Array(await res.arrayBuffer());
  const header = res.headers.get("x-ax-sig") ?? "";
  // No signature at all on a gateway answer or a not-found: the Rust door did not run (restart, or not installed yet). The old road answers.
  if (!header && (status === 502 || status === 503 || status === 404)) throw new SignInRoadNotReady(`status_${status}`);
  const code = k.answerVerify({ edPub: keys.edPub, pqPub: keys.pqPub, method: "POST", path, nonce, nowS: answerNow(Number(header.split(".")[2]), d.nowS(), askedMs, d.steadyMs?.()), skewS: SKEW_S, body, header });
  if (code !== 0) {
    if (code === 3) keysPromise = null;
    throw unavailable(`code_${code}`);
  }
  let json: unknown = null;
  try {
    json = JSON.parse(new TextDecoder().decode(body));
  } catch {
    json = null;
  }
  if (status < 200 || status >= 300) {
    const e = (json as { error?: { code?: string; message?: string } } | null)?.error;
    // A signed "this door is not here" (an engine that answers but has no sign-in module) also hands over to the old road.
    if (status === 404 && (e?.code === "procedure_not_in_rust" || e?.code === "unknown_proc")) throw new SignInRoadNotReady("door_missing");
    throw new ApiError(plainServerMessage(e?.code, e?.message), status, e?.code);
  }
  const shaped = json as { result?: { data?: T } } | null;
  return (shaped?.result?.data ?? (json as T)) as T;
}

export function rpcPublicVerified<T>(procedure: string, input?: unknown): Promise<T> {
  return rpcPublicVerifiedWith<T>({ fetchFn: (u, i) => fetch(u, i), kernel: () => getKernel(), nonce: newNonce, nowS: () => Math.floor(Date.now() / 1000), steadyMs: () => performance.now(), base: BASE }, procedure, input);
}

const BASE = (import.meta.env["VITE_API_URL"] as string | undefined)?.replace(/\/$/, "") ?? "";

export function rpcVerified<T>(procedure: string, input?: unknown): Promise<T> {
  return rpcVerifiedWith<T>(
    { fetchFn: (u, i) => fetch(u, i), kernel: () => getKernel(), session: () => answerSession(), nonce: newNonce, nowS: () => Math.floor(Date.now() / 1000), steadyMs: () => performance.now(), base: BASE, token: () => sessionToken.get(), wt: (p, i, n, h) => kernelRpcSigned(p, i, n, h === true), onHttp: noteSignedHttp, want9421: () => wantsMessageSignatures() },
    procedure,
    input,
  );
}

/** S2 and S3: an exact door after sign-in (the passkey doors). Verified only when the engine says it has the account doors. */
export function isAfterVerified(procedure: string): boolean {
  return AFTER_VERIFIED.includes(procedure.replace(/^\//, ""));
}

/** K11.2: a door of the session list (signed with the four proofs when a session exists). */
export function isK2Verified(procedure: string): boolean {
  return K2_VERIFIED.includes(procedure.replace(/^\//, ""));
}

/** K11.2: a public door (no session): both signatures over the nonce. */
export function isK2PublicVerified(procedure: string): boolean {
  return K2P_VERIFIED.includes(procedure.replace(/^\//, ""));
}

/** K11.2: does the engine sign the K2 doors (key page "k2":1)? False for an older engine, or when the key page can not be read. */
export async function engineSignsK2(fetchFn: (u: string, i?: RequestInit) => Promise<Response> = (u, i) => fetch(u, i)): Promise<boolean> {
  try {
    if (!keysPromise) keysPromise = loadKeys({ fetchFn, base: BASE } as VerifyDeps);
    return (await keysPromise).k2 === true;
  } catch {
    keysPromise = null;
    return false;
  }
}

/** K11.3.D: a door of the K3 session list (the four proofs when a session exists). */
export function isK3Verified(procedure: string): boolean {
  return K3_VERIFIED.includes(procedure.replace(/^\//, ""));
}

/** K11.3.D: a public K3 door (the page fault reports): both signatures over the nonce. */
export function isK3PublicVerified(procedure: string): boolean {
  return K3P_VERIFIED.includes(procedure.replace(/^\//, ""));
}

/** K11.3.D: does the engine sign the K3 doors (key page "k3":1)? False for an older engine, or when the key page can not be read. */
export async function engineSignsK3(procedure = "", fetchFn: (u: string, i?: RequestInit) => Promise<Response> = (u, i) => fetch(u, i)): Promise<boolean> {
  try {
    if (!keysPromise) keysPromise = loadKeys({ fetchFn, base: BASE } as VerifyDeps);
    const k = await keysPromise;
    return k.k3 === true && (k.k4 === true || !K4_LATER.includes(procedure.replace(/^\//, "")));
  } catch {
    keysPromise = null;
    return false;
  }
}

/** F6: is this the plan and price door? */
export function isPriceVerified(procedure: string): boolean {
  return PRICE_VERIFIED.includes(procedure.replace(/^\//, ""));
}

/** F6: does the engine sign the plan and price answer (key page "price":1)? False for an older engine, or when the key page can not be read. */
export async function engineSignsPrice(fetchFn: (u: string, i?: RequestInit) => Promise<Response> = (u, i) => fetch(u, i)): Promise<boolean> {
  try {
    if (!keysPromise) keysPromise = loadKeys({ fetchFn, base: BASE } as VerifyDeps);
    return (await keysPromise).price === true;
  } catch {
    keysPromise = null;
    return false;
  }
}

/** M3: is this one of the customer's own Move-In doors? */
export function isMoveinVerified(procedure: string): boolean {
  return MOVEIN_VERIFIED.includes(procedure.replace(/^\//, ""));
}

/** M3: does the engine sign the customer Move-In doors (key page "movein":1)? False for an older engine, or when the key page can not be read. */
export async function engineSignsMovein(fetchFn: (u: string, i?: RequestInit) => Promise<Response> = (u, i) => fetch(u, i)): Promise<boolean> {
  try {
    if (!keysPromise) keysPromise = loadKeys({ fetchFn, base: BASE } as VerifyDeps);
    return (await keysPromise).movein === true;
  } catch {
    keysPromise = null;
    return false;
  }
}

/** Does the engine have the account doors of S2 and S3 (key page "acct":1)? False for an older engine, or when the key page can not be read. */
export async function engineHasAccountDoors(fetchFn: (u: string, i?: RequestInit) => Promise<Response> = (u, i) => fetch(u, i)): Promise<boolean> {
  try {
    if (!keysPromise) keysPromise = loadKeys({ fetchFn, base: BASE } as VerifyDeps);
    return (await keysPromise).acct === true;
  } catch {
    keysPromise = null;
    return false;
  }
}

/** A verified call that could not even be TRIED (no kernel, no session ticket, no key page). Only such an error lets an exact door use its plain road;
 *  an answer that arrived and failed its check is never one of these. */
export function verificationNotTried(e: unknown): boolean {
  const code = (e as { code?: string } | null)?.code ?? "";
  return [`${ANSWER_UNVERIFIED_CODE}:no_kernel`, `${ANSWER_UNVERIFIED_CODE}:no_ticket`, `${ANSWER_UNVERIFIED_CODE}:no_keys`].includes(code);
}
