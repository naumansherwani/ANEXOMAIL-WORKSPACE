// RESOLUTION HUB M5 (BL-HUB-MOVEIN, card Managed Move-In, R4-11 / B7), 21 Dec 2026. Pure parsing of the one read-only door /desk/v1/movein/board. Fail-closed: anything that is not exactly the agreed shape
// (or whose numbers do not add up) is null and the screen says "Data unavailable". The SAME rule lives in SQL AD83 fadm_movein_valid and in the Desk server movein.rs shape_ok (three layers, one rule).
// Counts only: never a company, an address, a domain, a reference or a person. Zero is data, always shown as a number.
import type { Trend } from "./desk_customers_pure";
export type { Trend };
export const TOP_KEYS = ["generated_at", "open_moves", "stuck_ours_24h", "waiting_customer", "due_this_month", "slots_left_month", "waitlist", "handed_over", "steps", "slots", "look"] as const;
export const LOOK_KEYS = ["open_problems", "dns_failing", "copy_failed", "step_without_receipt", "paid_without_move"] as const;
export type LookKey = (typeof LOOK_KEYS)[number];
export type Step = { step: number; count: number; ours: number; theirs: number };
export type Slot = { month: string; booked: number; total: number };
export type MoveIn = { generated_at: string; open_moves: number; stuck_ours_24h: number; waiting_customer: number; due_this_month: number; slots_left_month: number; waitlist: number; handed_over: number; steps: Step[]; slots: Slot[]; look: Record<LookKey, number> };
export type Board = { d: MoveIn; spark: (number | null)[]; trend: Trend };
const nat = (x: unknown): x is number => typeof x === "number" && Number.isInteger(x) && x >= 0 && x <= 999_999_999;
const rec = (x: unknown): Record<string, unknown> | null => (x && typeof x === "object" && !Array.isArray(x) ? (x as Record<string, unknown>) : null);
const MONTH = /^20\d{2}-(0[1-9]|1[0-2])$/;
export function parseBoard(j: unknown): Board | null {
  const o = rec(j), c = rec(o?.movein), s = rec(o?.series);
  if (!o || !c || !s || Object.keys(c).length !== TOP_KEYS.length || TOP_KEYS.some((k) => !(k in c))) return null;
  if (typeof c.generated_at !== "string" || !c.generated_at || c.generated_at.length > 40) return null;
  const { open_moves, stuck_ours_24h, waiting_customer, due_this_month, slots_left_month, waitlist, handed_over } = c;
  if (![open_moves, stuck_ours_24h, waiting_customer, due_this_month, slots_left_month, waitlist, handed_over].every(nat)) return null;
  if (!Array.isArray(c.steps) || c.steps.length !== 12 || !Array.isArray(c.slots) || c.slots.length !== 6) return null;
  const steps: Step[] = []; let cnt = 0, ours = 0, theirs = 0;
  for (let i = 0; i < 12; i++) {
    const g = rec(c.steps[i]);
    if (!g || Object.keys(g).length !== 4 || g.step !== i || !nat(g.count) || !nat(g.ours) || !nat(g.theirs) || g.ours + g.theirs > g.count) return null;
    if (i <= 10) { cnt += g.count; ours += g.ours; theirs += g.theirs; } else if (g.count !== handed_over || g.ours !== 0 || g.theirs !== 0) return null;
    steps.push({ step: i, count: g.count, ours: g.ours, theirs: g.theirs });
  }
  if (cnt !== open_moves || theirs !== waiting_customer || (stuck_ours_24h as number) > ours) return null;
  const slots: Slot[] = [];
  for (let i = 0; i < 6; i++) {
    const g = rec(c.slots[i]);
    if (!g || Object.keys(g).length !== 3 || typeof g.month !== "string" || !MONTH.test(g.month) || !nat(g.booked) || !nat(g.total)) return null;
    if (i === 0 && (slots_left_month !== Math.max(g.total - g.booked, 0) || (due_this_month as number) > g.booked)) return null;
    slots.push({ month: g.month, booked: g.booked, total: g.total });
  }
  const l = rec(c.look);
  if (!l || Object.keys(l).length !== LOOK_KEYS.length || LOOK_KEYS.some((k) => !nat(l[k]))) return null;
  if ((l.dns_failing as number) > (open_moves as number) || (l.copy_failed as number) > (open_moves as number)) return null;
  if (!Array.isArray(s.spark) || s.spark.length !== 24 || !s.spark.every((x) => x === null || nat(x)) || !["up", "steady", "down", "unknown"].includes(s.trend as string)) return null;
  const look = Object.fromEntries(LOOK_KEYS.map((k) => [k, l[k] as number])) as Record<LookKey, number>;
  return { d: { generated_at: c.generated_at, open_moves: open_moves as number, stuck_ours_24h: stuck_ours_24h as number, waiting_customer: waiting_customer as number, due_this_month: due_this_month as number, slots_left_month: slots_left_month as number, waitlist: waitlist as number, handed_over: handed_over as number, steps, slots, look }, spark: s.spark as (number | null)[], trend: s.trend as Trend };
}
/** The 11 customer steps (docs/claude/MOVE-IN-11-STEPS-21DEC.md, SQL E251 movein_stage_map251). Index = step number; 0 = on hold. */
export const STEP_TITLES = ["On hold", "Move-In booked", "Your details", "Written plan sent", "Plan accepted", "Preparing, then ready to copy", "Copying the mail", "Copy checked", "Switch date set", "Switched", "Checked after the switch", "Handed over"] as const;
export const COUNT_WORDS: { key: "open_moves" | "stuck_ours_24h" | "waiting_customer" | "due_this_month" | "slots_left_month" | "waitlist"; label: string; hint: string }[] = [
  { key: "open_moves", label: "Open moves", hint: "Not yet handed over" },
  { key: "stuck_ours_24h", label: "Stuck on our side, 24 h", hint: "No step forward in 24 hours and the next step is ours" },
  { key: "waiting_customer", label: "Waiting for the customer", hint: "Clock paused while the customer answers" },
  { key: "due_this_month", label: "Due this month", hint: "Booked to switch this calendar month" },
  { key: "slots_left_month", label: "Slots left this month", hint: "Free move slots this calendar month" },
  { key: "waitlist", label: "On the waiting list", hint: "Waiting for a free month" },
];
export const LOOK_WORDS: Record<LookKey, string> = { open_problems: "Open problems on a move", dns_failing: "Domain records failing after the switch", copy_failed: "Copy check not passed", step_without_receipt: "Step change without its signed receipt", paid_without_move: "Paid move with no move opened" };
/** The two counts that must always be 0; anything else is hot. */
export const MUST_BE_ZERO: LookKey[] = ["step_without_receipt", "paid_without_move"];
export const TREND_WORDS: Record<Trend, string> = { up: "More open moves than 24 hours ago", steady: "Same as 24 hours ago", down: "Fewer open moves than 24 hours ago", unknown: "No 24-hour history yet" };
export const NOT_YOURS = "This is for people who may open a customer.";
export const NOTE = "Counts only. No company, address or mail is shown here. To look inside one move, send a request with a case number on Customer data access; the customer approves it with their passkey and every look is one line on that company's own record.";
export function headline(d: MoveIn): string {
  if (d.open_moves === 0) return d.handed_over === 0 ? "No move has been booked yet." : "No move is open now.";
  return `${d.open_moves} ${d.open_moves === 1 ? "move is" : "moves are"} open.`;
}
/** Who the step waits on: "us", "customer", "both" or "" (nobody is on the step). */
export function waitsOn(s: Step): "us" | "customer" | "both" | "" { return s.ours > 0 && s.theirs > 0 ? "both" : s.theirs > 0 ? "customer" : s.ours > 0 ? "us" : ""; }
const MON = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
/** "2026-12" -> "Dec 2026" (read from the text, never through the browser clock). */
export function monthWords(m: string): string { return MONTH.test(m) ? `${MON[Number(m.slice(5)) - 1]} ${m.slice(0, 4)}` : m; }
export function share(part: number, whole: number): number { return whole <= 0 ? 0 : Math.min(100, Math.round((part / whole) * 100)); }
