import type { DeskModule } from "../../types";
/** Incidents: Notice to affected companies, status messages, timeline. Planned in phase R5f; not connected yet (the rail says so, nothing is faked). */
export const meta: DeskModule = {
  "key": "incidents",
  "group": "Customer Operations",
  "label": "Incidents",
  "what": "Notice to affected companies, status messages, timeline",
  "tech": "Rust, Postgres, signed notices",
  "phase": "R5f",
  "founderSource": null,
  "status": "planned"
};
