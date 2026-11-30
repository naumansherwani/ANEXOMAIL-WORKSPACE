import { describe, expect, test } from "bun:test";
import { b64u, fromHex, nextStep, parseState, say, saltFor, stepList, toHex, unb64u, WORDS } from "./desk_vault_pure";
describe("vault pure", () => {
  test("hex and base64url round trip", () => { const b = new Uint8Array([0, 1, 250, 255, 63, 62]); expect(fromHex(toHex(b))).toEqual(b); expect(unb64u(b64u(b))).toEqual(b); expect(b64u(b)).not.toMatch(/[+/=]/); expect(() => fromHex("zz")).toThrow(); });
  test("salt is 32 bytes, stable and per credential", async () => { const a = await saltFor("aa"), b = await saltFor("bb"); expect(a).toMatch(/^[0-9a-f]{64}$/); expect(a).not.toBe(b); expect(await saltFor("aa")).toBe(a); });
  test("next step", () => {
    const pk = (n: number) => Array.from({ length: n }, (_, i) => ({ cred: "a" + i, prf: true, label: "k" }));
    expect(nextStep([], { state: "none" })).toBe("passkeys"); expect(nextStep(pk(1), { state: "none" })).toBe("passkeys");
    expect(nextStep([...pk(1), { cred: "bb", prf: false, label: "hello" }], { state: "none" })).toBe("passkeys");
    expect(nextStep(pk(2), { state: "none" })).toBe("make"); expect(nextStep(pk(2), { state: "active" })).toBe("done");
  });
  test("state parser refuses junk and non-hex credential ids", () => {
    expect(parseState(null)).toBeNull(); expect(parseState({ vault: { state: "none" } })).toBeNull();
    const s = parseState({ vault: { state: "none" }, passkeys: [{ cred: "ab12", prf: true, label: "x".repeat(200) }, { cred: "'; drop", prf: true }] });
    expect(s?.passkeys.length).toBe(1); expect(s?.passkeys[0].label.length).toBe(60);
  });
  test("every word is plain and unknown words are refused", () => { expect(say("no_fresh_touch")).toMatch(/expired/); expect(say("drop table")).toBe("Refused."); for (const w of Object.values(WORDS)) expect(w).not.toMatch(/_/); });
  test("steps", () => { const l = stepList([{ cred: "a", prf: true, label: "" }], { state: "none" }); expect(l.map((x) => x.done)).toEqual([true, false, false]); });
});
