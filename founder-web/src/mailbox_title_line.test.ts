import { expect, test } from "bun:test";
import { readFileSync } from "node:fs";
const css = readFileSync(new URL("./mailbox.css", import.meta.url), "utf8");
test("the folder name stays on one line with its select box: the page rule for h2 cannot move it", () => {
  expect(css).toMatch(/\.pg \.mbx-lh h2\{margin:0;/);
  expect(css).toMatch(/\.pg \.mbx-empty h2\{margin:0;/);
});
