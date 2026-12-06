import { describe, expect, test } from "bun:test";
import { readFileSync } from "fs";
import { join } from "path";

// BL-R3A0-MIGRATE (his word 6 Dec 2026): not one word "Admin Desk" may be seen or heard on the Hub;
// the passkey dialog says Anexomail Command Center OS and Command Head (never Desk owner, never owner@).
const dir = import.meta.dir;
const read = (f: string) => readFileSync(join(dir, f), "utf8");

describe("no Admin Desk words on the Hub", () => {
  test("passkey dialogs name Command Center OS and Command Head", () => {
    for (const f of ["desk_vault.ts", "desk_key_transfer.ts"]) {
      const s = read(f);
      expect(s).toContain('name: "Anexomail Command Center OS"');
      expect(s).toContain('displayName: "Command Head"');
      expect(s).not.toContain("Admin Desk");
      expect(s).not.toContain('"owner@"');
      expect(s).not.toContain("Desk owner");
      expect(s).toContain('name: "resolutionhub@anexomail.com"');
      expect(s).not.toContain("commandhead@");
    }
  });
  test("no visible or spoken label says Admin Desk", () => {
    for (const f of ["DeskSignIn.tsx", "DeskPages.tsx", "DeskShell.tsx"]) {
      expect(read(f)).not.toMatch(/(aria-label|title)="[^"]*Admin Desk/);
    }
  });
  test("no module or screen carries the value Admin Desk at all", () => {
    const { MODULES } = require("./modules/registry");
    for (const m of MODULES) expect((m.group as string).toLowerCase()).not.toContain("admin desk");
    expect(read("DeskShell.tsx")).not.toMatch(/"Admin Desk"/);
    expect(read("modules/types.ts")).not.toMatch(/Admin Desk/);
  });
  test("screen texts say Chairman or Executive Command, never the owner", () => {
    expect(read("desk_cards.ts")).not.toContain("to the owner");
    // 7 Dec 2026 live look: the Escalations screen headed Escalate to the owner; the button name is his own, Escalate to Executive Command
    expect(read("DeskEscalate.tsx")).not.toContain("Escalate to the owner");
    expect(read("DeskEscalate.tsx")).toContain("Escalate to Executive Command");
    expect(read("desk_keylog_pure.ts")).not.toContain("owner of the Desk");
    expect(read("desk_systems_pure.ts")).not.toContain("Tell an owner");
    expect(read("desk_case_pure.ts")).not.toContain("Received by the owner");
    expect(read("desk_kernel.ts")).not.toContain("tell the owner");
    expect(read("desk_ledger_pure.ts")).not.toMatch(/"an owner"|Tell an owner/);
  });
});

test("Hub vault screens say the Chairman, never the owner", () => {
  const a = require("node:fs").readFileSync(new URL("./desk_vault_pure.ts", import.meta.url), "utf8");
  const b = require("node:fs").readFileSync(new URL("./DeskVault.tsx", import.meta.url), "utf8");
  expect(a.includes("Only the owner can do this")).toBe(false);
  expect(b.includes("only for the owner.</p>")).toBe(false);
});

test("FO6-16..22 the Escalations screen groups the reasons, derives the target and names the button by the route", () => {
  const c = read("DeskEscalate.tsx");
  expect(c).toContain("GROUP_WORDS"); expect(c).toContain("whereRows(reason, priority)"); expect(c).toContain("sendButtonWords(routeOf(reason))"); expect(c).toContain('role="radiogroup"');
  expect(c).not.toContain("<select");
});
