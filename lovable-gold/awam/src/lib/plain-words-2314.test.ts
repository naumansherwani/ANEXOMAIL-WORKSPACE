import { expect, test } from "bun:test";
import { readFileSync } from "node:fs";
/** His 23 Dec 2026 23:14 word: "BACKEND KA KOI BHI WORD NAHI CHAIYE", the folder pages speak like a person. */
test("no system words on the folder pages", () => {
  const files = ["components/app/dashboard/Panels.tsx", "components/app/work/WorkChainBoard.tsx", "components/app/work/DecisionLedger.tsx", "components/app/work/EmailBridge.tsx", "components/app/work/LedgerSeal.tsx", "components/app/safety/SafetyPanels.tsx", "components/app/crm/CrmGraph.tsx", "routes/app.crm.index.tsx", "routes/app.org.index.tsx", "routes/app.org.roles.tsx", "routes/app.analytics.index.tsx", "routes/app.safety.tsx", "routes/app.people.tsx", "routes/app.work.tsx"];
  const bad = ["open objects", "blended rate", "one record, UTC", "Execution chain", "privilege radar", "recorded links only", "No risk rows", "in this state", "one spine", "sealed evidence and device", "report(s)", "Work bridge", "pipeline as a current", "rewritten in place"];
  for (const f of files) {
    const s = readFileSync(`src/${f}`, "utf8").replace(/\/\*[\s\S]*?\*\/|^\s*\/\/.*$/gm, "");
    for (const b of bad) expect(`${f}: ${s.includes(b) ? b : "ok"}`).toBe(`${f}: ok`);
  }
});
