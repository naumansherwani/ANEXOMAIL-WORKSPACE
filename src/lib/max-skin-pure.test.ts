import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { APPS } from "./max-dashboard-pure";
import {
  MAX_SKIN_ATTR,
  MAX_SKIN_TOKENS,
  MAX_SKIN_VALUE,
  GREETING_ICONS,
  RAIL_TILE_COLORS,
  isMaxSkin,
  MAX_SKIN_OFF_SWITCHES,
  maxSkinCss,
  railTileColors,
  tileStyle,
} from "./max-skin-pure";
import { orbFor } from "./fx";
import { railItemVisible, type WorkspacePlanId } from "./plan-surface";

const read = (rel: string) => readFileSync(new URL(rel, import.meta.url), "utf8");

describe("Max look: the switch", () => {
  test("only the business_max plan id switches the Max look on", () => {
    expect(isMaxSkin("business_max")).toBe(true);
    for (const p of ["basic", "pro", "business", "business_pro", "business_premium", "", null, undefined, 5]) {
      expect(isMaxSkin(p)).toBe(false);
    }
    expect(MAX_SKIN_ATTR).toBe("data-axplan");
    expect(MAX_SKIN_VALUE).toBe("business_max");
  });

  test("the style is scoped to the Max attribute: every rule starts with the Max scope or html:has of it", () => {
    const css = maxSkinCss();
    const scope = `body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"]`;
    for (const rule of css.split("\n")) {
      const sel = rule.slice(0, rule.indexOf("{"));
      const ok =
        sel.startsWith(scope) ||
        sel === `html:has(${scope})` ||
        // his 23 Dec 04:06 word (original demo v4): the thin amber rim on the bottom screen edge, still Max scope only
        sel === `html:has(${scope})::after` ||
        (sel.startsWith(`html:has(${scope})[data-ax-`) && sel.endsWith("::after")) ||
        /^@keyframes axmx-(run|drift|shine|fly|rail|pulse)$/.test(sel) ||
        // a custom colour can not be scoped by CSS and paints nothing by itself (his 23 Dec 05:02 word, the sidebar light)
        /^@property --axmx[12g]$/.test(sel) ||
        sel === "@media (prefers-reduced-motion:reduce)" ||
        // his 23 Dec 01:53 word: the Max compose opens in the middle on tablet and computer (the rule inside is still Max scope only)
        (sel === "@media (min-width:640px)" && rule.includes(`{${scope} [data-ax-compose="overlay"]`)) ||
        (sel === "@media (max-width:639px)" && rule.includes(`{${scope} [data-ax-compose="overlay"][data-ax-window]`)) ||
        ((sel.startsWith("html[data-ax-") || sel.startsWith("html[data-axmx-")) && sel.includes(` ${scope}`));
      expect(ok).toBe(true);
    }
  });

  test("the cinematic layer of the approved demo is in the code: running light, drifting aurora, amber rim, and it stops with the user's motion switches", () => {
    const css = maxSkinCss();
    expect(css).toContain("@keyframes axmx-run");
    expect(css).toContain("@keyframes axmx-drift");
    expect(css).toContain("animation:axmx-run 5s linear infinite");
    expect(css).toContain("animation:axmx-drift 22s ease-in-out infinite alternate");
    // his word 23 Dec 2026 02:5x: the bottom light lies behind the content (Hub pattern), never blended over text, amber only a soft corner
    expect(css).toContain("rgba(255,170,70,.75) 50%"); // his 04:02 word: amber only as the thin rim on the bottom edge (demo v4)
    expect(css).toContain("#0A1530 0%,#060B19 46%,#03060F 100%"); // the original approved demo v4 ground
    expect(css).toContain(`body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"]::after{content:"";position:fixed;inset:-30%;z-index:-1;`);
    expect(css).not.toContain("rgba(255,170,70,.4)");
    expect(css).not.toMatch(/business_max"\]::after\{[^}]*mix-blend-mode:screen/);
    expect(css).toContain("@media (prefers-reduced-motion:reduce)");
    for (const sw of MAX_SKIN_OFF_SWITCHES) expect(css).toContain(`${sw} body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"]::after{display:none}`);
    // his word 10 Dec 20:00: the running light sits ON the header line, not on the screen edge; the aurora is as strong as in the demo
    expect(css).toContain(`body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"] [data-ax-topbar]::after{content:"";position:absolute;left:0;right:0;bottom:-1px`);
    expect(css).not.toContain(`${MAX_SKIN_VALUE}"]::before`);
    for (const sw of MAX_SKIN_OFF_SWITCHES) expect(css).toContain(`${sw} body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"] [data-ax-topbar]::after{animation:none}`);
    expect(require("node:fs").readFileSync("src/components/app/AppShell.tsx", "utf8")).toContain('data-ax-topbar=""');
    // his word 10 Dec 20:12: the light crosses the WHOLE line (a comet over a full-length base), not one corner
    expect(css).toContain("@keyframes axmx-run{from{background-position:-56% 0,0 0}to{background-position:156% 0,0 0}}");
    expect(css).toContain("0 0/36% 100% no-repeat,linear-gradient(90deg,rgba(95,168,255,.38),rgba(255,170,70,.34) 50%,rgba(95,168,255,.38))");
    // his own Settings > Appearance switches for the Max look
    expect(css).toContain(`html[data-axmx-light="off"] body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"] [data-ax-topbar]::after{animation:none`);
    expect(css).toContain(`html[data-axmx-glow="off"] body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"]::after{display:none}`);
    expect(css).toContain(`html[data-axmx-tiles="off"] body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"] .axmx-tile{background:none`);
    expect(css).toContain("pointer-events:none");
    expect(css).not.toMatch(/z-index:\s*(9\d|\d{3,})/);
  });
});

describe("Max look: colour tokens only, no widget touched, no technology claim", () => {
  test("the token block holds custom properties only and the approved navy values", () => {
    for (const k of Object.keys(MAX_SKIN_TOKENS)) expect(k.startsWith("--")).toBe(true);
    expect(MAX_SKIN_TOKENS["--background"]).toBe("rgba(6,11,25,.58)");
    expect(MAX_SKIN_TOKENS["--primary"]).toBe("#2F6FD0");
    expect(MAX_SKIN_TOKENS["--sidebar"]).toBe("rgba(7,14,32,.62)");
    expect(maxSkinCss()).toContain('[role="dialog"]');
    expect(MAX_SKIN_TOKENS["--ring"]).toBe("#5FA8FF");
  });

  test("the stylesheet names no widget class, no content and no technology word", () => {
    const css = maxSkinCss();
    expect(css).not.toMatch(/content:"[^"]/);
    expect(css.toLowerCase()).not.toMatch(/rust|quic|webtransport|post-quantum|ml-dsa|tls|kernel|verified/);
    const classes = css.match(/\.[a-z][\w-]*/g) ?? [];
    for (const c of classes) expect(c.startsWith(".axmx-tile") || c === ".ax-fx-blob" || c === ".ax-fx-edge").toBe(true);
  });
});

