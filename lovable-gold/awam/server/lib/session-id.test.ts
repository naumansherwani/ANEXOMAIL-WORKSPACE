import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { tokenSessionId } from "./session-id";

const tok = (payload: unknown) => `h.${Buffer.from(JSON.stringify(payload)).toString("base64url")}.sig`;
const SID = "0b0c1d2e-3f40-4a5b-8c6d-7e8f90a1b2c3";

describe("AW-SIGNIN S1: the sign-in session id of a token", () => {
  test("is read from the claim, lower case", () => {
    expect(tokenSessionId(tok({ sub: "u", session_id: SID }))).toBe(SID);
    expect(tokenSessionId(tok({ session_id: SID.toUpperCase() }))).toBe(SID);
  });
  test("anything else is null (no claim, not a uuid, not a token, a number)", () => {
    for (const t of ["", "a.b", "a.b.c.d", "h.!!!.sig", tok({ sub: "u" }), tok({ session_id: "x" }), tok({ session_id: 12 }), tok({ session_id: `${SID}'--` })]) {
      expect(tokenSessionId(t)).toBeNull();
    }
  });
  test("the sign-in code writes ONE row per sign-in session through the SQL door, and a failure never stops a sign-in", () => {
    const src = readFileSync(new URL("../routes/auth.ts", import.meta.url), "utf8");
    const body = src.slice(src.indexOf("async function saveSession("), src.indexOf("/** FOUNDER PROTOCOL: authority"));
    expect(body).toContain('rpc("session_touch233"');
    expect(body).toContain("p_sid: sid");
    expect(body).toContain('onConflict: "token_hash"'); // the old row stays as the path before E233 is installed
    expect(body.match(/catch \{/g)?.length).toBe(2);
  });
});
