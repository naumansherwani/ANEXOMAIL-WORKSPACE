import { describe, expect, test } from "bun:test";
import { readFileSync } from "fs";

import { detectPlace, gmtOffset, timePreview, zoneRegion } from "@/lib/max-time-place";

describe("Max Settings Time & clock: real clock, real city (his 24 Dec 2026 05:55 word)", () => {
  test("the city and area come from the device time zone, never invented", () => {
    expect(detectPlace("Asia/Karachi", null)).toEqual({ city: "Karachi", area: "Pakistan", source: "device", iana: "Asia/Karachi" });
    expect(detectPlace("", null).source).toBe("none");
    const odd = detectPlace("America/Argentina/Salta", null);
    expect(odd.city).not.toBe("");
    expect(odd.source).toBe("device");
  });

  test("a saved home city wins over the device", () => {
    const r = detectPlace("Europe/London", { city: "Lahore", country: "Pakistan", iana: "Asia/Karachi" });
    expect(r).toEqual({ city: "Lahore", area: "Pakistan", source: "home", iana: "Asia/Karachi" });
  });

  test("12 hour and 24 hour write the same real moment two ways", () => {
    const at = new Date("2026-12-24T10:30:00Z");
    expect(timePreview(at, true, "Asia/Karachi")).toBe("3:30 PM");
    expect(timePreview(at, false, "Asia/Karachi")).toBe("15:30");
    expect(gmtOffset(at, "Asia/Karachi")).toBe("GMT+5");
    expect(zoneRegion("Etc/UTC")).toBe("");
    expect(zoneRegion("Asia/Karachi")).toBe("Asia");
  });

  test("the rows are real controls on the Settings page, the clock reads the device, nothing is mocked", () => {
    const ui = readFileSync("src/components/app/settings/MaxTimePlace.tsx", "utf8");
    expect(ui).toContain("useClockPref()");
    expect(ui).toContain("new Date()");
    expect(ui).toContain("navigator.geolocation.getCurrentPosition");
    expect(ui).not.toMatch(/mock|sample|fake|lorem/i);
    const center = readFileSync("src/components/app/settings/MaxSettingsCenter.tsx", "utf8");
    expect(center).toContain('row.key === "place.time_format"');
    expect(center).toContain('row.key === "place.home_city"');
  });
});
