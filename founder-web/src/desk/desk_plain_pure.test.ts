import { describe, expect, test } from "bun:test";
import { BRIDGE, VAULT_LOCK, VERSION_LINE, comingSoon, groupWord, offIsNormal, urgentLine, waitWords, zoneWord, NO_SUCH_PAGE, CONNECTING_CHIP, HEALTH_OK, PRICES_WORDS } from "./desk_plain_pure";
describe("D5c plain words", () => {
  test("version line and group words", () => {
    expect(VERSION_LINE).toBe("Anexomail Command OS · Release 1.0");
    for (const h of ["Anexomail Workspace", "Customer Operations", "Anexomail Command OS", "Restricted Vault Perimeter"]) expect(groupWord(h)).toBe(h); expect(groupWord("Unknown")).toBe("Unknown");
  });
  test("no banned words on a screen", () => {
    const all = JSON.stringify([BRIDGE, VAULT_LOCK, offIsNormal(true), offIsNormal(false), comingSoon("Cases"), NO_SUCH_PAGE]);
    for (const w of ["owner", "Administrator", "founder", "admindesk", "Admin Desk"]) expect(all.toLowerCase()).not.toContain(w.toLowerCase());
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
describe("his 9 Dec word: the 3 Dec Bridge words are back", () => {
  test("listed words", () => {
    expect(BRIDGE.on).toBe("Link open"); expect(BRIDGE.off).toBe("Link closed"); expect(BRIDGE.barTitle).toBe("Window, last 24 hours");
    expect(BRIDGE.connectionBox).toBe("The link"); expect(BRIDGE.lastMessage).toBe("Last crossing"); expect(BRIDGE.attentionTitle).toBe("Needs attention");
    expect(BRIDGE.recordsLine).toBe("Recompute every record of this link from its first row."); expect(BRIDGE.caughtUpAct).toBe("Nothing has crossed yet.");
    expect(BRIDGE.howBody.startsWith("Only counts and plain words cross this link.")).toBe(true);
    expect(CONNECTING_CHIP).toBe("Connecting…"); expect(HEALTH_OK).toBe("Everything we measure is working."); expect(PRICES_WORDS).toBe("Plans and prices are not connected yet"); expect(NO_SUCH_PAGE.title).toBe("Page not found");
  });
});
