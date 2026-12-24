// Device-bound sessions, enforced (his 24 Dec 2026 07:39 word; SQL E273 section 4j). The renewal of a sign-in is the only public call that carries the
// site's own cookies; the engine refuses a bound session whose renewal does not come from its own device.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { publicCredentials } from "./answer-verify";

const root = join(import.meta.dir, "..", "..");
const read = (p: string) => readFileSync(join(root, p), "utf8");

describe("device-bound sessions, enforced", () => {
  test("only the renewal carries cookies, and only this site's own", () => {
    expect(publicCredentials("auth.refresh")).toBe("same-origin");
    for (const p of ["auth.login", "auth.recovery.password", "auth.signup", "auth.forgot", "auth.refresh2", ""]) expect(publicCredentials(p)).toBe("omit");
    expect(read("src/lib/answer-verify.ts")).not.toContain('credentials: "include"');
  });
  test("the engine asks the database before it hands a renewed sign-in back, and ends the session on a refusal", () => {
    const login = read("server/rust/loginx_glue.rs");
    const i = login.indexOf("dbscx_glue::enforce_refresh(&sid, h)");
    expect(i).toBeGreaterThan(0);
    const after = login.slice(i, i + 500);
    expect(after).toContain("session_end233");
    expect(after).toContain("forget_session");
    expect(after).toContain("device_binding_required");
    const glue = read("server/rust/dbscx_glue.rs");
    expect(glue).toContain("mode() != dc::Mode::Enforce");
    expect(glue).toContain("dbsc_enforce_check273");
  });
  test("a refused renewal is an ended sign-in for the page (401), never the old road", () => {
    const s = read("src/lib/signin.ts");
    expect(s).toContain('status === 401 || status === 400 ? "invalid"');
  });
  // The switch script that turns enforce on (dbsc-mode.sh MODE=enforce) is held out of this commit: the gate line BL-AWAM-AUTH-76 still says the script
  // never turns the lock on, and a gate line changes only on the chairman's own word (asked 24 Dec 2026). Until then nothing can switch enforce on:
  test("until the chairman's gate word, the mode script cannot switch enforce on", () => {
    const sh = read("docs/cursor-work/server/dbsc-mode.sh");
    expect(sh).not.toContain("observe|off|enforce");
  });
});
