/**
 * AW-SIGNUP-FLOW (his 31 Dec 2026 06:57 words): a price card goes to Create your workspace, then the checkout, then the sign up page, then a welcome mail.
 * The visitor is known only by a key of 32 random bytes that his own browser makes; the server keeps two hashes of it. The money, the products and the
 * prices are the database's and the payment engine's; this file only carries the steps.
 */
import { ApiError, sessionToken } from "@/lib/api";
import { LOCAL_BLOCKED } from "@/lib/countries";
import { deviceKeyProof } from "@/lib/device-key";
import { agreedNow } from "@/lib/policy-text";
import { rpc } from "@/lib/rpc";

const KEY = "anexo.start.key";
const OLD_KEYS = "anexo.start.checkouts"; // keys of checkouts opened in this browser; one of them may be paid in another tab
const DETAILS = "anexo.start.details";

export const START_PATH = "/create-workspace";
export type StartStep = "details" | "checkout" | "paid" | "payment_being_checked" | "joined" | "over";
export type StartState = { step: StartStep; plan: string; label?: string; cycle: string; person?: string; company?: string; email?: string; country?: string; zone?: string; activated?: boolean; onboard?: Onboard; passkey?: { ready?: boolean; reader?: string | null } };
/** The two questions of Create your workspace (SQL E303): his own domain or later, and how many people. Neither of them ever stops the payment. */
export type Onboard = { way?: "own" | "later"; domain?: string; people?: number };
export type PeopleStep = { people: number; from: number; last: boolean; plan: string; label: string };
export type StartDetails = { person?: string; company?: string; country?: string; domain?: string };
export type StartPlan = { plan: string; label: string; cycles: { cycle: string; pence: number; currency: string }[] };

const CYCLE: Record<string, string> = { MONTHLY: "monthly", YEARLY: "yearly", "3MONTH": "quarterly", "6MONTH": "six_monthly" };
export const CYCLE_WORDS: Record<string, { name: string; per: string }> = {
  monthly: { name: "Every month", per: "/ month" },
  quarterly: { name: "Every 3 months", per: "/ 3 months" },
  six_monthly: { name: "Every 6 months", per: "/ 6 months" },
  yearly: { name: "Every year", per: "/ year" },
};

/** The page a visitor's plan button opens. null = this product is no plan, it keeps its own way. */
export function startAddress(productKey: string): string | null {
  const m = /^POLAR_PRODUCT_PLAN_([A-Z_]+)_(MONTHLY|YEARLY|3MONTH|6MONTH)$/.exec(productKey);
  return m ? `${START_PATH}?plan=${m[1]!.toLowerCase()}&cycle=${CYCLE[m[2]!]}` : null;
}
export const keyOk = (k: unknown): k is string => typeof k === "string" && /^[0-9a-f]{64}$/.test(k) && new Set(k).size > 1;
export function newKey(): string {
  return Array.from(crypto.getRandomValues(new Uint8Array(32)), (b) => b.toString(16).padStart(2, "0")).join("");
}
/** The price out of the price book, whole pounds without pence. */
export function pounds(pence: number): string {
  const p = pence / 100;
  return `£${p.toLocaleString("en-GB", { minimumFractionDigits: Number.isInteger(p) ? 0 : 2, maximumFractionDigits: 2 })}`;
}

function read(name: string): string | null {
  try {
    return window.localStorage.getItem(name);
  } catch {
    return null;
  }
}
function write(name: string, v: string | null): void {
  try {
    if (v === null) window.localStorage.removeItem(name);
    else window.localStorage.setItem(name, v);
  } catch {
    /* a private window: the visit lives as long as this page */
  }
}
let held: string | null = null; // the key of a window that may not write
export function startKey(): string | null {
  const k = typeof window === "undefined" ? null : (read(KEY) ?? held);
  return keyOk(k) ? k : null;
}
export function keepKey(k: string): void {
  held = k;
  write(KEY, k);
}
export function dropKey(): void {
  held = null;
  write(KEY, null);
}
/** The link for another device: the key stands behind #, a part of an address that is never sent to a server. */
export const carryLink = (origin: string, k: string): string => `${origin}${START_PATH}#key=${k}`;
export function keyFromHash(hash: string): string | null {
  const k = /^#key=([0-9a-f]{64})$/.exec(hash)?.[1];
  return keyOk(k) ? k : null;
}

