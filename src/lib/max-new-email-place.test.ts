import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { isMailPath, MAX_COMPOSE_EVENT } from "./max-new-email-place";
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
