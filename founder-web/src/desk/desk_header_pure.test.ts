import { describe, expect, test } from "bun:test";
import { ACTIONS, addRecent, bellModel, crumbs, dirOf, paletteItems, parseQuery, tabTitle, PRODUCT, HEADER_CSS } from "./desk_header_pure";

const S = [{ id: "bridge", label: "Bridge", keys: "Alt+Shift+6" }, { id: "cases", label: "Cases", keys: "" }, { id: "settings", label: "Settings", keys: "" }];
describe("hub header pure", () => {
  test("tab title names the screen then the product", () => { expect(tabTitle("Bridge")).toBe(`Bridge · ${PRODUCT}`); expect(tabTitle(" ")).toBe(PRODUCT); });
  test("breadcrumbs", () => {
    expect(crumbs("Bridge")).toEqual([{ label: "Dashboard", to: "/dashboard" }, { label: "Bridge", to: null }]);
    expect(crumbs("Dashboard")).toEqual([{ label: "Dashboard", to: null }]);
  });
  test("prefix modes", () => {
    expect(parseQuery("/br")).toEqual({ mode: "screens", text: "br" });
    expect(parseQuery(" > sign")).toEqual({ mode: "actions", text: "sign" });
    expect(parseQuery("cas")).toEqual({ mode: "all", text: "cas" });
  });
  test("empty query puts recent first, then screens, then actions", () => {
    const r = paletteItems(S, ["cases"], ""); expect(r[0]).toMatchObject({ id: "cases", group: "Recent" });
    expect(r.filter((x) => x.group === "Screens").map((x) => x.id)).toEqual(["bridge", "settings"]);
    expect(r.at(-1)?.group).toBe("Actions");
  });
  test("slash shows screens only, greater-than shows actions only", () => {
    expect(paletteItems(S, [], "/").every((x) => x.group === "Screens")).toBe(true);
    expect(paletteItems(S, [], ">").length).toBe(ACTIONS.length);
    expect(paletteItems(S, [], ">sign").map((x) => x.id)).toEqual(["act:signout"]);
  });
  test("starts-with before contains", () => { expect(paletteItems(S, [], "s").filter((x) => x.group === "Screens").map((x) => x.id)).toEqual(["settings", "cases"]); });
  test("recent list keeps five, newest first, no duplicate", () => { expect(addRecent(["a", "b", "c", "d", "e"], "c")).toEqual(["c", "a", "b", "d", "e"]); expect(addRecent(["a", "b", "c", "d", "e"], "z").length).toBe(5); });
  test("bell shows only real numbers", () => {
    expect(bellModel(null)).toEqual({ count: 0, rows: [], aria: "Notifications, none" });
    const m = bellModel({ open: 3, breached: 1, windowOpen: false }); expect(m.count).toBe(3); expect(m.rows[0].tone).toBe("bad"); expect(m.rows[1].text).toContain("2 open");
  });
  test("urdu is right to left", () => { expect(dirOf("ur")).toBe("rtl"); expect(dirOf("en")).toBe("ltr"); });
  test("no banned word in the css or actions", () => { const all = HEADER_CSS + JSON.stringify(ACTIONS); for (const w of ["founder", "Administrator", "owner", "admindesk"]) expect(all.toLowerCase().includes(w.toLowerCase())).toBe(false); });
});

test("phone: the clock wraps under the title so its date is never cut (his photo 7 Dec)", () => {
  expect(HEADER_CSS).toContain(".dsk-top{flex-wrap:wrap");
  expect(HEADER_CSS).toContain(".dsk-clock{white-space:normal");
});

import { readFileSync as rfs } from "node:fs";
describe("clock keeps its place (his 7 Dec order)", () => {
  test("the breadcrumbs row sits AFTER the greeting and clock header, so it never pushes the clock down", () => {
    const s = rfs("src/desk/DeskShell.tsx", "utf8");
    expect(s.indexOf('className="dsk-crumbs"')).toBeGreaterThan(s.indexOf('<header className="dsk-top">'));
  });
  test("D5C-18 the search box is the founder find box and every bell row says where it opens", () => {
    expect(HEADER_CSS).toContain(".dsk-find{"); expect(HEADER_CSS).toContain("margin-left:auto;margin-right:auto;display:flex"); expect(HEADER_CSS).toContain("background:rgba(255,255,255,.08)"); expect(HEADER_CSS).toContain("@media (pointer:coarse){.dsk-find kbd{display:none}}");
    const m = bellModel({ open: 3, breached: 1, windowOpen: false }); for (const r of m.rows) { expect(r.where.startsWith("Opens ")).toBe(true); expect(r.to.startsWith("/dashboard")).toBe(true); }
  });
});

describe("Settings is not in the sidebar (his 7 Dec order)", () => {
  test("the rail list skips the settings module and the account menu still opens it", () => {
    const s = rfs("src/desk/DeskShell.tsx", "utf8");
    expect(s).toContain('MODULES.filter((m) => m.key !== "settings")');
    expect(s).toContain('nav(route("settings"))');
  });
});

import { readFileSync as _rf } from "node:fs";
test("Help lives in the account menu next to Settings, not in the header (his 7 Dec word)", () => {
  const shell = _rf(new URL("./DeskShell.tsx", import.meta.url), "utf8"), tools = _rf(new URL("./DeskHeaderTools.tsx", import.meta.url), "utf8");
  expect(shell).toContain('>Settings</button><button type="button" role="menuitem" aria-expanded={helpOpen}');
  expect(tools.includes('aria-label="Help"')).toBe(false);
});
