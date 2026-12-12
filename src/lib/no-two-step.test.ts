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
});
