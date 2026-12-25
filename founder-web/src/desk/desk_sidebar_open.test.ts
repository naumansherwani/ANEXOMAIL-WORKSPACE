import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { MODULES } from "./modules/registry";
import { comingSoon } from "./desk_plain_pure";

// his 26 Dec 2026 01:18 word: "YEH SIDE BAR KE SAB BLOCKED HAI YEH SAB OPEN KERO BESHAK EMPTY HAIN NO UI HAI"
describe("every Hub sidebar item opens (his 26 Dec 2026 word)", () => {
  const shell = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
  test("no sidebar item is blocked by a click guard or aria-disabled", () => {
    expect(shell).not.toMatch(/if \(!n\.live\) e\.preventDefault/);
    expect(shell).not.toMatch(/aria-disabled=\{n\.live/);
  });
  test("an unbuilt item opens its own coming soon page with plain words", () => {
    const planned = MODULES.filter((m) => m.status !== "live");
    expect(planned.length).toBeGreaterThan(0);
    for (const m of planned) {
      const w = comingSoon(m.label);
      expect(w.title).toBe(`${m.label} is coming soon`);
      expect(w.action).toBe("Back to Dashboard");
    }
  });
});
