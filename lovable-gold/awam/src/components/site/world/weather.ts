/**
 * The weather of the valley behind the public pages (his 31 Dec 2026 04:15 word: mist that comes and goes, and a scene that changes every week;
 * his 04:23 word: a round of seventy seconds, snow only at night and on New Year's Day, the edges of the tower breathe once in six seconds).
 * It lies in the distance of the picture, behind the words and behind the tower, and never stands still for long.
 */
export const WEATHERS = ["mist", "cloud", "beams"] as const;
export type Weather = (typeof WEATHERS)[number];

/** Seconds of one round: a clear valley, the weather arrives, stays, and leaves. */
export const ROUND = { clear: 30, come: 10, stay: 15, go: 15 } as const;
const WHOLE = ROUND.clear + ROUND.come + ROUND.stay + ROUND.go;

/** One weather for each week of the visitor's own calendar, Monday to Sunday, in turn. The mist has the week of its birth, 28 December 2026. */
export function weatherOfWeek(d: Date): Weather {
  const day = Math.floor(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 864e5);
  return WEATHERS[(Math.floor((day + 3) / 7) + 2) % WEATHERS.length]!;
}

/** How much of it is there, 0 to 1, a given number of seconds after the page opened. */
export function weatherAmount(s: number): number {
  const t = ((s % WHOLE) + WHOLE) % WHOLE - ROUND.clear;
  const ease = (x: number) => x * x * (3 - 2 * x);
  if (t <= 0) return 0;
  if (t < ROUND.come) return ease(t / ROUND.come);
  if (t < ROUND.come + ROUND.stay) return 1;
  return ease(Math.max(0, 1 - (t - ROUND.come - ROUND.stay) / ROUND.go));
}

/** Its colour in each light of the day: pearl white, golden peach, deep slate blue. */
export const WEATHER_TINT: Record<string, readonly [number, number, number]> = {
  morn: [0.91, 0.933, 0.961],
  noon: [0.91, 0.933, 0.961],
  eve: [0.949, 0.776, 0.627],
  night: [0.2, 0.27, 0.42],
};
