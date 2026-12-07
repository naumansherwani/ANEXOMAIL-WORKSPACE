import { expect, test } from "bun:test";
import { MODULES } from "./modules/registry";
test("D5c U8: the sidebar Escalations item is live, so a click opens the screen", () => {
  const m = MODULES.find((x) => x.key === "escalations");
  expect(m?.status).toBe("live");
});
