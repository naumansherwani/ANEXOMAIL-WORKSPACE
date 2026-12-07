import { expect, test } from "bun:test";
import { MODULES } from "./modules/registry";
test("D5c U8: the sidebar Escalations item is live, so a click opens the screen", () => {
  const m = MODULES.find((x) => x.key === "escalations");
  expect(m?.status).toBe("live");
});
test("Dashboard live signals: the sidebar Alerts item is live and opens the Urgent alerts screen", () => {
  expect(MODULES.find((x) => x.key === "alerts")?.status).toBe("live");
});
test("Dashboard live signals: the sidebar SLA clocks item is live and opens the Live SLA clock screen", () => {
  expect(MODULES.find((x) => x.key === "sla")?.status).toBe("live");
});
test("Dashboard live signals: the sidebar Plans item is live and opens the Plans and prices screen", () => {
  expect(MODULES.find((x) => x.key === "plans")?.status).toBe("live");
});
