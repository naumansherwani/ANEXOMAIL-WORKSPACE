import type { DeskModule } from "../../types";
/** Systems: Per-tenant health, capacity and speed. Live since phase D7 (22 Nov 2026): plain status for every employee; technical rows only for owner / admin / engineer. */
export const meta: DeskModule = {
  "key": "systems",
  "group": "Anexomail Command OS",
  "label": "Systems",
  "what": "Is the Hub working? Plain status for every employee, with what to tell customers (the Hub's own, not the Founder view)",
  "tech": "Rust probes, Postgres",
  "phase": "D7",
  "founderSource": "Systems",
  "status": "live"
};
