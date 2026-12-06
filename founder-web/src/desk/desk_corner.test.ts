import { test, expect } from "bun:test";
import { readFileSync } from "node:fs";
test("only the account bar and the clock row run to the right corner; cards keep 62rem", () => {
  const s = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
  expect(s).toContain(".dsk-main>*{max-width:62rem}");
  expect(s).toContain(".dsk-main>.dsk-bar,.dsk-main>.dsk-top{max-width:none}");
});
