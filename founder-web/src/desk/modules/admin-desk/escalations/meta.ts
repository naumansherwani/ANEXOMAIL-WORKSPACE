import type { DeskModule } from "../../types";
/** Escalations: every customer case the team opens, the escalate form to Executive Command, and the case list (keyset paging, whole-history sort, counts, timeline). Live since BL-29CC1-D5C part 4 (AD68 + AD69). */
export const meta: DeskModule = {
  "key": "escalations",
  "group": "Customer Operations",
  "label": "Escalations",
  "what": "Every customer case your team opens, and money matters passed to Executive Command",
  "tech": "Kernel RPC over HTTP/3, Rust, Postgres",
  "phase": "D5c",
  "founderSource": null,
  "status": "live"
};
