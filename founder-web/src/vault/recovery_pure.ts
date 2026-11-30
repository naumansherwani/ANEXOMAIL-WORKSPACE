// FV-14 (1 Dec 2026): the founder Security folder RECOVERY card, pure part (no network, no DOM). Founder-native (the Desk has no vault recovery); the server answers closed words and numbers only (server vault.rs recovery_body).
export type Rec = { state: "none" | "open" | "cancelled" | "completed"; hours_left: number; can_complete: boolean; alerts_sent: number };
const STATES = ["none", "open", "cancelled", "completed"];
/** The recovery answer, or null for anything that is not exactly the shape the server sends (a doubt is never shown as a state). */
export function parseRec(b: unknown): Rec | null {
  if (!b || typeof b !== "object") return null;
  const o = b as Record<string, unknown>;
  if (o.why !== "ok" || typeof o.state !== "string" || !STATES.includes(o.state)) return null;
  const n = (k: string) => (typeof o[k] === "number" && Number.isInteger(o[k]) && (o[k] as number) >= 0 && (o[k] as number) <= 100000 ? (o[k] as number) : 0);
  return { state: o.state as Rec["state"], hours_left: n("hours_left"), can_complete: o.can_complete === true, alerts_sent: n("alerts_sent") };
}
export const REC_WORDS: Record<string, string> = {
  ok: "Done.", bad_input: "The request was not understood.", not_founder: "Only the founder can do this.",
  nothing_to_recover: "There is no vault passkey to recover. Register your first two passkeys above instead.",
  already_open: "A recovery is already running.", no_open_recovery: "No recovery is running.", not_ready: "The 72 hours are not over yet.", refused: "The server refused this.",
};
export const sayRec = (why: unknown): string => (typeof why === "string" && REC_WORDS[why]) || REC_WORDS.refused;
export function headline(r: Rec | null): string {
  if (!r) return "Recovery status is not available right now.";
  if (r.state === "none") return "No recovery is running.";
  if (r.state === "cancelled") return "The last recovery was cancelled. Your passkeys are unchanged.";
  if (r.state === "completed") return "The last recovery finished: the old passkeys were retired. Register two new passkeys and make a new key above.";
  return r.can_complete ? "The 72 hours are over. You can finish the recovery or cancel it." : `A recovery is running: ${r.hours_left} hour${r.hours_left === 1 ? "" : "s"} left. Your phone is alerted every hour.`;
}
export const EXPLAIN = "Lost every vault passkey? Recovery waits 72 hours first, alerts your phone every hour, and you can cancel it with one click at any time. It never opens the vault and cannot bring the old key back: when it finishes it retires the old passkeys so you can register new ones and make a NEW key.";
