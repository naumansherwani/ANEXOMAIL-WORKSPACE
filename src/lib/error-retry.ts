/**
 * Which page errors cure themselves (his 23 Dec 2026 23:14 word: a person must not meet the "This page didn't load" page).
 * reload  = an old page file after a new version, or something outside the site (a browser translator, an extension) moved parts of
 *           the page, so the page and its code no longer agree; loading it again puts it right.
 * wait    = the server could not be reached for a moment; ask again after a short wait.
 * none    = a real fault: the error page is honest and stays.
 */
export type ErrorCure = "reload" | "wait" | "none";

export function errorCure(error: unknown): ErrorCure {
  const msg = error instanceof Error ? `${error.name}: ${error.message}` : String(error ?? "");
  if (/dynamically imported module|Importing a module script failed|ChunkLoadError|Unable to preload CSS/i.test(msg)) return "reload";
  if (/(removeChild|insertBefore)'? on 'Node'|object can not be found here/i.test(msg)) return "reload";
  if (/Failed to fetch|NetworkError when attempting|Load failed/i.test(msg)) return "wait";
  return "none";
}

export const CURE_WINDOW_MS = 120_000;
export const CURE_TRIES = 2;

/** The times kept after one more try, or null when the tries are used up (so it never loops). */
export function nextCure(times: readonly number[], now: number): number[] | null {
  const recent = times.filter((x) => Number.isFinite(x) && now - x < CURE_WINDOW_MS);
  return recent.length >= CURE_TRIES ? null : [...recent, now];
}
