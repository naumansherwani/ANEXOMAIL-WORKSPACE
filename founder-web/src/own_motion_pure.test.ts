import { expect, test } from "bun:test";
import { readFileSync } from "node:fs";
const R = (f: string) => readFileSync(new URL(f, import.meta.url), "utf8");
test("own switches: default on, off persists per part and sets its own attribute", async () => {
  const store: Record<string, string> = {}, attrs: Record<string, string> = {};
  (globalThis as any).window = { localStorage: { getItem: (k: string) => store[k] ?? null, setItem: (k: string, v: string) => { store[k] = v; }, removeItem: (k: string) => { delete store[k]; } }, dispatchEvent: () => true };
  (globalThis as any).document = { documentElement: { setAttribute: (k: string, v: string) => { attrs[k] = v; } } };
  const m = await import("./own_motion_pure");
  m.applyOwn(); expect(attrs["data-notelight"]).toBe("on"); expect(attrs["data-alogo"]).toBe("on");
  m.setOwnOff("notelight", true); expect(m.ownOff("notelight")).toBe(true); expect(attrs["data-notelight"]).toBe("off"); expect(attrs["data-alogo"]).toBe("on");
  m.setOwnOff("alogo", true); expect(attrs["data-alogo"]).toBe("off"); m.setOwnOff("notelight", false); expect(attrs["data-notelight"]).toBe("on"); expect(attrs["data-alogo"]).toBe("off");
});
test("the text box light and the moving A are apart from Animations: None does not stop them, only their own switch does", () => {
  const cc = R("./command_center.css"), sa = R("./send_a.css");
  expect(cc).toContain('html:not([data-notelight="off"]) .cc-note:hover:not(.typing)::after'); expect(cc).toContain("animation:ccnoteround 5s linear infinite!important"); expect(cc).toContain('html[data-notelight="off"] .cc-note::after{opacity:0!important;animation:none!important}');
  expect(cc).not.toContain('html[data-motion="none"] .cc-note'); expect(cc).not.toContain("var(--mf");
  expect(sa).toContain('html:not([data-alogo="off"]) .sa-hover:hover:not(:disabled) .sa-slot svg'); expect(sa).toContain("animation:sa-sway 1.8s ease-in-out infinite!important"); expect(sa).toContain('html[data-alogo="off"] .sa-hover .sa-slot svg{animation:none!important}');
  expect(sa).not.toContain('html[data-motion="none"]');
  expect(R("./Settings.tsx")).toContain("<OwnMotionSwitches />"); expect(R("./App.tsx")).toContain('import "./own_motion_pure";');
});