export function oldCheckouts(): { t: string; at: number }[] {
  try {
    const a: unknown = JSON.parse(read(OLD_KEYS) ?? "[]");
    const from = Date.now() - 7 * 86_400_000; // a week later nobody pays that page any more
    return Array.isArray(a) ? (a as { t?: unknown; at?: unknown }[]).filter((x) => typeof x?.t === "string" && x.t.length >= 32 && x.t.length <= 200 && Number(x.at) > from).map((x) => ({ t: x.t as string, at: Number(x.at) })).slice(-6) : [];
  } catch {
    return [];
  }
}
export function keepCheckout(token: string): void {
  write(OLD_KEYS, JSON.stringify([...oldCheckouts().filter((x) => x.t !== token), { t: token, at: Date.now() }].slice(-6)));
}

/** What the visitor wrote, once more for the page that makes his company. */
export function takeDetails(): StartDetails {
  try {
    const d = JSON.parse(read(DETAILS) ?? "{}") as Record<string, unknown>;
    const s = (v: unknown) => (typeof v === "string" && v.length <= 80 ? v : undefined);
    const out: StartDetails = {};
    if (s(d.person)) out.person = s(d.person)!;
    if (s(d.company)) out.company = s(d.company)!;
    if (typeof d.country === "string" && /^[A-Z]{2}$/.test(d.country)) out.country = d.country;
    if (typeof d.domain === "string") out.domain = cleanDomain(d.domain) ?? undefined;
    return out;
  } catch {
    return {};
  }
}
/** What he wrote, as a bare domain: https, www, a path and the part in front of an @ fall away, other alphabets get their form for the net. null = this is no domain. */
export function cleanDomain(text: string): string | null {
  const t = text.trim().toLowerCase().replace(/^[a-z][a-z0-9+.-]*:\/\//, "").replace(/[/?#].*$/, "").replace(/^[^@\s]*@/, "").replace(/:\d*$/, "");
  if (!t || t.length > 253 || /[\s\p{Cc}@:]/u.test(t)) return null;
  try {
    const h = new URL(`https://${t}`).hostname.replace(/^www\./, "").replace(/\.$/, "");
    return /^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+([a-z]{2,63}|xn--[a-z0-9-]{1,59})$/.test(h) ? h : null;
  } catch {
    return null;
  }
}
export const peopleWords = (s: PeopleStep): string => (s.last ? `More than ${(s.from - 1).toLocaleString("en-GB")}` : `${s.from.toLocaleString("en-GB")} to ${s.people.toLocaleString("en-GB")}`);
/** The smallest package that holds his people, when the one he chose does not. null = all is well. */
export function fitsBetter(steps: readonly PeopleStep[], plan: string, people: number | null): { holds: number; better: PeopleStep } | null {
  const mine = steps.find((s) => s.plan === plan);
  const better = people === null ? undefined : steps.find((s) => s.people >= people);
  return mine && better && better.people > mine.people ? { holds: mine.people, better } : null;
}
/** His first day, read out of his account after the sign-in. It never throws: the page of his company works without it. */
export type FirstDay = { answers: Onboard; steps: { company?: boolean; name?: string; passkey?: boolean; domain?: "none" | "pending" | "verified"; domain_name?: string; people?: number } };
export const firstDay = (done = false): Promise<FirstDay> => rpc<FirstDay>("signup.first", { done }).catch(() => ({ answers: {}, steps: {} }));

export const forgetDetails = () => write(DETAILS, null);

/** The plans, and the closed countries out of the same signed answer (checked by the kernel). The page's own copy always stands; the server can only add to it. */
export const startPlans = () =>
  rpc<{ plans: StartPlan[]; people?: PeopleStep[]; closed?: { countries?: unknown } }>("signup.plans", {}).then((r) => ({ plans: r.plans, people: Array.isArray(r.people) ? r.people : [], closed: closedFrom(r.closed?.countries) }));
export function closedFrom(v: unknown): string[] {
  const more = Array.isArray(v) ? v.filter((c): c is string => typeof c === "string" && /^[A-Z]{2}$/.test(c)) : [];
  return [...new Set([...LOCAL_BLOCKED, ...more])].sort();
}
export const startState = (key: string) => rpc<StartState>("signup.state", { key });

/** Create your workspace: what he wrote and his yes are kept. Gives the key of the visit; the passkey and the payment come after it. */
export async function openStart(f: { plan: string; cycle: string; person: string; company: string; email: string; country: string; zone: string; onboard: Onboard }): Promise<{ key: string; words?: string }> {
  let key = startKey() ?? newKey();
  const device_proof = await deviceKeyProof(f.email.toLowerCase()).catch(() => null); // a device that already has an account says so before he pays
  const agree = await agreedNow(); // the version and the hash of the very text he was shown (SQL E297 stamps it)
  type Opened = { onboard?: { problem?: string; words?: string } };
  let r: Opened;
  try {
    r = await rpc<Opened>("signup.open", { key, ...f, agree, device_proof });
  } catch (e) {
    // an older visit that is over: a fresh key, once. A payment that has arrived is never pushed aside.
    const over = e instanceof ApiError && e.code === "this_step_is_over" && ["joined", "over"].includes((await startState(key)).step);
    if (!over && !(e instanceof ApiError && e.code === "bad_key")) throw e;
    key = newKey();
    r = await rpc<Opened>("signup.open", { key, ...f, agree, device_proof });
  }
  keepKey(key);
  // only a wrong domain is shown beside its box; that his answers are kept and can wait is no reason to hold him up
  return { key, words: r.onboard?.problem?.startsWith("this_is_") ? r.onboard.words : undefined };
}
/** The checkout. The page moves to the payment company's own page and nowhere else. */
export async function payStart(key: string): Promise<void> {
  const r = await rpc<{ url: string; token: string }>("signup.checkout", { key });
  if (!/^https:\/\/([a-z0-9-]+\.)*polar\.sh\//.test(r.url)) throw new Error("The payment page could not be opened. Nothing was charged.");
  keepCheckout(r.token);
  try {
    window.sessionStorage.setItem("anexo.pending.return_to", "/signup");
  } catch {
    /* the payment page brings its own way back */
  }
  window.location.assign(r.url);
}

export type Joined = { joined: boolean; plan?: string; problem?: string; passkey?: boolean };
let running: Promise<Joined> | null = null;
async function joinNow(): Promise<Joined> {
  const key = startKey();
  let out: Joined = { joined: false };
  if (key) {
    try {
      const r = await rpc<{ plan: string; person?: string; company?: string; country?: string; passkey_ready?: boolean; onboard?: Onboard }>("signup.join", { key });
      write(DETAILS, JSON.stringify({ person: r.person, company: r.company, country: r.country, domain: r.onboard?.domain }));
      dropKey();
      out = { joined: true, plan: r.plan, passkey: r.passkey_ready === true };
    } catch (e) {
      const code = e instanceof ApiError ? e.code : "";
      if (code === "not_found" || code === "bad_key" || code === "this_checkout_belongs_to_another_account") dropKey();
      else if (code === "this_account_has_a_plan_already") out = { joined: false, problem: (e as ApiError).message };
      // anything else (the payment is not here yet, the engine rests): the key stays and the next page asks again
    }
  }
  // a checkout of this browser that was paid in another tab still finds its account; the server joins it once and only to one account
  if (!out.problem) {
    const left: { t: string; at: number }[] = [];
    for (const x of oldCheckouts()) {
      try {
        await rpc("billing.claimGuest", { guest_token: x.t });
      } catch {
        left.push(x);
      }
    }
    write(OLD_KEYS, left.length ? JSON.stringify(left) : null);
  }
  return out;
}
/** After every sign-in: a payment made before the account becomes the plan of this account. One question at a time. */
export function joinPaidStart(): Promise<Joined> {
  if (typeof window === "undefined" || !sessionToken.get() || (!startKey() && oldCheckouts().length === 0)) return Promise.resolve({ joined: false });
  running ??= joinNow().finally(() => {
    running = null;
  });
  return running;
}
