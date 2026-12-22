/**
 * "Create your company account" (P9 AW-ONB S1, SQL E257). Pure rules of the form: no network, no React.
 * The server is the judge of everything (SQL E257); these rules only decide what the form shows before it asks.
 * 22 Dec 2026.
 */

export type CompanyDomain = { id: string; domain: string; ready: boolean };

export type CompanyOffer = {
  ok: boolean;
  reason?: string;
  words?: string;
  enabled?: boolean;
  plan?: string;
  mailboxes_used?: number;
  mailboxes_limit?: number | null;
  signin_offered?: boolean;
  signin_ready?: boolean;
  signin_reason?: string;
  signin_words?: string | null;
  domains?: CompanyDomain[];
  any_ready?: boolean;
  mine?: { setup_id: string; address: string; display_name: string; domain_id: string }[];
  suggest_name?: string | null;
};

export type CompanyCheck = {
  ok: boolean;
  reason: string;
  words: string;
  address?: string;
  signin_ready?: boolean;
  signin_reason?: string;
  signin_words?: string | null;
};

export type CompanyTicks = {
  ok: boolean;
  reason?: string;
  words?: string;
  setup_id?: string;
  address?: string;
  display_name?: string;
  mailbox_made?: boolean;
  mail_delivered?: boolean;
  signin_asked?: boolean;
  signin_on?: boolean;
  welcome_state?: "queued" | "sent" | "failed" | "delivered";
  welcome_tries?: number;
  can_retry?: boolean;
  welcome_words?: string | null;
};

export type CompanyCreated = {
  ok: boolean;
  reason: string;
  words: string;
  replayed?: boolean;
  setup_id?: string;
  address?: string;
  display_name?: string;
  signin_on?: boolean;
  signin_reason?: string;
  ticks?: CompanyTicks | null;
};

/** The one sentence shown while no domain has its five ticks (AUTH-69). */
export const VERIFY_FIRST = "Verify your domain first.";
/** The button of the form (AUTH-70). */
export const CREATE_BUTTON = "Create my company account";
/** Help line (AUTH-74): an address as text, never a link that may do nothing. */
export const HELP_LINE = "Need help? Write to resolved@anexomail.com";

/** The same shape rule as SQL E257 company_local_rule257 (a quick answer while typing; the server decides). */
export function localProblem(raw: string): string | null {
  const l = raw.trim().toLowerCase();
  if (!l) return "Type the name you want before the @.";
  if (!/^[a-z0-9]([a-z0-9._-]{0,62}[a-z0-9])?$/.test(l) || l.includes("..")) {
    return "Use letters, numbers, dots, dashes or underscores, and start and end with a letter or a number.";
  }
  if (["postmaster", "abuse", "hostmaster", "webmaster", "noc", "security", "mailer-daemon", "root", "admin", "administrator", "no-reply", "noreply"].includes(l)) {
    return "This name is for a shared mailbox. Choose your own name.";
  }
  return null;
}

