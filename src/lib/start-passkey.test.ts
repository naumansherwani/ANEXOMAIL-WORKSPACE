// AW-PASSKEY-FIRST (his 1 Jan 2027 05:23 and 06:34 words): start-passkey, password-rule, the recovery link of the browser side.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { newPasswordOk, PASSWORD_PARTS, PASSWORD_RULE } from "./password-rule";
import { NO_PASSKEY_HERE, READER_WORDS, makeStartPasskey } from "./start-passkey";
import { signalPasskeyNamed } from "./passkey-signal";
import { recoverToken, recoverWith } from "./signin";

const read = (f: string) => readFileSync(f, "utf8");

describe("the password rule", () => {
  test("letters, numbers and a special character, 6 to 15: the same as the engine", () => {
    for (const p of ["Horse-9-Batt", "abc12!", "نام12!ab", "a1!a1!a1!a1!a1!"]) expect(newPasswordOk(p), p).toBe(true);
    for (const p of ["", "abcdef", "123456", "abc123", "abc!!!", "123!!!", "a1!", "abcdefghij12345!", "abc 123"]) expect(newPasswordOk(p), p).toBe(false);
    expect(read("server/rust/acctx_core.rs")).toContain(PASSWORD_RULE);
    expect(PASSWORD_PARTS.length).toBe(4);
  });
});

describe("the passkey before the payment", () => {
  test("a browser without passkeys says so and the payment stays free", async () => {
    await expect(makeStartPasskey("k")).rejects.toThrow(NO_PASSKEY_HERE);
    const s = read("src/components/auth/StartPasskey.tsx");
    expect(s).toContain("I will make it after the payment");
    expect(s).toContain("onClick={onPay}");
  });
  test("plain words for each device, no word of the engine", () => {
    for (const w of [...Object.values(READER_WORDS), NO_PASSKEY_HERE]) expect(w).not.toMatch(/webauthn|credential|sql|rust|token|hash/i);
    expect(Object.keys(READER_WORDS)).toEqual(["this_device", "phone", "machine"]);
  });
  test("the name goes to the device only for a well formed number", async () => {
    const got: unknown[] = [];
    const scope = { signalCurrentUserDetails: async (o: unknown) => void got.push(o) };
    expect(await signalPasskeyNamed("bad handle!", "a@anexomail.com", scope, "anexomail.com")).toBe(false);
    expect(await signalPasskeyNamed("YWJjYWJjYWJjYWJjYWJj", "a@anexomail.com", scope, "anexomail.com")).toBe(true);
    expect(got).toEqual([{ rpId: "anexomail.com", userId: "YWJjYWJjYWJjYWJjYWJj", name: "a@anexomail.com", displayName: "a@anexomail.com" }]);
  });
});

describe("the recovery link", () => {
  test("only a whole secret behind # counts", () => {
    const k = "a".repeat(64);
    expect(recoverToken("#link=" + k)).toBe(k);
    for (const h of ["", "#link=", "#link=" + k + "0", "#link=" + k.toUpperCase(), "?link=" + k, "#x=1&link=" + k]) expect(recoverToken(h), h).toBeNull();
  });
  test("a right password gives word of a mail, never a sign-in", async () => {
    let kept = 0;
    const r = { rust: async () => ({ link_sent: true, hint: "re***@x" }) as never, old: async () => { throw new Error("no old road"); }, keep: () => void kept++ };
    expect(await recoverWith<unknown>(r, "a@anexomail.com", "Horse-9-Batt")).toEqual({ link_sent: true, hint: "re***@x" });
    expect(kept).toBe(0);
  });
});
