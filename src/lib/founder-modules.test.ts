import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

// K11.3.C C-2 (28 Dec 2026): each founder module moved out of the awam code kept every hook and every founder door it had, and asks no awam door.
const MODULES: Record<string, { hooks: number; doors: string[] }> = {
  "founder-admin-center": { hooks: 1, doors: ["/api/founder/admin/overview"] },
  "founder-analytics": { hooks: 1, doors: ["/api/founder/analytics/overview"] },
  "founder-crm": { hooks: 2, doors: ["/api/founder/crm/state", "/api/founder/crm/toggle"] },
  "founder-integrations": { hooks: 1, doors: ["/api/founder/integrations/overview"] },
  "founder-movein": { hooks: 11, doors: ["/api/founder/movein/arm", "/api/founder/movein/cockpit", "/api/founder/movein/deal/:id", "/api/founder/movein/dns", "/api/founder/movein/exception", "/api/founder/movein/invoice", "/api/founder/movein/mailbox", "/api/founder/movein/rollback", "/api/founder/movein/runbook", "/api/founder/movein/schedule", "/api/founder/movein/transition"] },
  "founder-org": { hooks: 4, doors: ["/api/founder/org/impersonate", "/api/founder/org/kill-switch", "/api/founder/org/list", "/api/founder/org/state"] },
  "founder-perf": { hooks: 1, doors: ["/api/founder/perf/overview"] },
  "founder-release": { hooks: 11, doors: ["/api/founder/release/checklist", "/api/founder/release/checklist/item", "/api/founder/release/checks", "/api/founder/release/deployments", "/api/founder/release/lock", "/api/founder/release/overview", "/api/founder/release/roadmap", "/api/founder/release/run", "/api/founder/revenue/pipeline"] },
  "founder-revenue": { hooks: 1, doors: ["/api/founder/revenue/overview"] },
  "founder-security-platform": { hooks: 1, doors: ["/api/founder/security/overview"] },
  "founder-settings": { hooks: 1, doors: ["/api/founder/settings/overview"] },
};

describe("founder modules", () => {
  for (const [name, want] of Object.entries(MODULES)) {
    const s = readFileSync(`src/lib/${name}.ts`, "utf8");
    test(`${name}: every hook and founder door is still there, and nothing else`, () => {
      expect((s.match(/^export (?:const|function) use/gm) ?? []).length).toBe(want.hooks);
      const doors = [...new Set([...s.matchAll(/["`](\/api\/[^"`]*)["`]/g)].map((m) => m[1].replace("${id}", ":id")))].sort();
      expect(doors).toEqual(want.doors);
    });
  }
});
