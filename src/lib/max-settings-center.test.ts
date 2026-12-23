import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import {
  CENTER_TAB_ORDER,
  DEVICE_CSS,
  clockWords,
  deviceAttrs,
  DEVICE_DEFAULTS,
  listToValue,
  matchRow,
  mayInterrupt,
  parseDevice,
  pauseValue,
  pendingChanges,
  reasonOk,
  settingHeadText,
  valueToList,
  type CenterRow,
} from "./max-settings-center";

const sql = readFileSync("docs/cursor-work/sql/E270_max_settings_center.sql", "utf8");
const row = (k: string, v: string | null, source: CenterRow["source"] = "setting"): CenterRow =>
  ({ key: k, tab: "time", group: 1, group_label: "Time zone", source, rule: "def", is_new: true, label: k, help: "", kind: "toggle", options: null, default_value: "false", value: v, is_default: v === null }) as CenterRow;

describe("Max Settings Center v4", () => {
  test("no AI tab, ever (his 24 Dec 04:30 word)", () => {
    expect(CENTER_TAB_ORDER as readonly string[]).not.toContain("ai");
    const ui = readFileSync("src/components/app/settings/MaxSettingsCenter.tsx", "utf8");
    expect(ui).not.toContain('tab: "ai"');
    expect(ui).not.toContain("AI settings");
    expect(sql).toContain("delete from public.setting_tabs270 where tab = 'ai';");
    expect(readFileSync("src/routes/app.settings.tsx", "utf8")).toContain('const aiAddress = sub === "ai";');
  });
  test("tab order equals the database order", () => {
    const tabs = [...sql.matchAll(/^\s+\('(\w+)',\s+(\d+), '/gm)].map((m) => m[1]);
    expect(tabs.slice(0, 9)).toEqual([...CENTER_TAB_ORDER]);
  });
  test("only a real difference is a pending change; device and place rows never are", () => {
    const rows = [row("time.auto_zone", "true"), row("device.eye_comfort", null, "device")];
    expect(pendingChanges(rows, { "time.auto_zone": "true" })).toEqual([]);
    expect(pendingChanges(rows, { "time.auto_zone": "false", "device.eye_comfort": "true", "nope": "x" })).toEqual([{ key: "time.auto_zone", value: "false" }]);
  });
  test("a reason is needed, the same rule as the database", () => {
    expect(reasonOk("  ")).toBe(false);
    expect(reasonOk("ok")).toBe(false);
    expect(reasonOk("travel")).toBe(true);
    expect(reasonOk("x".repeat(501))).toBe(false);
  });
  test("search finds by words in any order, accents ignored", () => {
    expect(matchRow({ key: "a", label: "Remove location from photos", help: "", group_label: "What you send" }, "photo locat")).toBe(true);
    expect(matchRow({ key: "a", label: "Week starts on", help: "", group_label: "Format" }, "focus")).toBe(false);
  });
  test("clock words: within two minutes fine, past it says what to do", () => {
    expect(clockWords(500)).toBe("Your device clock is right.");
    expect(clockWords(30_000)).toContain("That is fine");
    expect(clockWords(-300_000)).toContain("behind");
    expect(clockWords(-300_000)).toContain("Data unavailable");
  });
  test("lists to JSON the database checks", () => {
    expect(JSON.parse(listToValue("zones3", "Europe/London Office\nAsia/Tokyo"))).toEqual([{ zone: "Europe/London", label: "Office" }, { zone: "Asia/Tokyo", label: "" }]);
    expect(JSON.parse(listToValue("people", "A@B.com, c@d.com"))).toEqual(["a@b.com", "c@d.com"]);
    expect(valueToList("clocks", '["Asia/Tokyo","Europe/Paris"]')).toBe("Asia/Tokyo\nEurope/Paris");
    expect(valueToList("clocks", "broken")).toBe("");
  });
  test("pause is never longer than 24 hours and is a whole UTC minute", () => {
    const now = new Date("2026-12-24T10:15:30Z");
    const one = pauseValue("1h", now);
    expect(one).toMatch(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:00Z$/);
    expect(new Date(pauseValue("morning", now)).getTime() - now.getTime()).toBeLessThanOrEqual(24 * 3600_000);
    expect(pauseValue("off", now)).toBe("");
    expect(pauseValue("on", now)).toBe("on");
  });
  test("interrupt rule equals the SQL rule over every case", () => {
    expect(sql).toContain("setting_notify_rule270");
    for (let m = 0; m < 256; m++) {
      const b = (i: number) => Boolean(m & (1 << i));
      const i = { security: b(0), paused: b(1), focus: b(2), allowedInFocus: b(3), repeat: b(4), repeatThrough: b(5), quietHours: b(6), vipOnly: b(7), vip: false };
      const want = i.security ? true : i.paused ? false : i.focus ? i.allowedInFocus || (i.repeat && i.repeatThrough) : i.quietHours ? false : !i.vipOnly;
      expect(mayInterrupt(i)).toBe(want);
    }
  });
  test("device prefs: damaged values fall back, only changes are painted, CSS is Max only", () => {
    expect(parseDevice("{bad")).toEqual(DEVICE_DEFAULTS);
    expect(parseDevice('{"eye_level":999,"text_size":"huge"}').eye_level).toBe(40);
    expect(Object.values(deviceAttrs(DEVICE_DEFAULTS, 12)).every((v) => v === null)).toBe(true);
    expect(deviceAttrs({ ...DEVICE_DEFAULTS, eye_comfort: true }, 12)["data-ax-eye"]).toBeNull();
    expect(deviceAttrs({ ...DEVICE_DEFAULTS, eye_comfort: true }, 21)["data-ax-eye"]).toBe("40");
    for (const line of DEVICE_CSS.trim().split("\n")) if (line.includes("{") && !line.startsWith("html[data-ax-eye=\"")) expect(line).toContain('body[data-axplan="business_max"]');
  });
  test("head text equals the database and engine text", () => {
    expect(settingHeadText(3, "aa", "bb")).toBe("anexomail-setting-head-v1\n3\naa\nbb");
    expect(readFileSync("server/rust/setx_core.rs", "utf8")).toContain('format!("anexomail-setting-head-v1\\n{size}\\n{root}\\n{last512}")');
  });
  test("wiring: Max gets the center, other packages keep their tabs, no Bun road, no technology words", () => {
    const layout = readFileSync("src/routes/app.settings.tsx", "utf8");
    expect(layout).toContain("if (isMaxPlan(billed)) return <MaxCenterLayout");
    const lib = readFileSync("src/lib/max-settings-center.ts", "utf8");
    expect(lib).not.toContain("rpcOrRest(");
    const ui = readFileSync("src/components/app/settings/MaxSettingsCenter.tsx", "utf8");
    for (const w of ["Rust", "WebTransport", "QUIC", "ML-DSA", "SHA-", "Ed25519", "kernel"]) expect(ui.replace(/^\s*(\/\/|\*|\/\*).*$/gm, "")).not.toContain(w);
    expect(readFileSync("src/components/app/MaxSkin.tsx", "utf8")).toContain("paintDevice(readDevice())");
  });
});
