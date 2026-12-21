/**
 * G4 (21 Dec 2026, his word OPTION C): what the customer sees right after Polar takes the payment,
 * for EVERY package (Basic, Pro, Business, Business Pro, Business Premium, Business Max): the same page,
 * the same words; the plan he chose is the one the engine switches on.
 *
 * Pure rules only (no React): the words, which scene is shown, and the state of the three steps.
 * No percentage, no countdown, no time promise, no refund word, no technology word (his rules).
 */

export const SETUP_HEADING = "Setting up your plan";
export const SETUP_BODY = "We have your payment and are activating your account now.";
export const SETUP_STEPS = ["Payment received", "Activating your account", "Opening your workspace"] as const;

/** How long the third step shows before the original ANEXOMAIL loader takes over, and how long the loader runs before the workspace opens. */
export const OPENING_MS = 1100;
export const LOADER_MS = 1900;

export type CheckoutStatus = "loading" | "success" | "failed" | "missing";
export type SetupView = "checking" | "activating" | "opening" | "loader" | "failed" | "missing";
export type StepState = "ok" | "now" | "idle";

/**
 * Which scene the checkout page shows.
 * paid = Polar has said the checkout is confirmed or succeeded (the money is taken);
 * settled = our own engine has switched the plan on; handoff = the third step has been shown long enough.
 */
export function setupView(o: { status: CheckoutStatus; paid: boolean; settled: boolean; handoff: boolean }): SetupView {
  if (o.status === "missing") return "missing";
  if (o.status === "failed") return "failed";
  if (o.status === "success" && o.settled) return o.handoff ? "loader" : "opening";
  if (o.paid || o.status === "success") return "activating";
  return "checking";
}

/** The three steps for a view: the first is always done once the money is taken; the last moves only after the switch-on. */
export function setupSteps(view: SetupView): [StepState, StepState, StepState] {
  if (view === "opening" || view === "loader") return ["ok", "ok", "now"];
  if (view === "activating") return ["ok", "now", "idle"];
  return ["idle", "idle", "idle"];
}

/** Polar's own words for a checkout whose money is taken. */
export function polarPaid(status: string | undefined | null): boolean {
  return status === "confirmed" || status === "succeeded";
}
