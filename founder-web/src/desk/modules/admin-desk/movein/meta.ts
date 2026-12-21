import type { DeskModule } from "../../types";
/** Managed Move-In: Customer onboarding cockpit: slots, cut-overs, mailbox and DNS checks. Phase R4-11, card M5 (BL-HUB-MOVEIN, his word 21 Dec 2026): live, counts only, signed and verified (DeskMoveIn.tsx, door /desk/v1/movein/board). */
export const meta: DeskModule = {
  "key": "movein",
  "group": "Customer Operations",
  "label": "Managed Move-In",
  "what": "Customer onboarding cockpit: slots, cut-overs, mailbox and DNS checks",
  "tech": "Rust, HTTP/3 signed Control Plane door, Postgres (AD82, AD83), kernel",
  "phase": "R4-11",
  "founderSource": "Managed Move-In",
  "status": "live"
};
