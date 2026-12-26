// His 26 Dec 2026 11:50 word: "AUR SECUIRTY VAULT MAIN DESK KA WORD NIKAL DO YEH YAHAN PE RESOULTION HUB AYE GA".
// Every sentence a person can see on the Security Vault page names the Resolution Hub, never the Desk.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";

const here = import.meta.dir;
const read = (f: string) => readFileSync(join(here, f), "utf8");
// the boxes drawn on the Security Vault page (DeskCards.tsx: KeyTransferFinish, DeskLock, DeskSecurity, DeskKeyLog, DeskVault, DeskKeyCopy, BridgeWindow)
const files = ["DeskSecurity.tsx", "desk_security_pure.ts", "desk_keylog_pure.ts", "DeskVault.tsx", "DeskKeyCopy.tsx", "desk_keycopy_pure.ts", "DeskLock.tsx", "desk_vault_lock_pure.ts", "DeskKeyTransfer.tsx"];
// a visible string or JSX text that contains the word Desk (comments and identifiers are not seen by a person)
const shown = (src: string) =>
  src
    .split("\n")
    .filter((l) => !/^\s*(\/\/|\*|\/\*)/.test(l))
    .flatMap((l) => [...l.matchAll(/"([^"]*)"|>([^<{]+)</g)].map((m) => m[1] ?? m[2] ?? ""))
    .filter((t) => /\bDesk\b/.test(t) && /\s/.test(t));

describe("Security Vault speaks of the Resolution Hub", () => {
  for (const f of files) {
    test(f, () => expect(shown(read(f))).toEqual([]));
  }
  test("the health box is titled for the Resolution Hub", () => {
    expect(read("DeskSecurity.tsx")).toContain("Security health of the Resolution Hub");
  });
});
