// F4-OPEN-4 (S4 Trusted Types). The ONE list of policy names the page may create. The server CSP carries the same list in its
// `trusted-types` directive (server/founder/src/main.rs csp); tt_pure.test.ts fails the build if the two ever differ.
export const TT_POLICIES = ["anexo-kernel-worker", "anexo-rich-inert", "anexo-flare-sw"] as const;
const PROBE = "anexo-rogue-probe";

type TTApi = { createPolicy(n: string, o: Record<string, unknown>): unknown };
export type TTState = { enforced: boolean; violations: number };
const state: TTState = { enforced: false, violations: 0 };
export const ttState = (): TTState => ({ ...state });

// Proof that the allow-list really works in THIS browser: a policy name that is not on the list must be refused.
// Kept in memory only, nothing is sent anywhere, no screen text.
export function ttSelfCheck(w: { trustedTypes?: TTApi }): boolean {
  const tt = w.trustedTypes;
  if (!tt) { state.enforced = false; return false; }
  try { tt.createPolicy(PROBE, {}); state.enforced = false; } catch { state.enforced = true; }
  return state.enforced;
}

// Counts trusted-types violations (a blocked sink or a refused policy name); our own probe is not counted.
export function watchViolations(d: { addEventListener(t: string, f: (e: unknown) => void): void }): void {
  d.addEventListener("securitypolicyviolation", (e) => {
    const v = e as { violatedDirective?: string; sample?: string; blockedURI?: string };
    if (!/trusted-types/.test(v.violatedDirective ?? "")) return;
    if ((v.sample ?? "").includes(PROBE) || (v.blockedURI ?? "").includes(PROBE)) return;
    state.violations += 1;
    console.warn("trusted-types violation", v.violatedDirective, v.sample ?? "");
  });
}
