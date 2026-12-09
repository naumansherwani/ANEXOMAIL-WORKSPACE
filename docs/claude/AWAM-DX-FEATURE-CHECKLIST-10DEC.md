# AWAM PHASE DX = DELETE AND EXPORT (proposed name, only he names phases). Checklist written BEFORE code. 10 Dec 2026 00:3x PKT.

SIDE: AWAM (common ground of Basic, Business, Business Pro; Premium and MAX inherit it). Hub paired half = Part HX below (his word 10 Dec 00:21: "U13 awam ke Export/Delete phase ke saath jura hai ... YEH SHURU KERO"). Founder, awam and Hub code and keys are never mixed; each side has its own doors, keys, tables and gates.
STATE: web search done, checklist written, demo shown. NO SITE CODE. Awam files are inherited by copy under the awam migration phase; nothing under lovable-gold/ is edited. The code starts only on his word "code kero" (UI law).
DEFAULTS CHOSEN SO HE IS NOT ASKED AGAIN (change only by his word): the 7 day waiting period that the page already promises stays; Gmail/Outlook move-in is a LATER phase (file upload first, no third-party vendor; OAuth only on his word).

## FOUND IN CODE FIRST (stays INTACT, DX only adds)
- Account page (src/routes/app.account.tsx): "Delete account" section with a typed-email confirm, blockers list, a 7 day wait and "Cancel deletion"; "Export my data" button (data-testid export-my-data).
- E24 (SQL account_deletion_*, Rust /rpc/account.delete.state, .request, .cancel): request and cancel only. account_purge has NO role that may run it; the founder runs it by hand in the SQL Editor (default dry-run).
- E44 + export_core.rs + export_glue.rs: single-use 10 minute ticket (only SHA-256 stored), streaming ZIP, mbox RFC 4155, CSV RFC 4180, vCard RFC 6350, iCalendar RFC 5545; a blocked account gets a 72 hour export window.
- E35 move-in (IMAP plus app password), contacts CSV/vCard import, calendar .ics import: not touched by DX.
THE GAP (read in code, not guessed): the page says "After that it cannot be undone", but nothing runs the purge by itself. A user who presses Delete is waiting for a person.

## WEB SEARCH 10 Dec 2026 (facts read from pages; nothing taken from a page I could not read)
- UK ICO, right to erasure: answer without undue delay and within one month (extendable by two months if complex, told in month one); backups must be put "beyond use" and stay only until overwritten; be clear with people what happens to backups; tell recipients of the data where possible.
- UK ICO, right to data portability: structured, commonly used, machine-readable (CSV, XML, JSON); free of charge; covers data the person provided and observed from their activity, not derived data unless asked; send it securely; warn that the place they store it may be less safe.
- Google retention page: removed from view at once; storage deletion generally about 2 months including up to a month of recovery; encrypted backups up to 6 months. (This is what a very large service says; Anexomail states its OWN real numbers.)
- Proton delete-account page: deletion is irreversible, the page names no waiting period and does not require an export first, and the username is never recycled.
- China PIPL Article 47: delete when the purpose is met, the service stops or consent is withdrawn; if deletion is technically hard, stop all processing except storage and necessary security.
- NOT READ: Japan, Korea and Taiwan pages came back as law summaries or PDFs I did not open; nothing from them is used.

