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
