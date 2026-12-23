/**
 * Founder sidebar icon tiles (his 23 Dec 2026 23:36 word: "FOUNDER AUR HUB KI BHI MAX KI TARAH COLOURS WALA ICONS DO").
 * A COPY of the approved Business Max tile pairs, written for the founder alone; nothing is imported from the awam or Hub code.
 */
const PAIRS: ReadonlyArray<readonly [string, string]> = [
  ["#6C7BF2", "#4651C4"],
  ["#F0654D", "#C23B2A"],
  ["#27B28A", "#17806B"],
  ["#E8A23A", "#BD7A12"],
  ["#B35CE0", "#8036B0"],
  ["#2FA6C9", "#1B7491"],
  ["#5BBF5A", "#3B8D3A"],
  ["#2BB5B0", "#1B827E"],
  ["#E2557B", "#B02F55"],
  ["#7A68F0", "#5143C2"],
];

const BY_KEY: Readonly<Record<string, number>> = {
  dashboard: 0, bridge: 5, mail: 1, people: 2, ai: 9, systems: 7, control: 4, finance: 6, release: 3, audit: 5, security: 8,
};

/** Custom properties for one sidebar icon tile, or nothing for an item without a tile (the plain icon stays). */
export function navTileStyle(key: string): Record<string, string> {
  const i = Object.prototype.hasOwnProperty.call(BY_KEY, key) ? BY_KEY[key]! : -1;
  return i < 0 ? {} : { "--c1": PAIRS[i]![0], "--c2": PAIRS[i]![1] };
}
