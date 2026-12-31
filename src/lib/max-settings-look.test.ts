import { describe, expect, test } from "bun:test";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

import { MAX_SWITCH, maxSwitchStyles } from "@/components/app/settings/MaxSwitch";
import { MAX_SETTINGS_TOKENS, MAX_TAB_LINE, maxSettingsCss } from "@/lib/max-settings-look";

const read = (p: string) => readFileSync(p, "utf8");

// The values below are the approved demo v4 values (the preserved demo HTML is a document, not code, so it is not read here).
describe("Max settings = demo v4, rule by rule (his 24 Dec 2026 05:01 word)", () => {
  test("the switch carries the demo .sw values exactly", () => {
    expect([MAX_SWITCH.width, MAX_SWITCH.height, MAX_SWITCH.knob, MAX_SWITCH.inset, MAX_SWITCH.onLeft]).toEqual([48, 28, 20, 3, 23]);
    expect(MAX_SWITCH.offTrack).toBe("#132648");
    expect(MAX_SWITCH.onTrack).toBe(MAX_SETTINGS_TOKENS.pri);
    expect(MAX_SWITCH.offKnob).toBe(MAX_SETTINGS_TOKENS.mute);
  });

  test("the knob always sits INSIDE the track (the overflow of the first page can not come back)", () => {
    for (const on of [false, true]) {
      const { track, knob } = maxSwitchStyles(on);
      const inner = (track.width as number) - 2; // 1px border each side
      const left = knob.left as number;
      expect(typeof knob.left).toBe("number");
      expect(left).toBeGreaterThanOrEqual(0);
      expect(left + (knob.width as number)).toBeLessThanOrEqual(inner);
      expect((knob.top as number) + (knob.height as number)).toBeLessThanOrEqual((track.height as number) - 2);
      expect(knob.transform).toBeUndefined();
    }
  });

  test("demo tokens and the layout rules are copied word for word", () => {
    const css = maxSettingsCss();
    for (const v of Object.values(MAX_SETTINGS_TOKENS)) if (v !== MAX_SETTINGS_TOKENS.bg && v !== MAX_SETTINGS_TOKENS.panel && v !== MAX_SETTINGS_TOKENS.amb) expect(css).toContain(v);
    expect(css).toContain("max-width:1160px;margin:0 auto");
    expect(css).toContain("border-radius:16px;padding:6px 18px");
    expect(css).toContain("padding:14px 0;border-bottom:1px solid var(--mxs-line);flex-wrap:wrap");
    expect(css).toContain("padding:10px 11px;min-height:44px;white-space:nowrap");
    expect(css).toContain("border-radius:10px;min-height:40px;padding:0 10px");
    expect(css).toContain("border-radius:12px;padding:0 12px;min-height:44px");
    // every rule is scoped, so no other package and no other page changes
    for (const rule of css.split("\n")) expect(rule.startsWith("[data-ax-max-settings]") || rule.startsWith("@media (max-width:600px){[data-ax-max-settings]")).toBe(true);
  });

  test("the open tab carries the Steel to Silver line of the Org tabs", () => {
    expect(read("src/lib/max-skin-pure.ts")).toContain("#1E3557 0%,#3A5F9A 35%,#C3CCD8 75%,#F5F8FB 100%");
    expect(MAX_TAB_LINE).toBe("linear-gradient(90deg,#1E3557,#3A5F9A,#C3CCD8,#F5F8FB)");
    expect(maxSettingsCss()).toContain(`.mxs-tab[aria-selected="true"]::after{content:"";position:absolute;left:10px;right:10px;bottom:-1px;height:3px`);
  });

  test("one switch everywhere on the Max settings pages, never the Premium toggle", () => {
    const files = [
      "src/components/app/settings/MaxSettingsCenter.tsx",
      "src/components/app/settings/MaxLookSettings.tsx",
      "src/components/app/mailkey/MaxKeyDirectory.tsx",
    ];
    for (const f of files) {
      const s = read(f);
      expect(s).toContain("MaxSwitch");
      expect(s).not.toContain('role="switch"');
      expect(s).not.toContain("PremiumBits");
      expect(s).not.toContain("translate-x-");
    }
  });

  test("the Max layout: scoped style, tabs without arrow chips, head and search like the demo", () => {
    const layout = read("src/routes/app.settings.tsx");
    const max = layout.slice(layout.indexOf("function MaxCenterLayout"));
    expect(max).toContain('data-ax-max-settings=""');
    expect(max).toContain("<style>{maxSettingsCss()}</style>");
    expect(max).toContain('className="mxs-tabs"');
    expect(max).toContain('aria-selected={selected}');
    expect(max).not.toContain("HScroll");
    const center = read("src/components/app/settings/MaxSettingsCenter.tsx");
    expect(center).toContain('<h1 className="mxs-h1">Settings</h1>');
    expect(center).toContain('className="mxs-search"');
    expect(center).toContain("<kbd aria-hidden=\"true\">/</kbd>");
    expect(center).toContain('className="mxs-meaning"');
    expect(center).toContain('className="mxs-link"');
    expect(center).not.toContain("max-w-3xl");
    expect(center).not.toMatch(/\bAI\b settings|Coming soon/);
  });
});

