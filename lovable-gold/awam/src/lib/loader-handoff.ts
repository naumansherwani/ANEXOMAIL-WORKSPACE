// loader-handoff: the whole website has ONE loading scene (WorkspaceLoader). When one copy of it replaces another (the sign-in
// screen hands over to the app), the new one must not fly its panels in a second time. This keeps only two numbers in memory:
// how many copies are on screen, and when the last one left.

export const HANDOFF_MS = 1500;
let live = 0;
let goneAt = 0;

export function loaderShown(): void {
  live += 1;
}

export function loaderGone(now: number): void {
  live = Math.max(0, live - 1);
  goneAt = now;
}

/** True when a copy is still on screen, or left a moment ago: the next one starts already assembled. */
export function loaderSettled(now: number): boolean {
  return live > 0 || (goneAt > 0 && now - goneAt >= 0 && now - goneAt < HANDOFF_MS);
}

export function resetLoaderHandoff(): void {
  live = 0;
  goneAt = 0;
}
