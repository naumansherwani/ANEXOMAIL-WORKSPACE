import type { DeskModule } from "../../types";
/** Anexo Team (his 9 Dec 2026 04:07 word: the sidebar item is named Anexo Team): live since D5c part 3f PP-25: everyone in the Hub with picture, role and presence from the signed staff board and photo doors. Joiner, mover, leaver and access review come in phase ON1-ON8. */
export const meta: DeskModule = {
  "key": "team",
  "group": "Anexomail Command OS",
  "label": "Anexo Team",
  "what": "Everyone who works in this Hub, with picture, role, who is online and on shift now, and who holds temporary access",
  "tech": "Rust, webauthn-rs, AD2 SQL (live)",
  "phase": "ON1-ON8",
  "founderSource": null,
  "status": "live"
};
