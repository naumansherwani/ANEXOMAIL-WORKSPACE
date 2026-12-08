import { describe, expect, test } from "bun:test";
import { BRIDGE, VAULT_LOCK, VERSION_LINE, comingSoon, groupWord, offIsNormal, urgentLine, waitWords, zoneWord, NO_SUCH_PAGE } from "./desk_plain_pure";
describe("D5c plain words", () => {
  test("version line and group words", () => {
    expect(VERSION_LINE).toBe("Anexomail Command OS · Release 1.0");
    for (const h of ["Anexomail Workspace", "Customer Operations", "Anexomail Command OS", "Restricted Vault Perimeter"]) expect(groupWord(h)).toBe(h); expect(groupWord("Unknown")).toBe("Unknown");
  });
  test("no banned words on a screen", () => {
    const all = JSON.stringify([BRIDGE, VAULT_LOCK, offIsNormal(true), offIsNormal(false), comingSoon("Cases"), NO_SUCH_PAGE]);
    for (const w of ["owner", "Administrator", "founder", "admindesk", "Admin Desk", "cross"]) expect(all.toLowerCase()).not.toContain(w.toLowerCase());
  });
  test("urgent line never says healthy while something waits", () => {
    expect(urgentLine(0, 9)).toContain("still wait"); expect(urgentLine(2, 0)).toBe("2 need you now."); expect(urgentLine(0, 0)).toBe("Nothing urgent.");
  });
  test("long waits in days, zone named, coming soon has an action", () => {
    expect(waitWords(334 * 3600 + 47 * 60)).toBe("13 days 22 hours"); expect(waitWords(null)).toBeNull();
    expect(zoneWord(new Date(0)).length).toBeGreaterThan(0);
    expect(comingSoon("Cases").title).toBe("Cases is coming soon"); expect(comingSoon("Cases").action).toBe("Back to Dashboard");
  });
});
