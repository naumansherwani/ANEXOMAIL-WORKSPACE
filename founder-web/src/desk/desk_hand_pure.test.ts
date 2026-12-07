import { expect, test } from "bun:test";
import { HAND_CSS, HAND_MAIN } from "./desk_hand_pure";
test("hand cursor on everything pressable, founder navy on main buttons", () => {
  expect(HAND_CSS).toContain(".dsk button");
  expect(HAND_CSS).toContain("cursor:pointer");
  expect(HAND_CSS).toContain("oklch(0.50 0.098 258)");
  expect(HAND_MAIN).toContain(".dpl-go");
});
test("shell carries it and never imports a founder file", async () => {
  const s = await Bun.file(new URL("./DeskShell.tsx", import.meta.url)).text();
  expect(s).toContain("HAND_CSS");
  expect(await Bun.file(new URL("./desk_hand_pure.ts", import.meta.url)).text()).not.toMatch(/from "\.\.\//);
});
