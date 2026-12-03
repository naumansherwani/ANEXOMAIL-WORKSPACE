// LOOK A "Glass" drop-down (his word 4 Dec 2026: approved, locked). Pure rules of the list, no DOM: which row the keyboard moves to, which row a typed letter finds.
export type Opt = { word: string; label: string };
/** Next highlighted row for a key. -1 = nothing highlighted yet. The list never wraps past its ends on Home/End and wraps on the arrows. */
export function nextIndex(key: string, at: number, n: number): number {
  if (n <= 0) return -1;
  if (key === "ArrowDown") return at < 0 ? 0 : (at + 1) % n;
  if (key === "ArrowUp") return at < 0 ? n - 1 : (at - 1 + n) % n;
  if (key === "Home" || key === "PageUp") return 0;
  if (key === "End" || key === "PageDown") return n - 1;
  return at;
}
/** Type-ahead: the first row after `at` whose label starts with the typed letters (case does not matter); none = stay. */
export function findByText(opts: readonly Opt[], typed: string, at: number): number {
  const t = typed.trim().toLowerCase(); if (!t || !opts.length) return at;
  for (let i = 1; i <= opts.length; i++) { const j = (Math.max(at, -1) + i) % opts.length; if (opts[j]!.label.toLowerCase().startsWith(t)) return j; }
  return at;
}
/** The text on the closed box: the chosen label, else the placeholder. */
export function shownLabel(opts: readonly Opt[], value: string, placeholder: string): string { return opts.find((o) => o.word === value)?.label ?? placeholder; }
