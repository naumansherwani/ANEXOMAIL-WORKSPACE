// his 10 Nov 2026 law (docs/claude/AWAM-NO-2FA-10NOV.md): the awam account page offers NO second step, not even optional.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

const page = readFileSync(new URL("../routes/app.account.tsx", import.meta.url), "utf8");

describe("awam account page has no two-step sign-in", () => {
  test("the TwoStepCard is neither imported nor mounted", () => {
    expect(page).not.toContain("import { TwoStepCard }");
    expect(page).not.toContain("<TwoStepCard");
  });
  test("a passkey and a password change stay on the page", () => {
    expect(page).toContain("Add a passkey");
    expect(page).toContain("Change password");
  });
  test("the page description does not promise two-step verification (AUTH-2)", () => {
    expect(page).not.toContain("two-step verification");
    expect(page).toContain("manage your passkeys and password");
  });
  test("two-step is retired everywhere (his 16 Dec 2026 05:45 word): no /mfa route, no second-step call, no card file", () => {
    const server = readFileSync(new URL("../../server/routes/auth.ts", import.meta.url), "utf8");
    for (const r of ['"/mfa"', '"/mfa/enroll"', '"/mfa/enroll/confirm"', '"/mfa/verify"', '"/mfa/disable"']) expect(server).not.toContain(`authRouter.post(${r}`);
    expect(server).not.toContain('authRouter.get("/mfa"');
    expect(server).toContain('res.status(403).json({ error: "two_step_retired", message: TWO_STEP_MESSAGE });');
    const signin = readFileSync(new URL("../routes/auth.tsx", import.meta.url), "utf8");
    expect(signin).not.toContain("/api/auth/mfa/verify");
    expect(signin).not.toContain("setChallengeId(res.challenge_id)");
    expect(() => readFileSync(new URL("../components/app/security/TwoStepCard.tsx", import.meta.url), "utf8")).toThrow();
  });
  test("the social sign-in callback goes to the Rust door first (his 16 Dec 2026 05:45 word)", () => {
    const cb = readFileSync(new URL("../routes/auth_.callback.tsx", import.meta.url), "utf8");
    expect(cb).toContain("await exchangeSignInCode<Result>(code, {");
    expect(cb).not.toContain('api<Result>("/api/auth/oauth/callback"');
  });
});
