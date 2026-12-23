import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { isMailPath, MAX_COMPOSE_EVENT } from "./max-new-email-place";
import { overRailBox } from "./max-new-email-place";
import { maxSkinCss } from "./max-skin-pure";

const read = (p: string) => readFileSync(new URL(p, import.meta.url), "utf8");

describe("his 23 Dec 08:04 word: option B, New email beside the search (Business Max)", () => {
  test("mail paths are known", () => {
    expect(isMailPath("/app/mail/inbox")).toBe(true);
    expect(isMailPath("/app/mail")).toBe(true);
    expect(isMailPath("/app/mailbox-x")).toBe(false);
    expect(isMailPath("/app/calendar")).toBe(false);
  });
  test("top bar carries the button only for Max, before the search", () => {
    const shell = read("../components/app/AppShell.tsx");
    const at = shell.indexOf("data-ax-max-new");
    expect(at).toBeGreaterThan(0);
    expect(shell.lastIndexOf("{isMax ? (", at)).toBeGreaterThan(0);
    expect(at).toBeLessThan(shell.indexOf("Search mail, people, calendar, work"));
    // his 23 Dec 09:19 word: option B = in the search row, right beside the search box, never next to the logo
    const row = shell.lastIndexOf('<div className="flex min-w-0 flex-1 items-center justify-center gap-2 px-1">', at);
    expect(row).toBeGreaterThan(0);
    expect(shell.slice(row, at)).not.toContain("</div>");
    expect(shell).toContain('data-ax-beside-search=""');
  });
  test("mailbox listens for the event and the rail no longer shows the button", () => {
    const box = read("../components/app/mail/max/MaxMailbox.tsx");
    expect(box).toContain("MAX_COMPOSE_EVENT");
    expect(box).toContain("takeMaxComposePending()");
    expect(read("../components/app/mail/max/max-mailbox-css.ts")).toContain(".mxv3 .mxv3-rail>.mxv3-new{display:none}");
    expect(MAX_COMPOSE_EVENT).toBe("ax:max-compose");
  });
  test("style is Max-scoped and hidden on the phone", () => {
    const css = maxSkinCss();
    expect(css).toContain('body[data-axplan="business_max"] [data-ax-max-new]{');
    expect(read("../components/app/AppShell.tsx")).toContain('className="inline-flex max-[760px]:hidden"');
  });
});

describe("his 23 Dec 08:14 word: phone takes the approved Pro pattern", () => {
  test("Compose button in the list header, the floating button hidden on the phone", () => {
    const css = read("../components/app/mail/max/max-mailbox-css.ts");
    expect(css).toContain(".mxv3 .mxv3-lcompose{display:none}");
    expect(css).toMatch(/@media \(max-width:760px\)\{\n  \.mxv3 \.mxv3-fab\{display:none\}/);
    const box = read("../components/app/mail/max/MaxMailbox.tsx");
    expect(box).toContain('className="mxv3-lcompose" onClick={p.onCompose}');
  });
  test("the approved Pro mailbox layout is untouched (its Compose button in the list header)", () => {
    const route = read("../routes/app.mail.$folder.tsx");
    expect(route).toContain("<MailRail");
    expect(route).toContain("<ListPanel");
    expect(route).toMatch(/<PenLine className="size-3\.5" \/>\s*Compose/);
  });
});

describe("his 23 Dec 09:29 word: over the folders column", () => {
  test("box sits over the folder list inside its padding", () => {
    expect(overRailBox({ left: 232, width: 240 }, { left: 0, width: 1536 })).toEqual({ left: 242, width: 220 });
    expect(overRailBox({ left: 0, width: 80 }, { left: 0, width: 1536 })).toBeNull();
    expect(overRailBox({ left: 1500, width: 240 }, { left: 0, width: 1536 })).toBeNull();
  });
  test("mailbox measures the rail and the skin places the button over it", () => {
    const box = read("../components/app/mail/max/MaxMailbox.tsx");
    expect(box).toContain('<nav ref={railRef} className="mxv3-pane mxv3-rail"');
    expect(box).toContain("document.body.setAttribute(MAX_OVER_RAIL_ATTR");
    expect(box).toContain("document.body.removeAttribute(MAX_OVER_RAIL_ATTR)");
    expect(maxSkinCss()).toContain('body[data-axplan="business_max"][data-ax-new-over-rail] [data-ax-max-new]{position:absolute;left:var(--ax-new-x);width:var(--ax-new-w)');
  });
});
