/**
 * Which way a signed-in account is sent at sign-in, claim and onboarding (BL-AWAM-BPS-21, 16 Dec 2026).
 *
 * His word (2 Nov 2026): personal packages are retired, a NEW account always goes to the company step;
 * only an account that was ALREADY personal keeps its old path. His word (16 Dec 2026): Basic and Pro
 * follow the Business way, and the Basic card promise "Bring your own company domain (1 domain)" must
 * be true for every Basic buyer.
 *
 * The loophole this closes: `session.user.account_kind` is NOT a stored fact. The server fills it from
 * the profile and, when nothing is stored, GUESSES it from the plan (Basic and Pro guess "personal").
 * The three entry points (auth, claim, onboarding) used that guess, so every new Basic or Pro buyer was
 * stamped personal for good, never saw the Domains page, and billing then refused a plan change
 * (convert_to_business_first). The decision now reads ONLY what is stored in the profile
 * (preferences.workspace_kind), which the session already sends.
 */

export type RouteKind = "personal" | "business";

/** The kind written in the profile, or null when nothing was ever stored. Never a guess from the plan. */
export function storedWorkspaceKind(preferences: unknown): RouteKind | null {
  if (!preferences || typeof preferences !== "object") return null;
  const raw = (preferences as Record<string, unknown>).workspace_kind;
  const k = String(raw ?? "")
    .trim()
    .toLowerCase();
  return k === "personal" || k === "business" ? k : null;
}

/**
 * The way to send this account: "personal" only when the profile already says personal,
 * every other account (a new buyer of any package included) takes the company way.
 */
export function signInRouteKind(user: { preferences?: unknown } | null | undefined): RouteKind {
  return storedWorkspaceKind(user?.preferences) === "personal" ? "personal" : "business";
}
