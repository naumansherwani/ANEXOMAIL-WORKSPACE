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
    // his 23 Dec 09:19 word: option B = in the search row, right beside the search box, never next to the logo
    const row = shell.lastIndexOf('<div className="flex min-w-0 flex-1 items-center justify-center gap-2 px-1">', at);
    expect(row).toBeGreaterThan(0);
    expect(shell.slice(row, at)).not.toContain("</div>");
    expect(shell).toContain('data-ax-beside-search=""');
  });
  test("mailbox listens for the event", () => {
    const box = read("../components/app/mail/max/MaxMailbox.tsx");
    expect(box).toContain("MAX_COMPOSE_EVENT");
    expect(box).toContain("takeMaxComposePending()");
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

describe("his 23 Dec 09:35 word: Midnight Gold button filling the top of the folder panel", () => {
  test("the rail carries the big button with the C key above the Folders heading", () => {
    const box = read("../components/app/mail/max/MaxMailbox.tsx");
    const btn = box.indexOf('className="mxv3-new"');
    expect(btn).toBeGreaterThan(0);
    expect(btn).toBeLessThan(box.indexOf('<div className="mxv3-cap">{t("Folders")}</div>'));
    expect(box).not.toContain("mxv3-key");
    expect(box).toContain('<div className="mxv3-rscroll">');
    const css = read("../components/app/mail/max/max-mailbox-css.ts");
    expect(css).not.toContain(".mxv3 .mxv3-rail>.mxv3-new{display:none}");
    // his 10:05 word: Midnight Gold, the whole black area, corners over the panel border, nothing moves
    expect(css).toContain("width:calc(100% + 2px);height:62px;min-height:62px;margin:-1px -1px 0;");
    expect(css).toContain("linear-gradient(160deg,#0D2756 0%,#1A4A99 52%,#0A1F47 100%)"); // Sapphire Night, his 10:34 word
    expect(css).toContain(".mxv3 .mxv3-rail>.mxv3-new::before{display:none}");
    const gold = css.slice(css.indexOf("MIDNIGHT GOLD WALA"));
    expect(gold).not.toContain("animation");
  });
  test("inside the mailbox the top bar copy steps aside", () => {
    const box = read("../components/app/mail/max/MaxMailbox.tsx");
    expect(box).toContain("document.body.setAttribute(MAX_OVER_RAIL_ATTR");
    expect(box).toContain("document.body.removeAttribute(MAX_OVER_RAIL_ATTR)");
    expect(maxSkinCss()).toContain('body[data-axplan="business_max"][data-ax-new-over-rail] [data-ax-max-new]{display:none!important}');
  });
});

test("his 10:35 word: the approved search glow (sapphire ring on hover, gold inner line on focus, gold icon)", async () => {
  const { MAX_MAILBOX_CSS: css } = await import("../components/app/mail/max/max-mailbox-css");
  expect(css).toContain(".mxv3 .mxv3-search:hover{border-color:rgba(95,168,255,.75);box-shadow:0 0 0 3px rgba(47,111,208,.28),0 0 22px rgba(95,168,255,.35)");
  expect(css).toContain(".mxv3 .mxv3-search:focus-within{border-color:#5FA8FF;box-shadow:0 0 0 3px rgba(47,111,208,.38),0 0 0 4px rgba(255,200,121,.35)");
  expect(css).toContain(".mxv3 .mxv3-search:hover>svg,.mxv3 .mxv3-search:focus-within>svg{color:#FFC879}");
  const block = css.slice(css.indexOf("YEH DEMO WALA APPROVED"));
  expect(block).not.toContain("@keyframes");
});

test("his 10:36 word: folder title style 3 Sapphire Glow (white Sora, still blue halo)", async () => {
  const { MAX_MAILBOX_CSS: css } = await import("../components/app/mail/max/max-mailbox-css");
  expect(css).toContain(".mxv3 .mxv3-lh h2{font:600 20px/1.1 Sora,Inter,system-ui,sans-serif;color:#F4F8FF;letter-spacing:0;text-shadow:0 0 14px rgba(95,168,255,.55),0 0 2px rgba(156,203,255,.6)}");
  expect(css).not.toContain("Cormorant");
  const box = await Bun.file(new URL("../components/app/mail/max/MaxMailbox.tsx", import.meta.url)).text();
  expect(box).toContain("family=Sora:wght@600");
});

test("his 11:11 word: INBOX letters = style 6 Ice caps, A logo side lines, Steel to Silver underline as the last demo", async () => {
  const css = (await import("../components/app/mail/max/max-mailbox-css")).MAX_MAILBOX_CSS;
  expect(css).toContain("font:600 15px/1 Montserrat,Inter,system-ui,sans-serif;letter-spacing:.3em;color:#9CCBFF}");
  expect(css).toContain("linear-gradient(#E6EBF1,#E6EBF1) top/100% 1px no-repeat,linear-gradient(#3A5F9A,#3A5F9A) bottom/100% 1px no-repeat");
  expect(css).toContain(".mxv3 .mxv3-lh h2::after{margin-left:-.3em;");
  expect(css).not.toContain("letter-spacing:.38em;color:#FFF1DA}");
  expect(css).toContain("background:linear-gradient(90deg,#1E3557 0%,#3A5F9A 35%,#C3CCD8 75%,#F5F8FB 100%)");
  const tail = css.slice(css.indexOf("royal caps demo"));
  expect(tail).not.toContain("@keyframes");
  const tsx = await Bun.file(new URL("../components/app/mail/max/MaxMailbox.tsx", import.meta.url)).text();
  expect(tsx).toContain("family=Montserrat:wght@600");
});
