import { expect, test } from "bun:test";
import { readFileSync } from "node:fs";
// his 8 Dec photo: the case list box stopped short of the right edge and the State column was cut.
test("the case list and the case page use the whole width on a wide screen", () => {
  const sh = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
  expect(sh).toContain(".dsk-main>*:has(.dl),.dsk-main>*:has(.dcd){max-width:none}");
});
test("the State and Reason cells wrap instead of being cut", () => {
  const l = readFileSync(new URL("./DeskEscalationList.tsx", import.meta.url), "utf8");
  expect(l).toContain(".dl td[data-k=state],.dl td[data-k=reason]{white-space:normal");
  expect(l).toContain("data-k={c[0]}");
});