/** The same rule as SQL E257 company_display_rule257. */
export function displayProblem(raw: string): string | null {
  const n = raw.trim();
  if (!n) return "Type the name people will see.";
  if ([...n].length > 80) return "The name people see can be up to 80 characters.";
  // eslint-disable-next-line no-control-regex
  if (/[\u0000-\u001f\u007f@<>"\\\u200B-\u200F\u202A-\u202E\u2060-\u2069\uFEFF]/.test(n)) {
    return "The name people see cannot contain @, quotes or angle brackets.";
  }
  return null;
}

/** A first suggestion for the name before the @ from a display name ("Nauman Sherwani" -> "nauman"). Empty when nothing usable. */
export function suggestLocal(display: string | null | undefined): string {
  const first = (display ?? "").trim().toLowerCase().split(/\s+/)[0] ?? "";
  const clean = first.normalize("NFKD").replace(/[^a-z0-9]/g, "");
  return localProblem(clean) ? "" : clean;
}

/** Is the sign-in switch shown at all? Only on the four Business packages (AUTH-68, AUTH-77); the server says so, the form never guesses. */
export function showSigninSwitch(offer: CompanyOffer | null | undefined): boolean {
  return Boolean(offer?.ok && offer.signin_offered);
}

/** Is the switch usable right now (else it is shown off with the server's plain reason)? */
export function signinUsable(offer: CompanyOffer | null | undefined, check: CompanyCheck | null | undefined): boolean {
  if (!showSigninSwitch(offer)) return false;
  if (check?.ok) return check.signin_ready === true;
  return offer?.signin_ready === true;
}

/**
 * One request key per press (IETF Idempotency-Key draft-09): 16 to 128 characters of a closed alphabet. The SAME key is sent again
 * when the same details are retried (so nothing is made twice); new details get a new key.
 */
export function newRequestKey(random: (n: number) => Uint8Array = defaultRandom): string {
  const bytes = random(24);
  let hex = "";
  for (const b of bytes) hex += b.toString(16).padStart(2, "0");
  return `ca-${hex}`;
}

function defaultRandom(n: number): Uint8Array {
  const out = new Uint8Array(n);
  globalThis.crypto.getRandomValues(out);
  return out;
}

/** The details that one key stands for; when they change, the form takes a new key. */
export function payloadSignature(domainId: string, local: string, display: string, signin: boolean): string {
  return [domainId, local.trim().toLowerCase(), display.trim(), signin ? "1" : "0"].join("\n");
}

export type TickRow = { key: "mailbox" | "mail" | "signin" | "passkey"; label: string; state: "done" | "waiting" | "failed" | "off"; note?: string };

/**
 * The four ticks of the finish card (AUTH-71). A tick is green only on the server's word; "mail delivered" stays waiting until the
 * welcome mail is really in the mailbox; a failed send shows one plain line (the Retry button is the form's).
 */
export function tickRows(t: CompanyTicks | null | undefined, passkeyCount: number | null): TickRow[] {
  const rows: TickRow[] = [];
  rows.push({ key: "mailbox", label: "Mailbox made", state: t?.mailbox_made ? "done" : "waiting" });
  if (t?.mail_delivered) rows.push({ key: "mail", label: "Welcome mail delivered", state: "done" });
  else if (t?.welcome_state === "failed") rows.push({ key: "mail", label: "Welcome mail delivered", state: "failed", note: t.welcome_words ?? "The welcome mail could not be sent. Press Retry." });
  else rows.push({ key: "mail", label: "Welcome mail delivered", state: "waiting", note: t?.welcome_words ?? "The welcome mail is on its way." });
  if (t?.signin_asked) rows.push({ key: "signin", label: "Sign in with this address", state: t.signin_on ? "done" : "failed", note: t.signin_on ? undefined : "This address is not switched on for signing in." });
  else rows.push({ key: "signin", label: "Sign in with this address", state: "off", note: "Not asked for. You sign in with your Anexomail name." });
  if (passkeyCount == null) rows.push({ key: "passkey", label: "Passkey", state: "waiting" });
  else if (passkeyCount > 0) rows.push({ key: "passkey", label: "Passkey on this account", state: "done" });
  else rows.push({ key: "passkey", label: "Passkey", state: "off", note: "Add a passkey on your Account page." });
  return rows;
}

/** Keep asking for the ticks only while the welcome mail has not arrived, and not for ever (every 3 s, up to 2 minutes). */
export function keepAsking(t: CompanyTicks | null | undefined, asked: number): boolean {
  if (!t?.ok) return asked < 3;
  return !t.mail_delivered && t.welcome_state !== "failed" && asked < 40;
}

/** Words for an error thrown by a door (status and code), never a raw code on the screen. */
export function doorErrorWords(status: number | undefined, code: string | undefined, message: string | undefined): string {
  if (code === "key_in_use" || status === 409) return "Your company account is being made right now. Please wait a moment.";
  if (code === "key_reused" || status === 422) return "Please press the button again.";
  if (status === 403) return "Only an owner or an admin of the company can do this.";
  if (status === 429) return message && !/[_{}]/.test(message) ? message : "Too many tries. Please wait a moment.";
  if (status === 404 || status === 501 || code === "procedure_not_in_rust" || code === "unknown_proc" || code === "company_not_ready") {
    return "This part is not available yet. Please try again a little later.";
  }
  if (status === 0 || status === 502 || status === 503) return "The service didn't answer. Try again in a moment.";
  return "This could not be done. Please try again.";
}

/** One team invitation of step 4 (AUTH-72): the person's own e-mail (where the invitation goes) and the company address he will get. */
export function teamProblem(personalEmail: string, local: string): string | null {
  const e = personalEmail.trim();
  if (!/^[^\s@<>"]+@[^\s@<>"]+\.[^\s@<>"]+$/.test(e)) return "Type the e-mail address where the invitation should go.";
  return localProblem(local);
}
