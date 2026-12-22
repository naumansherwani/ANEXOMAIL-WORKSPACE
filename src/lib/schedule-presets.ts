// Business Max compose (his 23 Dec 2026 01:55 word): the founder compose pattern, moulded for the awam.
// Send-later presets in the person's own device time: Later today, Tonight, Tomorrow, Monday (Custom = the
// same datetime box the compose already had). A preset only fills that box, so how a scheduled mail is sent
// does not change. Pure, no clock inside: the caller passes "now".

export type SchedulePreset = { key: "later" | "tonight" | "tomorrow" | "monday"; label: string; when: string; at: Date };

const pad = (n: number) => String(n).padStart(2, "0");

/** The value of a datetime-local input for a date in local time. */
export function toLocalInput(d: Date): string {
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

const hm = (d: Date) => `${pad(d.getHours())}:${pad(d.getMinutes())}`;
const DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

export function schedulePresets(now: Date): SchedulePreset[] {
  const out: SchedulePreset[] = [];
  // Later today: three hours on, rounded up to the next 10 minutes, only while it stays today.
  const later = new Date(now.getTime() + 3 * 3600_000);
  later.setSeconds(0, 0);
  later.setMinutes(Math.ceil(later.getMinutes() / 10) * 10);
  if (later.getDate() === now.getDate()) out.push({ key: "later", label: "Later today", when: `Today ${hm(later)}`, at: later });
  // Tonight 20:00, only while that is still at least an hour away.
  const tonight = new Date(now);
  tonight.setHours(20, 0, 0, 0);
  if (tonight.getTime() - now.getTime() >= 3600_000) out.push({ key: "tonight", label: "Tonight", when: "Today 20:00", at: tonight });
  // Tomorrow 09:00.
  const tomorrow = new Date(now);
  tomorrow.setDate(now.getDate() + 1);
  tomorrow.setHours(9, 0, 0, 0);
  out.push({ key: "tomorrow", label: "Tomorrow", when: "Tomorrow 09:00", at: tomorrow });
  // Next Monday 09:00 (never today, never tomorrow twice).
  const monday = new Date(now);
  const ahead = ((8 - now.getDay()) % 7) || 7;
  monday.setDate(now.getDate() + ahead);
  monday.setHours(9, 0, 0, 0);
  if (toLocalInput(monday) !== toLocalInput(tomorrow))
    out.push({ key: "monday", label: "Monday", when: `${DAYS[monday.getDay()]} ${monday.getDate()} ${MONTHS[monday.getMonth()]}, 09:00`, at: monday });
  return out;
}

/** His 02:18 list (P2): the send-later times are shown with the sender's own time zone, e.g. "Asia/Karachi (GMT+5)". */
export function zoneLabel(now: Date = new Date(), zone?: string): string {
  const tz = zone || Intl.DateTimeFormat().resolvedOptions().timeZone || "UTC";
  let off = "";
  try {
    off = new Intl.DateTimeFormat("en-GB", { timeZone: tz, timeZoneName: "shortOffset" }).formatToParts(now).find((p) => p.type === "timeZoneName")?.value ?? "";
  } catch { off = ""; }
  return off ? `${tz} (${off})` : tz;
}
