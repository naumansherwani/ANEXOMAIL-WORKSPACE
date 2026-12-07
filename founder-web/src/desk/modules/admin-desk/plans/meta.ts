import type { DeskModule } from "../../types";
/** Plans: Which plan a company is on and what it entitles (support lane, response hours, priority). Live since D5c Dashboard live signals: the sidebar item opens the same Plans and prices screen as the dashboard card. */
export const meta: DeskModule = {
  "key": "plans",
  "group": "Customer Operations",
  "label": "Plans",
  "what": "Which plan a company is on and what it entitles (support lane, response hours, priority)",
  "tech": "Signed read-only lookup to the control plane, versioned package registry (PostgreSQL, forced RLS), Rule 52 kernel calls",
  "phase": "R3p",
  "founderSource": null,
  "status": "live"
};
