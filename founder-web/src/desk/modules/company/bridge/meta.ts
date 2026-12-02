import type { DeskModule } from "../../types";
/** Bridge: The Executive Command link: link state, escalations from Executive Command with their answer times, activity and (Administrator only) the window and keys. Live since BL-29CC1-D5. */
export const meta: DeskModule = {
  "key": "bridge",
  "group": "Anexomail Command OS",
  "label": "Bridge",
  "what": "The Executive Command link: is it open, which escalations arrived, their answer times",
  "tech": "Kernel RPC over HTTP/3, Rust, Postgres",
  "phase": "D5",
  "founderSource": "Bridge",
  "status": "live"
};