describe("Max look: the sidebar icon tiles", () => {
  test("every rail item of the Business Pro set has approved colours", () => {
    const rail = [
      ["/app", "Dashboard"],
      ["/app/mail/inbox", "Mail"],
      ["/app/people", "People"],
      ["/app/calendar", "Calendar"],
      ["/app/work", "Work"],
      ["/app/crm", "CRM"],
      ["/app/org", "Org"],
      ["/app/analytics", "Analytics"],
      ["/app/domains", "Domains"],
      ["/app/safety", "Safety"],
      ["/app/chat", "ANEXOChat"],
    ] as const;
    for (const [to, label] of rail) {
      expect(railItemVisible(to, { plan: "business_max" as WorkspacePlanId, kind: "company" } as never)).toBe(true);
      expect(railTileColors(label)).not.toBeNull();
    }
  });

  test("the tile colours of the shared apps equal the launcher colours (one palette, two places)", () => {
    const pairs: Array<[string, string]> = [
      ["Mail", "mail"], ["People", "people"], ["Calendar", "calendar"], ["Work", "work"], ["CRM", "crm"],
      ["Org", "org"], ["Analytics", "analytics"], ["Domains", "domains"], ["Safety", "safety"], ["ANEXOChat", "chat"],
    ];
    for (const [label, id] of pairs) {
      const app = APPS.find((a) => a.id === id)!;
      expect([...railTileColors(label)!]).toEqual([...app.colors]);
    }
  });

  test("AI, Speed, Admin and Founder never get a tile (they are never in an awam package)", () => {
    for (const label of ["AI", "Speed", "Admin", "Founder"]) expect(railTileColors(label)).toBeNull();
    expect(Object.keys(RAIL_TILE_COLORS)).toHaveLength(11);
    expect(tileStyle("AI")).toBeNull();
    expect(tileStyle("Mail")).toEqual({ "--c1": "#F0654D", "--c2": "#C23B2A" });
  });

  test("a junk label is not a colour (no prototype lookup)", () => {
    expect(railTileColors("constructor")).toBeNull();
    expect(railTileColors("__proto__")).toBeNull();
    expect(railTileColors("")).toBeNull();
  });
});

