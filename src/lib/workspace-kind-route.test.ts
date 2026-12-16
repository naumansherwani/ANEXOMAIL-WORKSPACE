import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { signInRouteKind, storedWorkspaceKind } from "./workspace-kind-route";

describe("BL-AWAM-BPS-21 the sign-in way reads only the stored kind", () => {
  test("stored kind is read exactly, nothing is guessed", () => {
    expect(storedWorkspaceKind({ workspace_kind: "personal" })).toBe("personal");
    expect(storedWorkspaceKind({ workspace_kind: " Business " })).toBe("business");
    expect(storedWorkspaceKind({ workspace_kind: "" })).toBeNull();
    expect(storedWorkspaceKind({})).toBeNull();
    expect(storedWorkspaceKind(null)).toBeNull();
    expect(storedWorkspaceKind("personal")).toBeNull();
  });

  test("a new Basic or Pro buyer (nothing stored) takes the company way", () => {
    expect(signInRouteKind({ preferences: {} })).toBe("business");
    expect(signInRouteKind({})).toBe("business");
    expect(signInRouteKind(null)).toBe("business");
  });

  test("an account that is already personal keeps its path; business stays business", () => {
    expect(signInRouteKind({ preferences: { workspace_kind: "personal" } })).toBe("personal");
    expect(signInRouteKind({ preferences: { workspace_kind: "business" } })).toBe("business");
  });

  test("the three entry points no longer decide from the guessed account_kind", () => {
    for (const f of ["src/routes/auth.tsx", "src/routes/claim.tsx", "src/routes/onboarding.tsx"]) {
      const src = readFileSync(f, "utf8");
      expect(src).toContain("signInRouteKind(");
      expect(src).not.toMatch(/account_kind\s*===\s*"personal"/);
    }
  });
});
