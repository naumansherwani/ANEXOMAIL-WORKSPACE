// His 14 Dec 2026 02:16 PKT word: every plan card ends with "For further guidance,
// please visit our policy page"; a click goes straight to the policy page, and its
// "<-" button brings the person straight back to the page he came from.
// Pure rules only: the return address is ONLY an internal path of this site
// (starts with one "/", never "//" or a scheme), so the link can never send a
// person to another website (no open redirect).

export const POLICY_PATH = "/billing-policy";
export const POLICY_HASH = "billing-and-renewal";

const ALLOWED = /^\/[A-Za-z0-9/_\-.]*$/;

export function safeReturn(from: unknown): string | undefined {
  if (typeof from !== "string") return undefined;
  if (from.length === 0 || from.length > 200) return undefined;
  if (from.startsWith("//") || from.includes("\\") || from.includes("..")) return undefined;
  if (!ALLOWED.test(from)) return undefined;
  if (from === POLICY_PATH) return undefined;
  return from;
}

export function returnTarget(from: unknown): string {
  return safeReturn(from) ?? "/";
}
