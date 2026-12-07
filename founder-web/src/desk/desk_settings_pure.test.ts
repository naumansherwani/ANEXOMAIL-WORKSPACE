import { beforeEach, describe, expect, test } from "bun:test";
const store: Record<string, string> = {};
(globalThis as any).window = { localStorage: { getItem: (k: string) => (k in store ? store[k] : null), setItem: (k: string, v: string) => { store[k] = v; }, removeItem: (k: string) => { delete store[k]; } }, dispatchEvent: () => true };
const attrs: Record<string, string> = {};
(globalThis as any).document = { documentElement: { setAttribute: (k: string, v: string) => { attrs[k] = v; } } };
const m = await import("./desk_settings_pure");
beforeEach(() => { for (const k of Object.keys(store)) delete store[k]; });
describe("hub settings pages", () => {
  test("every page but AI exists, AI does not", () => { expect(m.PAGES.map((p) => p.id)).toEqual(["personal", "workspace", "appearance", "notifications", "privacy", "history", "drift", "about"]); expect(JSON.stringify(m.PAGES).toLowerCase().includes("ai settings")).toBe(false); });
  test("defaults read when nothing is stored; a bad stored value reads as the default", () => { expect(m.readRow("appearance.text")).toBe("100"); store["hub.set.appearance.text"] = "999"; expect(m.readRow("appearance.text")).toBe("100"); store["hub.set.notifications.quiet"] = "maybe"; expect(m.readRow("notifications.quiet")).toBe("1"); });
  test("a change applies to the page, is logged, and a default is not stored", () => {
    m.setRow("appearance.text", "125", 5); expect(attrs["data-hub-text"]).toBe("125"); expect(m.readLog()[0]).toEqual({ key: "appearance.text", from: "100", to: "125", at: 5 });
    m.setRow("appearance.text", "100", 6); expect("hub.set.appearance.text" in store).toBe(false);
  });
  test("undo puts the old value back and drops that history line", () => { m.setRow("appearance.density", "compact", 1); m.undoChange(0); expect(m.readRow("appearance.density")).toBe("comfortable"); expect(m.readLog().length).toBe(0); });
  test("drift counts changed rows and says Risky when a safety row is off", () => { expect(m.drift().word).toBe("Aligned"); m.setRow("appearance.focus", "1"); expect(m.drift().word).toBe("Looser"); m.setRow("notifications.quiet", "0"); m.setRow("privacy.trackers", "0"); expect(m.drift().word).toBe("Risky"); m.resetAll(); expect(m.drift().changed).toBe(0); });
  test("text rows are cut to their length and lose control characters", () => { m.setRow("personal.display_name", "A\u0007" + "b".repeat(100)); expect(m.readRow("personal.display_name").length).toBe(60); expect(m.readRow("personal.display_name").includes("\u0007")).toBe(false); });
  test("rows that need mail say so in plain words and no row names the old product or a banned word", () => { expect(m.rowOf("workspace.retention")?.later).toContain("Mailboxes"); const s = JSON.stringify(m.ROWS + JSON.stringify(m.PAGES)).toLowerCase(); for (const w of ["founder", "owner", "administrator", "admindesk"]) expect(s.includes(w)).toBe(false); });
});