## PART DX (awam), lines DX-1..16 (gate ids reserved when the code is written: BL-AWAM-DX-1..16)
| # | Feature (plain words) | Advance technology (Rule 52, where it runs) |
|---|---|---|
| DX-1 | The purge really runs by itself after the wait: one worker, one account at a time, the same blockers and the same transaction as E24 | Tokio worker (JoinSet, CancellationToken), leader chosen by a PostgreSQL advisory lock, account_purge still callable by no person |
| DX-2 | A signed "deleted" receipt (address as hash only), sent to the recovery address the user saved | Ed25519 AND ML-DSA-65 signatures, SHA-256 chain, RFC 9162 Merkle head, Rust WASM kernel check |
| DX-3 | The page says in words what happens to backups: removed from live storage at once, backups put beyond use and gone after N days | N is read from the REAL backup job on the Hetzner Storage Box before any word is written (OPEN: not read yet, no number invented) |
| DX-4 | "Export first" button inside the Delete section, and the days left shown with a reminder | existing E44 ticket, no new door |
| DX-5 | A manifest inside every export ZIP: SHA-256 of each file and one signature over the list | Ed25519 AND ML-DSA-65, RFC 9530 Content-Digest style digests |
| DX-6 | "Check my export file": the browser proves, offline, that the file was not changed (Proven or Not proven) | Rust WASM kernel in the browser, nothing uploaded |
| DX-7 | Export history for the user: when, size, fingerprint | append-only chained table, forced RLS, own-rows only |
| DX-8 | A JSON copy of the account data inside the ZIP, beside mbox, CSV, vCard and iCalendar | open machine-readable format (UK ICO wording) |
| DX-9 | One plain paragraph: what an export covers (what you gave us and what you did), what it does not (other people's data, derived scores) | words only, tested against the demo |
| DX-10 | Time promise in words: "large mailboxes take longer" (already in the page today); a deletion request is finished within one month at the latest; export is always free | words only; the one month line follows the UK ICO |
| DX-11 | A passkey touch before Export and before Delete (awam is passkey only, no 2FA) | existing WebAuthn step-up, no new secret |
| DX-12 | Plain words about the name: the address is kept reserved after deletion and nobody else gets it | existing reserved_handles (E24) |
| DX-13 | Plain list of what stays after deletion: billing receipts with the person removed, and the signed ledgers | existing E24 anonymised rows, said honestly |
| DX-14 | One sentence for people in the UK, EU, Switzerland and China: when removing a copy from a backup is technically hard it is put beyond use and not read | words only |
| DX-15 | No export or delete request is answered with anything that leaks that an address exists | closed answers, constant-time style refusals |
| DX-16 | Every number on this screen comes from the real records; a new account with no history shows an empty state, never a sample | no mock data law |

## PART HX (Hub, the paired half; built as the paired phase, own doors and keys, counts only)
| # | Feature | Advance technology |
|---|---|---|
| HX-1 | U13 Export of the Hub (lines U13-7..16 in the D5C checklist) wakes together with DX | as written there |
| HX-2 | The planned Hub sidebar item "Data requests" shows only counts: open delete requests, open export requests, oldest age against the one month clock | counts through the existing Control Plane (signed one way doors, AD22/AD24 pattern), no rows, no personal data |
| HX-3 | The Hub's own signed export of that request log (evidence pack) | RFC 9162 Merkle head, Ed25519 AND ML-DSA-65 |
| HX-4 | The Hub never reads account content and never calls the awam; the awam never calls the Hub | separate doors, keys, tables and gates (DESK ISOLATION LAW) |

## HONEST LIMITS (written now)
1. The number of days backups live is NOT known yet; DX-3 cannot be written until it is read from the real backup job.
2. The recovery address for the receipt exists only if the user saved one; with none, the receipt is shown on screen at the end of the wait and kept in the export history.
3. The export "ZIP under 4 GB" limit of export_core.rs stays.
4. Gmail and Outlook move-in is not part of DX.

## ADDED BY HIS WORD 10 Dec 2026 00:24 PKT: THE FACILITATOR DESIGN (U13 reopened, directly connected to the awam)
His words: "ABHI U 13 REOPEN KIYA HAI, PHASE YEH AWAM SE DIRECTLY CONNECTED HAI. YEH AISE DESIGN KERNA HAI KE AWAM EK BUTTON SE SAB EXPORT HOJAYE AUR HUMRAY STORAGE BOX MAIN AWAM KA AA JAYE. SOFTWARE KA ROLE HAI KE YEH FACILITATE KA ROLE PLAY KARAY."
PRINCIPLE: the software CARRIES the user's data, it never reads, keeps or sells it. The user starts everything from their own account with one button; the data goes straight between the user and their own private folder on the Hetzner Storage Box (allowed vendor); the Hub only sees counts and signed records, never content.
| # | Feature | Advance technology |
|---|---|---|
| DX-17 | ONE button "Export everything" builds the whole package (mail, contacts, calendar, account JSON, manifest) in the user's private folder on the Storage Box; the user downloads it from there with a one-time link | Rust Tokio worker, existing E44 ticket idea (hash only in the database), opaque folder id, single-use link |
| DX-18 | The package is sealed so only the one-time link opens it; the software never reads the content | AES-256-GCM per chunk sealed by the kernel (stream@1 idea of the founder mailbox plan), ML-KEM key wrap where the kernel allows |
| DX-19 | The folder is removed after the download or after N days, and a signed record says so | Tokio timer worker (advisory lock leader), receipt as DX-2; N decided with the real storage rule |
| DX-20 | ONE button "Bring my data in": the user picks the export file they made at Google or Microsoft; it goes in chunks straight into their private folder, then a worker puts mail, contacts and calendar into their Anexomail space and deletes the source file with a signed receipt | WebTransport chunk upload, resumable, Rust worker, E35 walled garden rules (dedupe, SHA-256 chain, no password anywhere) |
| DX-21 | Honest limit written on the screen: Google and Microsoft each have their own export button; the user presses that first. Anexomail does not log in to Gmail or Outlook (no OAuth, no third-party vendor) unless he says so | words only |
| DX-22 | Supported today in the plan: Google Takeout (mbox, vCard, iCalendar). Outlook .pst files are checked next (OPEN research: a safe Rust reader is not chosen yet, nothing is promised) | research first, no promise |
| DX-23 | Hub side (HX): the Hub sees only counts and signed evidence of requests, never the folder, never the content | counts through the Control Plane, own keys, no mixing |