describe("the Rust installer patch can never ship with a broken script again (his 24 Dec 2026 05:01 paste: rc=4)", () => {
  test("the embedded Python patch block of rust-engine-install.sh compiles", () => {
    const sh = read("docs/cursor-work/server/rust-engine-install.sh");
    const start = sh.indexOf("<<'PY'\n");
    const end = sh.indexOf("\nPY\n", start);
    expect(start).toBeGreaterThan(0);
    expect(end).toBeGreaterThan(start);
    const py = sh.slice(start + "<<'PY'\n".length, end + 1);
    const dir = mkdtempSync(join(tmpdir(), "axpatch-"));
    const f = join(dir, "patch.py");
    writeFileSync(f, py);
    // py_compile exits non-zero on a SyntaxError (the apostrophe in a single-quoted string that stopped his install)
    execFileSync("python3", ["-I", "-m", "py_compile", f], { stdio: "pipe" });
  });
});

describe("O-87: the switches outside Settings wear the one Max switch on Business Max (his 24 Dec 2026 05:30 word)", () => {
  test("every shared switch of the awam site uses the Max switch on Max and keeps its old look elsewhere", () => {
    const worldClocks = read("src/components/app/calendar/WorldClocks.tsx");
    expect(worldClocks).toContain("<MaxSwitchTrack on={prefs.market} />");
    expect(worldClocks).toContain('"relative h-5 w-9 shrink-0 rounded-full transition-colors"');
    const bits = read("src/components/app/premium/PremiumBits.tsx");
    expect(bits).toContain("<MaxSwitch on={checked} onChange={onChange} label={label} disabled={disabled} />");
    expect(bits).toContain("const maxLook = useMaxSkin();");
    const company = read("src/components/app/domains/CompanyAccountStep.tsx");
    expect(company).toContain("<MaxSwitch on={signin && switchUsable}");
  });

  test("no other switch is left in the awam screens", () => {
    const out = execFileSync("grep", ["-rl", 'role="switch"', "src/components", "src/routes"], { encoding: "utf8" })
      .split("\n")
      .filter(Boolean)
      .filter((f) => !f.endsWith(".test.ts") && !f.startsWith("src/routes/app.founder") && !f.startsWith("src/components/site/"))
      .sort();
    expect(out).toEqual([
      "src/components/app/calendar/WorldClocks.tsx",
      "src/components/app/domains/CompanyAccountStep.tsx",
      "src/components/app/premium/PremiumBits.tsx",
      "src/components/app/settings/MaxSwitch.tsx",
    ]);
  });
});

describe("O-86 is wired into the one upload road", () => {
  test("uploadAttachment cleans a photo first; a save forgets the cached switches", () => {
    const up = read("src/lib/mail-attachments.ts");
    expect(up).toContain("const file = await cleanPhoto(chosen);");
    expect(read("src/lib/max-settings-center.ts")).toContain("forgetPhotoSettings();");
    const clean = read("src/lib/photo-strip.ts");
    expect(clean).toContain("isMaxSkin(document.body.getAttribute(MAX_SKIN_ATTR))");
    expect(clean).toContain("return file;");
  });
});

test("the Settings Center name wears the Max folder look (Ice caps with the A logo side lines, his 24 Dec 06:02 word)", () => {
  const css = maxSettingsCss();
  expect(css).toContain("[data-ax-max-settings] .mxs-h1{display:flex");
  expect(css).toContain("letter-spacing:.3em;text-transform:uppercase;color:var(--mxs-ice)");
  expect(css).toContain("[data-ax-max-settings] .mxs-h1::before,[data-ax-max-settings] .mxs-h1::after{content:\"\"");
  expect(css).toContain("linear-gradient(#3A5F9A,#3A5F9A) bottom/100% 1px no-repeat");
});

test("the Ice caps face is loaded by the folder frame and the settings head themselves", () => {
  const frame = readFileSync("src/components/app/MaxPageFrame.tsx", "utf8");
  const head = readFileSync("src/components/app/settings/MaxSettingsCenter.tsx", "utf8");
  for (const f of [frame, head]) expect(f).toContain("family=Montserrat:wght@600&display=swap\" precedence=\"default\"");
});

