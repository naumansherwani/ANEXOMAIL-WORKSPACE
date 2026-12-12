
# ORG-S3: THE V4 DEMO, PIECE BY PIECE, AGAINST THE REAL CODE (12 Dec 2026 PKT, his 20:49 order: take the v4 demo codes out, match them with the real code, write what does not match, then match again)

Demo (never edited): docs/claude/anexomail-command-center/admin-desk/demo/AWAM-ORG-S3-DEMO-V4-PRESERVE-12DEC.html. Order of work stays one by one: B-lines first (Business Pro and above), then P-lines (Premium and Max), then ORG-S4 (Hub, its own phase). Package restrictions are applied last (P10).

| Demo piece | Line | In real code | State |
|---|---|---|---|
| Audit ledger title, caption, Verify chain, Chain intact note | original | LedgerPanel.tsx | in code (original) |
| Entries: search with the / key, from and to day | ORG-137 | LedgerPanel.tsx, org-ledger-pure.ts | IN CODE, seen live 12 Dec 20:3x |
| Kind chips (Member revokes ... Staff access) and the Result filter | ORG-137 | LedgerPanel.tsx, same closed list as SQL E231 | IN CODE, seen live |
| Success or Refused chip on every line, address on the line | ORG-137 | LedgerPanel.tsx (refused line written by E231) | IN CODE (the Refused line itself needs a real refused revoke) |
| Details: address, line id, Copy line id, hashes | ORG-137 | LedgerLineDetails.tsx | IN CODE 12 Dec 21:xx, NOT INSTALLED. The demo's "person id" and "trace id" are NOT in the chain, so they are not shown and nothing is invented; the person is the actor on the line |
| Export panel: CSV and JSON, Make the file, Export ready, expiry, ledger line, Download again | ORG-136, 148, 149, 150 | LedgerExport.tsx, orgx_glue.rs, E231 | IN CODE, panel seen live; the door answered 500 (see below) |
| Export: Evidence pack, password, repeat every week or month | ORG-143, 144 | none | NOT IN CODE (P-lines, next) |
| Auditor view select | ORG-145 | none | NOT IN CODE (P-line) |
| Signed head panel (empty, signed and witnessed, late, check failed), five steps, witnesses, key fingerprints | ORG-138, 141, 142 | none (the database and the signer exist; the screen and the browser check do not) | NOT IN CODE (P-lines) |
| Since your last visit | ORG-140 | none (the consistency proof door org.chainProof exists) | NOT IN CODE (P-line) |
| Receipt button and receipt viewer | ORG-139 | none (door org.chainProof exists) | NOT IN CODE (P-line) |
| Security: break-glass list with End access now and the in-page confirm | ORG-133 | EndAccess.tsx | IN CODE, NOT seen live (no live grant; I make no write to his account) |
| Security: Risk scan, Run scan now, the plain answers | ORG-152 | RiskScan.tsx | IN CODE 12 Dec 21:xx (it was in the demo and NOT in the real page until now), NOT INSTALLED |
| Security: Anexomail staff access list | ORG-135 | StaffAccess.tsx | IN CODE, seen live (empty state) |
| Security: staff request with Approve and Deny, the Hub door | ORG-147 | none | ORG-S4, its own phase (Hub lane) |
| Members: Who was who | ORG-134 | WhoWasWho.tsx | IN CODE, seen live. Shows since when, not who set the role: E232 (planned) adds the person who made the change |
| Checker page tab | ORG-146 | none | NOT IN CODE (P-line) |
| All wording: the four answers (Done, Check failed, Result unknown, No permission) | all | org-ledger-pure.ts words, EndAccess.tsx, RiskScan.tsx | IN CODE for the B-lines |
| Package tables and the research notes | demo only | docs | not product, never built |

SMALL FIX FROM HIS LIVE LOOK: the search box, the two day boxes and the CSV and JSON buttons measured 22 px high on a computer (the 44 px rule of ax-tap applies on touch only); they now carry min-h-9 (36 px) on every device.

## THE EXPORT 500 (12 Dec 20:4x, his paste of org-export-look.sh)
SQL side is fine: E231 is installed, the door answers a made-up id with forbidden. The first look script could not tell whether the Rust engine that runs on his server contains the new doors (it compared the Rust marker the wrong way: pull.sh keeps a sha1 over the Rust tree AND the installer and two helpers). The script now works the marker out the same way, looks inside the installed engine file for the text org_export_make231, and asks the engine for org.export.make and org.staffAccess without a sign-in (a door the engine owns answers 401). Until his paste of that, the cause of the 500 is NOT decided.
