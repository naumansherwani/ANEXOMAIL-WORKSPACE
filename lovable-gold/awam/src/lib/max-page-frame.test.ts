import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { MAX_FOLDERS, maxFrameFor, isRepeatOfFrame, greetingFirstName } from "./max-page-frame";
import { maxFrameCss, MAX_FRAME_TEXT } from "./max-skin-pure";

// his 23 Dec 2026 22:41 word: approved demo v4 in real code; every folder and every tab has a clear purpose
describe("Business Max page frame (demo v4)", () => {
  test("every sidebar folder and every Org tab has a frame with a real purpose line", () => {
    for (const f of MAX_FOLDERS) for (const t of f.tabs) {
      const fr = maxFrameFor(t.path);
      expect(fr?.name).toBe(f.name);
      expect(fr?.tab).toBe(t.tab);
      expect((fr?.purpose ?? "").length).toBeGreaterThan(30);
    }
    const org = MAX_FOLDERS.find((f) => f.name === "Org")!;
    expect(org.tabs.map((t) => t.tab)).toEqual(["Overview", "Members", "Roles", "Departments", "Policies", "Security", "Audit ledger", "Org graph", "Compliance", "Emoji"]);
  });
  test("the longest tab wins and unknown pages get no made-up line", () => {
    expect(maxFrameFor("/app/org/audit")?.tab).toBe("Audit ledger");
    expect(maxFrameFor("/app/org/")?.tab).toBe("Overview");
    expect(maxFrameFor("/app/crm/pipeline?x=1")?.tab).toBe("Pipeline");
    for (const p of ["/app/mail/inbox", "/app/settings", "/app/chat", "/app/billing", "/app/account", "/app/org/unknown"]) expect(maxFrameFor(p)).toBeNull();
  });
  test("Max's own text values, never the Hub's", () => {
    const css = maxFrameCss().join("\n");
    expect(MAX_FRAME_TEXT).toEqual({ fg: "#E8EEF9", quiet: "#A9BAD6", ice: "#9CCBFF", link: "#5FA8FF" });
    expect(css).not.toContain("#9FB3D6");
    expect(css).not.toContain("background-clip:text");
    expect(css).toContain("text-transform:none");
    expect(css).toContain("#1E3557 0%,#3A5F9A 35%,#C3CCD8 75%,#F5F8FB 100%");
    expect(css).toContain("header nav{overflow-y:hidden;scrollbar-width:none}");
    expect(css).not.toContain("bottom:-2px");
    for (const r of maxFrameCss()) expect(r.startsWith('body[data-axplan="business_max"]')).toBe(true);
  });
  test("one clean line (his 22:48 word): name, path and purpose, no tall block", () => {
    const comp = readFileSync("src/components/app/MaxPageFrame.tsx", "utf8");
    expect(comp).toContain("flex shrink-0 flex-wrap items-center");
    expect(comp).not.toContain("<b>What this is for</b>");
    expect(comp).toContain('<span className="sr-only">What this is for: </span>');
    const css = maxFrameCss().join("\n");
    expect(css).toContain("text-overflow:ellipsis");
    expect(css).toContain("flex-basis:100%");
  });
  test("each word once (his 22:54 word): no path line, repeats inside the page are hidden", () => {
    const comp = readFileSync("src/components/app/MaxPageFrame.tsx", "utf8");
    expect(comp).not.toContain("data-ax-max-crumb");
    const fr = maxFrameFor("/app/org/audit")!;
    expect(isRepeatOfFrame("Audit ledger", fr)).toBe(true);
    expect(isRepeatOfFrame(" ORG ", fr)).toBe(true);
    expect(isRepeatOfFrame("Organization Center", fr)).toBe(true);
    expect(isRepeatOfFrame("Who was who", fr)).toBe(false);
    expect(isRepeatOfFrame("Everything about who works here, what they can do, and the proof that this domain is yours.", maxFrameFor("/app/org")!)).toBe(true);
    expect(isRepeatOfFrame("Response debt", maxFrameFor("/app/analytics")!)).toBe(true);
    expect(maxFrameCss().join("\n")).toContain("[data-ax-max-dup]{display:none!important}");
    expect(maxFrameCss().join("\n")).toContain('[data-ax-max-dup] + p[class~="ax-caption"]{display:none!important}');
  });
  test("dashboard top is one clean line (his 23:08 word): no frame, own first name, clock on the same row", () => {
    expect(maxFrameFor("/app")).toBeNull();
    expect(greetingFirstName("Business Max", null, "x@y.com")).toBe("Business");
    expect(greetingFirstName("", "Nauman Sherwani", null)).toBe("Nauman");
    expect(greetingFirstName(null, null, "ali.khan@company.com")).toBe("Ali");
    expect(greetingFirstName(null, null, null)).toBe("");
    const g = readFileSync("src/components/app/dashboard/Greeting.tsx", "utf8");
    expect(g).toContain("data-ax-max-greeting");
    const max = g.slice(g.indexOf("if (maxLine)"), g.indexOf("<motion.header"));
    expect(max).toContain("<MaxDashClock />");
    expect(max).not.toContain("strips");
    expect(max).not.toContain("copyName");
    expect(g).toContain("greetingFirstName(session?.user.display_name, session?.user.name, session?.user.email)");
    expect(readFileSync("src/components/app/dashboard/MaxDashClock.tsx", "utf8")).toContain("text-[clamp(44px,5.4vw,62px)]");
  });
  test("his 23:22 word: decent greeting, wider sidebar like the founder's, clock untouched", () => {
    const g = readFileSync("src/components/app/dashboard/Greeting.tsx", "utf8");
    expect(g).toContain("text-[clamp(19px,1.7vw,23px)] font-medium");
    // his 23:30 word: the wider sidebar is for EVERY awam package, so it lives in the shared shell, not in the Max skin
    const shell = readFileSync("src/components/app/AppShell.tsx", "utf8");
    expect(shell).toContain('width: collapsed ? "3.5rem" : "16.25rem"');
    expect(shell).toContain("min-h-[42px] items-center gap-3 rounded-lg py-2 text-[14px]");
    expect(readFileSync("src/components/app/chat/ChatRailLink.tsx", "utf8")).toContain("min-h-[42px] items-center gap-3");
    expect(maxFrameCss().join("\n")).not.toContain("16.25rem");
  });
  test("drawn only on Business Max, around the folder page, never on the mailbox", () => {
    const shell = readFileSync("src/components/app/AppShell.tsx", "utf8");
    expect(shell).toContain("const maxFrame = isMax ? maxFrameFor(pathname) : null;");
    expect(shell).toContain("<MaxPageFrame frame={maxFrame} />");
  });
});
