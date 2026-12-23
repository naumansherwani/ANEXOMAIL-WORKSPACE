/**
 * Resolution Hub sidebar icon tiles (his 23 Dec 2026 23:36 word: "FOUNDER AUR HUB KI BHI MAX KI TARAH COLOURS WALA ICONS DO").
 * The colours are a COPY of the approved Business Max tile pairs, written here for the Hub alone; nothing is imported from the
 * awam or founder code. Each sidebar item gets one pair by its place in the list, so every item has its own colour.
 */
export const HUB_TILE_PAIRS: ReadonlyArray<readonly [string, string]> = [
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

/** Custom properties that give one sidebar icon its gradient tile. */
export function hubTileStyle(index: number): Record<string, string> {
  const n = HUB_TILE_PAIRS.length;
  const p = HUB_TILE_PAIRS[((index % n) + n) % n]!;
  return { "--c1": p[0], "--c2": p[1] };
}
