/**
 * New Year on the public pages (approved with the landing V4, his 31 Dec 2026 03:25 word): from the visitor's OWN midnight, for the whole of 1 January.
 * The owner's switch is NEW_YEAR_LAYER: set it to false and no page shows it. The visitor's switch is Stop or Start on the strip, kept in his own browser.
 */
export const NEW_YEAR_LAYER = true;

const KEY = "anx-new-year";

export function isNewYearDay(d: Date): boolean {
  return NEW_YEAR_LAYER && d.getMonth() === 0 && d.getDate() === 1;
}

export function newYearStopped(): boolean {
  try {
    return localStorage.getItem(KEY) === "off";
  } catch {
    return false;
  }
}

export function keepNewYearStopped(off: boolean): void {
  try {
    if (off) localStorage.setItem(KEY, "off");
    else localStorage.removeItem(KEY);
  } catch {
    /* a private window keeps nothing: the choice lasts for this visit */
  }
}

const COUNTRIES: readonly (readonly [string, string])[] = [
  ["Kiribati", "Pacific/Kiritimati"],
  ["New Zealand", "Pacific/Auckland"],
  ["Fiji", "Pacific/Fiji"],
  ["Australia", "Australia/Sydney"],
  ["Japan", "Asia/Tokyo"],
  ["South Korea", "Asia/Seoul"],
  ["China", "Asia/Shanghai"],
  ["Singapore", "Asia/Singapore"],
  ["Indonesia", "Asia/Jakarta"],
  ["Thailand", "Asia/Bangkok"],
  ["Bangladesh", "Asia/Dhaka"],
  ["Nepal", "Asia/Kathmandu"],
  ["India", "Asia/Kolkata"],
  ["Pakistan", "Asia/Karachi"],
  ["Afghanistan", "Asia/Kabul"],
  ["UAE", "Asia/Dubai"],
  ["Saudi Arabia", "Asia/Riyadh"],
  ["Türkiye", "Europe/Istanbul"],
  ["Finland", "Europe/Helsinki"],
  ["Egypt", "Africa/Cairo"],
  ["Germany", "Europe/Berlin"],
  ["Switzerland", "Europe/Zurich"],
  ["France", "Europe/Paris"],
  ["Nigeria", "Africa/Lagos"],
  ["United Kingdom", "Europe/London"],
  ["Brazil", "America/Sao_Paulo"],
  ["Argentina", "America/Argentina/Buenos_Aires"],
  ["United States (New York)", "America/New_York"],
  ["Mexico", "America/Mexico_City"],
  ["United States (Los Angeles)", "America/Los_Angeles"],
  ["Hawaii", "Pacific/Honolulu"],
];

/** Minutes a time zone is ahead of UTC at one moment, in milliseconds. */
function offsetAt(zone: string, t: number): number {
  const p: Record<string, number> = {};
  for (const x of new Intl.DateTimeFormat("en-US", { timeZone: zone, hourCycle: "h23", year: "numeric", month: "numeric", day: "numeric", hour: "numeric", minute: "numeric" }).formatToParts(t))
    p[x.type] = Number(x.value);
  return Date.UTC(p.year!, p.month! - 1, p.day!, p.hour!, p.minute!) - Math.floor(t / 60000) * 60000;
}

function span(ms: number): string {
  const m = Math.ceil(ms / 60000);
  if (m < 60) return `${m} min`;
  return `${Math.floor(m / 60)} h${m % 60 ? ` ${m % 60} min` : ""}`;
}

/** Every country of the list with the moment its new year begins, those of one moment together, in the order of the earth. */
function arrivals(year: number): { at: number; names: string[] }[] {
  const by = new Map<number, string[]>();
  for (const [name, zone] of COUNTRIES) {
    const at = Date.UTC(year, 0, 1) - offsetAt(zone, Date.UTC(year, 0, 1));
    by.set(at, [...(by.get(at) ?? []), name]);
  }
  return [...by].map(([at, names]) => ({ at, names })).sort((x, y) => x.at - y.at);
}
const listed = (n: string[]) => (n.length < 2 ? n.join("") : `${n.slice(0, -1).join(", ")} and ${n[n.length - 1]}`);

/**
 * The new year walks round the earth (his 31 Dec 2026 20:58 word: New Zealand had its new year and the page stood still). From the first country to the last
 * this names who has just reached it and who is next; before and after it is null.
 */
export function yearOnEarth(now: number): { year: number; at: number; names: string; short: string; next: string } | null {
  if (!NEW_YEAR_LAYER) return null;
  const year = new Date(now + 14 * 36e5).getUTCFullYear();
  const a = arrivals(year);
  const i = a.findLastIndex((x) => x.at <= now);
  const last = a[i];
  if (!last || now >= a[a.length - 1]!.at + 36e5) return null;
  const n = a[i + 1];
  return {
    year,
    at: last.at,
    names: listed(last.names),
    short: last.names.length > 2 ? `${last.names[0]}, ${last.names[1]} and more` : listed(last.names),
    next: n ? `Next: ${listed(n.names)} in ${span(n.at - now)}.` : "",
  };
}

/** One true line: which country has just reached the year, and which one is next. */
export function whereTheYearIs(year: number, now: number): string {
  const a = COUNTRIES.map(([name, zone]) => [name, Date.UTC(year, 0, 1) - offsetAt(zone, Date.UTC(year, 0, 1))] as const).sort((x, y) => x[1] - y[1]);
  const i = a.findIndex((x) => x[1] > now);
  if (i < 0) return `Happy New Year ${year} to every country.`;
  if (i === 0) return `${year} arrives first in ${a[0]![0]}, in ${span(a[0]![1] - now)}.`;
  return `${year} has reached ${a[i - 1]![0]}. Next: ${a[i]![0]} in ${span(a[i]![1] - now)}.`;
}
