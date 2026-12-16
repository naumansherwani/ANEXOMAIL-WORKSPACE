/**
 * Dashboard clock of the Basic look (demo v3 approved 16 Dec 2026 07:29): big time with AM or PM, then the date and the city.
 * No seconds and no line under the time (his 07:06 word). Pure helpers only.
 */
export type DashClockParts = { time: string; period: string; date: string; zone: string };

/** GMT offset words for a zone at a moment: "GMT+5", "GMT-3:30", "GMT". */
export function gmtOffsetWords(offsetMinutes: number): string {
  if (!Number.isFinite(offsetMinutes) || offsetMinutes === 0) return "GMT";
  const sign = offsetMinutes > 0 ? "+" : "-";
  const a = Math.abs(Math.round(offsetMinutes));
  const h = Math.floor(a / 60);
  const m = a % 60;
  return `GMT${sign}${h}${m ? `:${String(m).padStart(2, "0")}` : ""}`;
}

/** Hour and minute only. 12h: "7:06" + "AM"; 24h: "07:06" + "". */
export function dashClockTime(hours: number, minutes: number, use12h: boolean): { time: string; period: string } {
  const mm = String(minutes).padStart(2, "0");
  if (use12h) return { time: `${hours % 12 || 12}:${mm}`, period: hours < 12 ? "AM" : "PM" };
  return { time: `${String(hours).padStart(2, "0")}:${mm}`, period: "" };
}

export function dashClockParts(now: Date, use12h: boolean, city: string): DashClockParts {
  const { time, period } = dashClockTime(now.getHours(), now.getMinutes(), use12h);
  let date = "";
  try {
    date = now.toLocaleDateString(undefined, { weekday: "long", day: "numeric", month: "long" });
  } catch {
    date = now.toDateString();
  }
  const off = gmtOffsetWords(-now.getTimezoneOffset());
  return { time, period, date, zone: city ? `${city} · ${off}` : off };
}