describe("Max look: wiring in the real files", () => {
  test("AppShell mounts the skin and tiles only for Max; Max has its OWN plan sentence, Business Pro keeps its original", () => {
    const shell = read("../components/app/AppShell.tsx");
    expect(shell).toContain("const isMax = isMaxSkin(billed);");
    expect(shell).toContain("{isMax ? <MaxSkin /> : null}");
    // 16 Dec 2026 his word: Business and Business Pro get the same tiles; Max still always gets them.
    expect(shell).toContain("const tiled = isMax || isBusinessSkin(billed);");
    expect(shell).toContain("const railTiled = planTiled || premiumLook;"); // 17 Dec 2026: the rail flag = planTiled plus the Premium look
    expect(shell).toContain("tiles={railTiled}");
    expect(shell).toContain("tile={railTiled}");
    expect(shell).not.toContain("the Max parts");
    expect(shell).toContain("The whole workspace for your company, unlimited users — email, people, calendar, work, CRM, org, analytics, domains and safety.");
    expect(shell).toContain('billed === "business_pro"\n                    ? "Full stack — email · chat · video · governance · promise engine."');
  });

  test("the phone navigation and the chat link take the tile only when asked, default off", () => {
    const mob = read("../components/app/MobileNav.tsx");
    const chat = read("../components/app/chat/ChatRailLink.tsx");
    expect(mob).toContain("tiles = false");
    expect(chat).toContain("tile = false");
  });

  test("the skin component touches only the body attribute and removes it again", () => {
    const src = read("../components/app/MaxSkin.tsx");
    expect(src).toContain("body.setAttribute(MAX_SKIN_ATTR, MAX_SKIN_VALUE)");
    expect(src).toContain("body.removeAttribute(MAX_SKIN_ATTR)");
    expect(src).not.toMatch(/localStorage|fetch\(|api\(/);
  });

  test("the greeting: Max gets the real emoji art for every part of the day, other plans keep the emoji", () => {
    expect(Object.keys(GREETING_ICONS).sort()).toEqual(["afternoon", "evening", "morning", "night"]);
    expect(GREETING_ICONS.evening.art).toBe("cityscape-at-dusk");
    const g = read("../components/app/dashboard/Greeting.tsx");
    expect(g).toContain("isMaxSkin(billed) || isBusinessSkin(billed) ? <GreetingIcon part={part} fallback={greeting.emoji} /> : greeting.emoji");
    expect(g).toContain('import("@/lib/greeting-emoji-art")');
    expect(g).toContain('emoji: "🌆"');
    const art = read("./greeting-emoji-art.ts");
    expect(art).toContain("MIT License - Copyright (c) Microsoft Corporation");
    for (const k of Object.values(GREETING_ICONS)) expect(art).toContain(JSON.stringify(k.art) + ":");
    expect(art).not.toMatch(/<script|onload|onerror|href=/i);
  });

  test("the old launcher box is no longer on the page; its facts sit in the storage strip; Dashboard wears Home on Max", () => {
    const idx = read("../routes/app.index.tsx");
    expect(idx).not.toContain("<MaxLauncher");
    expect(idx).not.toContain('import { MaxLauncher }');
    const panels = read("../components/app/dashboard/Panels.tsx");
    expect(panels).toContain('const isMax = surface.billed === "business_max";');
    expect(panels).toContain('{t("used")} · {t("Unlimited users")}');
    expect(panels).toContain("{!isMax && (");
    const shell = read("../components/app/AppShell.tsx");
    expect(shell).toContain('item.to === "/app" ? { ...item, icon: Home } : item');
  });

  test("Business Max has its own ambient colours, the other plans keep theirs", () => {
    expect(orbFor("business_max").label).toBe("Business Max");
    expect(orbFor("business_max").core).toBe("#2F6FD0");
    expect(orbFor("business_pro").label).toBe("Business Pro");
    // Basic keeps its OWN colour, now the locked graphite and indigo (his 16 Dec 2026 04:16 word; it was #3B82F6 until then).
    expect(orbFor("basic").core).toBe("#6366F1");
    expect(orbFor("basic").core).not.toBe(orbFor("business_max").core);
  });
});

describe("his 23 Dec 04:24 word: the v4 ground and aurora are not hidden by the shell", () => {
  test("the shell is see-through on Max only and the storage bar always shows its start", () => {
    const css = maxSkinCss();
    expect(css).toContain(`body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"] [data-ax-shell]{background:transparent}`);
    const fs = require("node:fs");
    expect(fs.readFileSync("src/components/app/AppShell.tsx", "utf8")).toContain('data-ax-shell=""');
    expect(fs.readFileSync("src/components/app/mail/max/max-mailbox-css.ts", "utf8")).not.toContain("min-width:10px");
  });
});

describe("his 23 Dec 04:36 word: founder Dual-OS colours on the top bar, storage bar in 1 percent steps", () => {
  test("top bar carries the founder colours on Max only", () => {
    const css = maxSkinCss();
    // his 23 Dec 11:2x word: the violet of the top bar is back (the line as before 04:44)
    expect(css).toContain("radial-gradient(40% 140% at 88% 120%,rgba(74,58,154,.20),transparent 70%)");
    expect(css).not.toContain("radial-gradient(420px circle at 50% -20%,rgba(107,155,242,.16),transparent 60%)");
  });
  test("the storage bar moves only in whole steps of 1 percent (2.5 TB)", () => {
    const { poolPercent, POOL_STEP_BYTES } = require("./max-mailbox");
    expect(POOL_STEP_BYTES).toBe(2.5e12);
    expect(poolPercent(0)).toBe(0);
    expect(poolPercent(2.4e12)).toBe(0);
    expect(poolPercent(2.5e12)).toBe(1);
    expect(poolPercent(12.6e12)).toBe(5);
    expect(poolPercent(999e12)).toBe(100);
  });
});

describe("his 23 Dec 05:02 word: soft violet, Max clock, sidebar light (demo approved)", () => {
  test("the css carries exactly the approved demo values, stops with every motion switch, and is Max's own", () => {
    const css = maxSkinCss();
    for (const v of ["rgba(109,91,208,.50)", "saturate(1.15)", "#F4F9FF 30%", "#16336B 18%", "4s ease-in-out infinite alternate"]) {
      expect(css).toContain(v);
    }
    expect(css).not.toContain("rgba(109,91,208,.18)");
    expect(css).not.toMatch(/axpm|CF7A45/);
    const scope = `body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"]`;
    for (const sw of MAX_SKIN_OFF_SWITCHES) expect(css).toContain(`${sw} ${scope} [data-ax-rail]::after,`);
    expect(css).toContain(`html[data-axmx-rail="off"] ${scope} [data-ax-rail]::after{display:none}`);
  });
  test("the clock is only for Business Max and is not the Premium one", () => {
    const { showMaxDashClock } = require("./plan-surface");
    expect(showMaxDashClock("business_max")).toBe(true);
    for (const p of ["basic", "pro", "business", "business_pro", "business_premium", null]) expect(showMaxDashClock(p)).toBe(false);
    expect(read("../components/app/dashboard/Greeting.tsx")).toContain("isMaxSkin(billed) && showMaxDashClock(billed) ?");
    const c = read("../components/app/dashboard/MaxDashClock.tsx");
    expect(c).toContain("linear-gradient(160deg, rgba(47,111,208,.20), rgba(7,14,32,.90) 58%)");
    expect(c).not.toMatch(/premium/i);
  });
});
