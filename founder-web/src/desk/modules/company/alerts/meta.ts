import type { DeskModule } from "../../types";
/** Alerts: Circuit-breaker freezes, SLA breaches, key events (Desk's own bridge, never the Founder Bridge). Live since D5c Dashboard live signals: the sidebar item opens the same Urgent alerts screen as the dashboard card. */
export const meta: DeskModule = {
  "key": "alerts",
  "group": "Anexomail Command OS",
  "label": "Alerts",
  "what": "Circuit-breaker freezes, SLA breaches, key events (the Hub's own bridge, never the Founder Bridge)",
  "tech": "Postgres fadm_alert, Rust",
  "phase": "ON11",
  "founderSource": null,
  "status": "live"
};
