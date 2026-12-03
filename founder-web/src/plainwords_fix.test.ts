import { readFileSync } from "node:fs";
import { expect, test } from "bun:test";
// PF-1..PF-3: engine words stay in Systems; feature cards use plain words.
const live = readFileSync(new URL("./Live.tsx", import.meta.url), "utf8");
const fin = readFileSync(new URL("./Finance.tsx", import.meta.url), "utf8");
test("PF-1 no developer words on a feature card", () => {
  expect(live).not.toContain("Rust door");
  expect(live).not.toContain("{path}</span>");
  expect(fin).not.toContain("<code>{i.endpoint}</code>");
});
test("PF-2 unfinished parts say Coming soon in plain words", () => {
  expect(live).toContain("Coming soon. This part is not switched on yet. Nothing is lost.");
});
test("PF-3 phase letters are not shown on a card", () => {
  expect(fin).not.toContain("{i.phase}</span>");
});
test("PF-4 Managed Move-In is gone from the founder side (his order, it lives in the Command Center OS)", () => {
  const cat = readFileSync(new URL("./catalog.ts", import.meta.url), "utf8");
  const dk = readFileSync(new URL("./Decks.tsx", import.meta.url), "utf8");
  expect(cat).not.toContain("move_in");
  expect(dk).not.toContain("move_in");
  expect(dk).not.toContain("switched on in F8");
});
