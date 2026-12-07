import type { DeskModule } from "../../types";
/** SLA clocks: Plan-based first-response and resolution clocks, breach warnings, pause rules. Live since D5c Dashboard live signals: the sidebar item opens the same Live SLA clock screen as the dashboard card. */
export const meta: DeskModule = {
  "key": "sla",
  "group": "Anexomail Workspace",
  "label": "SLA clocks",
  "what": "Plan-based first-response and resolution clocks, breach warnings, pause rules",
  "tech": "Rust scheduler, Postgres, plan rows (R3p)",
  "phase": "R3f",
  "founderSource": null,
  "status": "live"
};
