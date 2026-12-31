import type { Stop } from "./world-engine";

/** One stop for each part of a page: where the camera stands and which light falls. The words of the page never change here. */
export type SceneName = "home" | "about" | "security" | "ownership" | "migration" | "explore";

const part = (n: number) => `main > section:nth-of-type(${n})`;

export const SCENES: Record<SceneName, Stop[]> = {
  home: [
    ["#hero", "W", "own", 0, 0, 1, "l"],
    ["#pos", "W", "own", 0, 0.14, 1, "l"],
    ["#speed", "W", "noon", 0.04, 0.05, 0.9, "l"],
    ["#seal", "C", "eve", 0, 0, 1, "l"],
    ["#wing", "C", "night", 0, 0.08, 0.6, "l"],
    ["#keys", "W", "night", 0, 0.05, 0.6, "l"],
    ["#move-in", "M", "morn", 0, 0, 0.35, "l"],
    ["#plans", "W", "night", 0, 0.1, 0.55, "l"],
    ["#check", "C", "night", 0, 0, 0.4, "l"],
    ["#end", "W", "morn", 0, 0.05, 1, "l"],
  ],
  about: [
    [part(1), "W", "morn", 0, 0, 1, "l"],
    [part(3), "W", "morn", 0.04, 0.05, 0.8, "l"],
    [part(5), "W", "noon", 0, 0.05, 0.7, "l"],
    [part(7), "W", "eve", 0, 0.08, 0.7, "l"],
    [part(8), "W", "night", 0, 0.06, 0.8, "l"],
  ],
  security: [
    [part(1), "C", "eve", 0, 0, 1, "l", "g"],
    [part(3), "C", "night", 0, 0.04, 0.7, "l", "g"],
  ],
  ownership: [
    [part(1), "W", "eve", 0, 0.04, 0.8, "l"],
    [part(3), "W", "night", 0, 0.06, 0.7, "l"],
  ],
  explore: [
    [part(1), "W", "own", 0, 0, 1, "l"],
    [part(2), "W", "night", 0, 0.06, 0.6, "l"],
    [part(3), "W", "morn", 0, 0.03, 1, "l"],
  ],
  migration: [
    [part(1), "M", "morn", 0, 0, 0.35, "l"],
    [part(2), "M", "night", 0, 0.05, 0.35, "l"],
  ],
};
