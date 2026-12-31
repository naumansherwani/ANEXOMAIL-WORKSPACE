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

/** The hours around a turn of the year in which some country is celebrating or about to: only then is the table of the earth loaded. */
export function yearIsNear(now: number): boolean {
  if (!NEW_YEAR_LAYER) return false;
  const y = new Date(now + 864e5).getUTCFullYear();
  const from = Date.UTC(y, 0, 1) - 15 * 36e5;
  return now >= from && now < from + 54 * 36e5;
}

function span(ms: number): string {
  if (ms <= 6e4) return `${Math.max(1, Math.ceil(ms / 1000))} seconds`;
  const m = Math.ceil(ms / 60000);
  if (m < 60) return `${m} min`;
  return `${Math.floor(m / 60)} h${m % 60 ? ` ${m % 60} min` : ""}`;
}
const listed = (n: string[]) => (n.length < 3 ? n.join(" and ") : `${n[0]}, ${n[1]} and ${n.length - 2} more`);

export interface OnEarth {
  year: number;
  /** the moment the newest countries reached the year */
  at: number;
  names: string;
  next: string;
  nextAt: number;
  reached: number;
  total: number;
}

/**
 * The new year walks round the earth (his 31 Dec 2026 20:58 and 21:08 words). From the first country to one hour after the last this names who has just reached it,
 * how many have, and who is next; before and after it is null. The list is worked out by the browser, nobody writes it.
 */
export function yearOnEarth(now: number, earth: { roundTheEarth: (y: number) => { list: { at: number; names: string[]; reached: number }[]; total: number } }): OnEarth | null {
  if (!yearIsNear(now)) return null;
  // on the visitor's own 2 January everything is gone, also in the far east where the last countries of the earth are still waiting (his 21:15 word)
  const d = new Date(now);
  if (d.getMonth() === 0 && d.getDate() > 1) return null;
  const year = new Date(now + 15 * 36e5).getUTCFullYear();
  const { list, total } = earth.roundTheEarth(year);
  const i = list.filter((x) => x.at <= now).length - 1;
  const last = list[i];
  if (!last || now >= list[list.length - 1]!.at + 36e5) return null;
  const n = list[i + 1];
  return { year, at: last.at, names: listed(last.names), next: n ? `Next: ${listed(n.names)} in ${span(n.at - now)}.` : "", nextAt: n?.at ?? 0, reached: last.reached, total };
}
