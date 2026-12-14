import { describe, expect, test } from "bun:test";
import { b64urlOfText, isUnknownPasskeyError, passkeySignalSupport, signalAcceptedPasskeys, signalPasskeyName, signalUnknownPasskey } from "./passkey-signal";

// S5 TWO-ID: the WebAuthn Signal API calls (feature-detected, never throw, nothing leaves the browser).
const UID = "0f8fad5b-d9cb-469f-a165-70867728950e";
const CRED = "A".repeat(43);

function fake() {
  const calls: Array<[string, unknown]> = [];
  return {
    calls,
    scope: {
      signalCurrentUserDetails: async (o: unknown) => void calls.push(["name", o]),
      signalAllAcceptedCredentials: async (o: unknown) => void calls.push(["accepted", o]),
      signalUnknownCredential: async (o: unknown) => void calls.push(["unknown", o]),
    },
  };
}

describe("passkey signals", () => {
  test("user id is the base64url of the account id text (the form the server registers)", () => {
    expect(b64urlOfText("abc")).toBe("YWJj");
    expect(b64urlOfText(UID)).not.toMatch(/[+/=]/);
  });
  test("the shown name becomes the company address", async () => {
    const f = fake();
    expect(await signalPasskeyName(UID, " Ali@Example.com ", f.scope, "anexomail.com")).toBe(true);
    expect(f.calls[0]).toEqual(["name", { rpId: "anexomail.com", userId: b64urlOfText(UID), name: "ali@example.com", displayName: "ali@example.com" }]);
  });
  test("a browser without the Signal API (Firefox) is simply not told", async () => {
    expect(await signalPasskeyName(UID, "ali@example.com", {}, "anexomail.com")).toBe(false);
    expect(await signalAcceptedPasskeys(UID, [CRED], {}, "anexomail.com")).toBe(false);
    expect(await signalUnknownPasskey(CRED, {}, "anexomail.com")).toBe(false);
    expect(passkeySignalSupport({})).toEqual({ name: false, accepted: false, unknown: false });
  });
  test("a bad account id, an empty name or a missing site name tells nothing", async () => {
    const f = fake();
    expect(await signalPasskeyName("not-a-uuid", "ali@example.com", f.scope, "anexomail.com")).toBe(false);
    expect(await signalPasskeyName(UID, "  ", f.scope, "anexomail.com")).toBe(false);
    expect(await signalPasskeyName(UID, "ali@example.com", f.scope, "")).toBe(false);
    expect(f.calls.length).toBe(0);
  });
  test("an EMPTY or incomplete accepted list is never sent (it would hide every passkey)", async () => {
    const f = fake();
    expect(await signalAcceptedPasskeys(UID, [], f.scope, "anexomail.com")).toBe(false);
    expect(await signalAcceptedPasskeys(UID, [CRED, null], f.scope, "anexomail.com")).toBe(false);
    expect(await signalAcceptedPasskeys(UID, [CRED, "bad id!"], f.scope, "anexomail.com")).toBe(false);
    expect(f.calls.length).toBe(0);
    expect(await signalAcceptedPasskeys(UID, [CRED], f.scope, "anexomail.com")).toBe(true);
    expect(f.calls[0][0]).toBe("accepted");
  });
  test("an unknown passkey is signalled only for the server's passkey_unknown answer", async () => {
    const f = fake();
    expect(isUnknownPasskeyError({ code: "passkey_unknown" })).toBe(true);
    expect(isUnknownPasskeyError(new Error("passkey_unknown"))).toBe(true);
    expect(isUnknownPasskeyError({ code: "invalid_credentials" })).toBe(false);
    expect(await signalUnknownPasskey(CRED, f.scope, "anexomail.com")).toBe(true);
    expect(f.calls[0]).toEqual(["unknown", { rpId: "anexomail.com", credentialId: CRED }]);
  });
  test("a throwing browser never breaks the page", async () => {
    const scope = { signalCurrentUserDetails: async () => { throw new Error("x"); } };
    expect(await signalPasskeyName(UID, "ali@example.com", scope, "anexomail.com")).toBe(false);
  });
});
