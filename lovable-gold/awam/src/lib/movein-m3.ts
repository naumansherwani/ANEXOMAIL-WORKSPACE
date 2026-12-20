/**
 * Move-In M3 for the customer page: the few questions (current provider, mailbox count, date window) and the reply to the
 * written plan (accept, or ask for a change). AWAM only, nothing of the Hub.
 * Every rule is decided by the database (SQL E252) and arrives in the answer of the Rust door movein.deal as `m3`.
 * This file only checks the shape and catches a plain typing slip before the request is sent; it never invents an answer.
 */

export type MoveInAnswers = {
  version: number;
  provider: string;
  mailboxes: number;
  from: string;
  to: string;
  note: string | null;
  at: string;
  seq: number;
  text256: string;
};

export type MoveInM3 = {
  can_answer: boolean;
  can_reply: boolean;
  can_ask_change: boolean;
  band: string | null;
  mailboxes_max: number | null;
  window_first_day: string;
  window_last_day: string;
  providers: string[];
  answers: MoveInAnswers | null;
  answers_left: number;
  last_reply: { n: number; reply: "accept" | "change"; note: string | null; at: string; seq: number; text256: string } | null;
  change_pending: boolean;
};

export type AnswersForm = { provider: string; mailboxes: string; from: string; to: string; note: string };

/** The names a person reads for the closed provider list of the database. An unknown value is shown as it is. */
export const PROVIDER_LABELS: Record<string, string> = {
  gmail: "Google Workspace or Gmail",
  outlook: "Microsoft 365 or Outlook",
  zoho: "Zoho Mail",
  imap: "Another provider (IMAP)",
  other: "I am not sure",
};

export function providerLabel(p: string): string {
  return PROVIDER_LABELS[p] ?? p;
}

const DAY = /^\d{4}-\d{2}-\d{2}$/;

/** Is the m3 block of the answer in a shape the page can use? Anything else: the page shows no form. */
export function m3Usable(m: MoveInM3 | null | undefined): m is MoveInM3 {
  return (
    !!m &&
    typeof m.can_answer === "boolean" &&
    typeof m.can_reply === "boolean" &&
    Array.isArray(m.providers) &&
    DAY.test(m.window_first_day ?? "") &&
    DAY.test(m.window_last_day ?? "")
  );
}

/** Whole days between two YYYY-MM-DD days, read from the text (never through the browser's time zone). */
export function daysBetween(from: string, to: string): number | null {
  if (!DAY.test(from) || !DAY.test(to)) return null;
  const a = Date.UTC(+from.slice(0, 4), +from.slice(5, 7) - 1, +from.slice(8, 10));
  const b = Date.UTC(+to.slice(0, 4), +to.slice(5, 7) - 1, +to.slice(8, 10));
  return Math.round((b - a) / 86_400_000);
}

/**
 * A plain typing slip, told before anything is sent (the same sentences the database answers). null = nothing wrong here;
 * the database still decides.
 */
export function answersFormError(f: AnswersForm, m: MoveInM3): string | null {
  if (!m.providers.includes(f.provider)) return "Choose your current email provider from the list.";
  const n = Number(f.mailboxes);
  if (f.mailboxes.trim() === "" || !Number.isInteger(n)) return "Enter how many mailboxes you want to move.";
  if (n < 1) return "Enter at least 1 mailbox.";
  if (m.mailboxes_max != null && n > m.mailboxes_max)
    return "That is more mailboxes than your booked move covers. Enter a number inside your booked size, or write to us to change the size.";
  if (!DAY.test(f.from) || !DAY.test(f.to)) return "Choose the first and the last day that suit you for the switch.";
  const len = daysBetween(f.from, f.to);
  if (len == null || len < 0) return "The last day must be on or after the first day.";
  if (f.from < m.window_first_day) return "Choose a first day at least 7 days from today, so we have time to prepare your plan.";
  if (len > 60) return "Choose a window of 60 days or less.";
  if (f.to > m.window_last_day) return "Choose a window that ends within one year.";
  if (f.note.length > 1000) return "Your note is too long or has characters we can not save. Use up to 1000 plain characters.";
  return null;
}

/** The change request needs words: what to change, at least 10 characters. */
export function changeNoteError(note: string): string | null {
  const t = note.trim();
  if (t.length < 10) return "Tell us what to change in the plan, in at least 10 characters.";
  if (t.length > 1000) return "Your note is too long or has characters we can not save. Use up to 1000 plain characters.";
  return null;
}

const MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];

/** "14 January 2027", read from the text. A value that is not a day comes back as it is. */
export function dayWords(d: string): string {
  if (!DAY.test(d)) return d;
  const m = +d.slice(5, 7);
  if (m < 1 || m > 12) return d;
  return `${+d.slice(8, 10)} ${MONTHS[m - 1]} ${d.slice(0, 4)}`;
}

/** One line of what we have on record. */
export function answersSummary(a: MoveInAnswers): string {
  const boxes = a.mailboxes === 1 ? "1 mailbox" : `${a.mailboxes} mailboxes`;
  return `${providerLabel(a.provider)} · ${boxes} · switch between ${dayWords(a.from)} and ${dayWords(a.to)}`;
}

/** The first values of the form: what is on record, else empty with the earliest allowed first day. */
export function initialAnswers(m: MoveInM3): AnswersForm {
  const a = m.answers;
  return {
    provider: a?.provider ?? "",
    mailboxes: a ? String(a.mailboxes) : "",
    from: a?.from ?? "",
    to: a?.to ?? "",
    note: a?.note ?? "",
  };
}

/** The sentence of a refused request: the database's own plain words when it sent them, else one safe sentence. */
export function m3ErrorText(e: unknown): string {
  const msg = (e as { message?: string } | null)?.message ?? "";
  const code = (e as { code?: string } | null)?.code ?? "";
  if (code.startsWith("answer_unverified")) return "We could not confirm the answer from our server. Refresh the page to see what was saved.";
  if (msg && msg.length <= 240 && !/[{}<>]|\bSQL\b|PGRST|rpc/i.test(msg)) return msg;
  return "This could not be saved. Please try again.";
}
