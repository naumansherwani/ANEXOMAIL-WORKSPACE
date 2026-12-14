import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { NOTE_COMPANY, NOTE_PRIMARY, signInNamesView } from "./signin-names-pure";
import type { SignInNames } from "./account-doors";

const base: SignInNames = { ok: true, primary: "ali@anexomail.com", active: null, names: [], candidates: [], can_add: false, add_hint: null, display_name: "ali@anexomail.com" };

describe("Sign-in names section (S5 TWO-ID)", () => {
  test("before a company address: only name@anexomail.com, always on, never removable", () => {
    const v = signInNamesView(base, "ali@anexomail.com");
    expect(v.rows).toEqual([{ address: "ali@anexomail.com", note: NOTE_PRIMARY, removable: false }]);
    expect(v.canAdd).toBe(false);
  });
  test("the company address is shown FIRST once it is added (his word), the @anexomail.com name below it", () => {
    const v = signInNamesView({ ...base, active: "ali@example.com", names: [{ id: "n1", address: "ali@example.com", state: "active", since: "2026-12-15" }], display_name: "ali@example.com" }, "ali@anexomail.com");
    expect(v.rows.map((r) => r.address)).toEqual(["ali@example.com", "ali@anexomail.com"]);
    expect(v.rows[0]).toEqual({ address: "ali@example.com", note: NOTE_COMPANY, removable: true });
    expect(v.rows[1].removable).toBe(false);
    expect(v.activeId).toBe("n1");
    expect(v.canAdd).toBe(false);
  });
  test("the Add button shows only when the server says a verified mailbox may be added", () => {
    expect(signInNamesView({ ...base, can_add: true, candidates: ["Ali@Example.com"] }, "").canAdd).toBe(true);
    expect(signInNamesView({ ...base, can_add: true, candidates: [] }, "").canAdd).toBe(false);
    expect(signInNamesView({ ...base, can_add: false, candidates: ["ali@example.com"] }, "").canAdd).toBe(false);
  });
  test("the hint is the server's plain words (verify your domain first)", () => {
    const v = signInNamesView({ ...base, add_hint: "Verify your domain first. Then you can add your company address here." }, "");
    expect(v.hint).toBe("Verify your domain first. Then you can add your company address here.");
  });
  test("no data yet: the session's own name is still shown", () => {
    expect(signInNamesView(null, "Ali@anexomail.com").rows).toEqual([{ address: "ali@anexomail.com", note: NOTE_PRIMARY, removable: false }]);
  });
  test("the section carries his accepted words and no technology word", () => {
    const src = readFileSync(new URL("../components/app/account/SignInNames.tsx", import.meta.url), "utf8");
    for (const w of ["Sign-in names", "You can sign in with either name. Both open the same account.", "Add company address", "Your @anexomail.com name keeps working."]) expect(src).toContain(w);
    const shown = src.split("\n").filter((l) => !l.trim().startsWith("//")).join("\n");
    for (const bad of ["SQL", "Rust", "ledger", "SHA-", "WebAuthn", "E242"]) expect(shown).not.toContain(bad);
  });
});
