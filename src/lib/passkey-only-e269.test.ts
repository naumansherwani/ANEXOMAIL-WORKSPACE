// E269 (his 24 Dec 2026 Golden Rules): the browser side of passkey-only sign-in and the recovery door.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { PASSKEY_ONLY_NOTE, RECOVERED_NOTE, RECOVERY_NOT_READY, recoverWith } from "./signin";
import { PUBLIC_VERIFIED, SignInRoadNotReady } from "./answer-verify";

describe("E269 passkey-only sign-in", () => {
  test("the recovery door is a signed door on both sides (server list equals browser list)", () => {
    expect(PUBLIC_VERIFIED).toContain("auth.recovery.password");
    const core = readFileSync(new URL("../../server/rust/ansign_core.rs", import.meta.url), "utf8");
    expect(core).toContain('"/rpc/auth.recovery.password"');
  });
  test("recovery uses only the Rust door and stores the refresh token", async () => {
    let kept = "";
    const r = { rust: async (p: string) => (p === "auth.recovery.password" ? { token: "t1", refresh_token: "r1" } : null), old: async () => { throw new Error("old road must not be asked"); }, keep: (x: unknown) => { kept = String(x); } };
    const a = await recoverWith<{ token: string }>(r, "a@anexomail.com", "secret1");
    expect(a.token).toBe("t1");
    expect(kept).toBe("r1");
  });
  test("an engine without the door gives plain words, never the old road", async () => {
    const r = { rust: async () => { throw new SignInRoadNotReady("x"); }, old: async () => { throw new Error("old road must not be asked"); }, keep: () => {} };
    await expect(recoverWith(r, "a@anexomail.com", "secret1")).rejects.toThrow(RECOVERY_NOT_READY);
  });
  test("plain words, one line, no backend word", () => {
    for (const t of [PASSKEY_ONLY_NOTE, RECOVERED_NOTE]) {
      expect(t).not.toMatch(/sql|rust|E269|token|ledger|dbsc/i);
    }
    expect(PASSKEY_ONLY_NOTE.length).toBeLessThan(140);
  });
  test("the sign-in page shows the note and the recovery button for passkey_only", () => {
    const page = readFileSync(new URL("../routes/auth.tsx", import.meta.url), "utf8");
    expect(page).toContain("PASSKEY_ONLY_NOTE");
    expect(page).toContain('e.code === "passkey_only"');
    expect(page).toContain("Recover my account");
    // his 1 Jan 2027 word: no password box and no link alone beside the passkey on the awam sign-in
    expect(page).toContain("if (keyForm) return passkey();");
    expect(page).toContain("{!keyForm && mode !== \"link\"");
  });
});
