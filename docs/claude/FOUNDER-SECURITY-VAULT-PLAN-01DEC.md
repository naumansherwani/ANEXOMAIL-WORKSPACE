# FV = FOUNDER SECURITY VAULT (moved here from the Command Center OS phase B12, his word 1 Dec 2026 00:13 PKT)
HIS WORDS: "YEH OS MAIN NAHI HONA CHAIYE THA, YEH SIRF FOUNDER KE COMMAND CENTER KE SECURITY FOLDER MAIN HONA CHAIYE THA ... SAME TO SAME FOUNDER MAIN BANA DO, SQL EDIT KER KE ... PASSKEY WAHA PE PHIR SE REGISTER KERUN GA ... SIRF MERE FINGER PRINT SE OPEN ... RECOVERY SIRF naumansherwani.founder@anexomail.com ... AWAM KO YEH FOLDER NAZAR NA AYE."

## WHAT MOVES (the sealed vault of the security@ key; same design, founder names)
| Part | In the OS (B12, to be removed) | In the founder lane (FV, to be built) |
|---|---|---|
| SQL | AD49 (vault + wraps + tickets), AD50 (passkey challenge + touch gate), AD51 (publish) in schema desk, table prefix fadm_ | ONE founder file docs/cursor-work/sql/E203_founder_security_vault.sql + CHECK_E203.sql, tables fvault_*, owner = founder_accounts, ledger = founder_audit_append (E102). No key-log write (the key log is the OS); the public certificate is exported for his hands to add. |
| Rust | server/src/vault.rs, passkey.rs doors under /desk/v1/vault/ | server/founder/src/vault.rs doors under /founder/v1/vault/, reusing founder passkey.rs verify_registration / verify_assertion, signed answers, founder session + device token |
| Kernel | kernel/src/vault.rs + wasm exports vault_* | web-wasm/src/vault.rs + the same exports, ONE founder kernel (Rule 52), pinned |
| UI | DeskVault.tsx, desk_vault.ts, desk_vault_pure.ts | founder-web/src/security/ : Security folder (locked), SecurityVault card; calls through the founder kernel RPC, zero raw fetch |
| Lock | none | the folder is LOCKED by default: opening it needs a fresh passkey touch with user verification (server decides, 5 minute window, locks at once on page hide) |

## HIS FOUR NEW ORDERS
1. Folder named Security, locked, opened only by his finger. HONEST LIMIT: WebAuthn can demand user verification (fingerprint OR the device PIN); the browser never says which, and cannot be told "fingerprint only". The lock demands userVerification=required.
2. Recovery only to naumansherwani.founder@anexomail.com. DESIGN (research: threshold / time-locked recovery used for high-value keys): the email can START a recovery, never finish it: 72 hour wait, an alert every hour to that address and to his founder inbox, one click cancels, then a NEW passkey is enrolled and a NEW vault is made; the old sealed key is never opened by email. Third passkey (offline, safe) is the 2-of-3 backup.
3. The OS (awam / companies) never shows this folder: it lives only in the founder app on the founder host; the OS gate (DESK ISOLATION) fails any vault name or code left in the Desk.
4. Hybrid advance technology = the same Rule 52 stack: ML-DSA-65+Ed25519 and ML-KEM-768+X25519 (OpenPGP v6, RFC 9580 + RFC 9980), AES-256-GCM, HKDF-SHA-256, WebAuthn PRF, RFC 9421 signed calls, WebTransport/HTTP/3.

## RESEARCH LINE (before code, his law)
WebAuthn PRF support: Android Google Password Manager and iOS 18.4+ (hybrid QR), Windows Hello only on 24H2/25H2 with the Feb 2026 update and Chrome 147+ (Corbado, Aug 2026 snapshot, directional). High-value key custody: multi-party (2-of-3) and time-locked recovery (Cypherock, ChainUp 2026 titles). The old Desk passkeys CANNOT open the new founder vault: a passkey is bound to its RP ID (admindesk.anexomail.com vs the founder host), so the founder registers fresh passkeys; the old Desk vault stays untouched until the founder vault is proven (no DROP).

## STEPS (each closes with proof, in order)
FV1 SQL E203 + CHECK (scratch PG16 twice, non-superuser) / FV2 Rust doors + cargo tests / FV3 kernel vault + wasm + pin / FV4 UI Security folder + lock at 390 / 820 / 1200 / FV5 NO DELETE (his word 1 Dec 00:22): the Desk vault code stays; the founder code is the master and the Desk copy is matched as a CARBON COPY by the copy system / FV6 his ONE founder-install + sql-run, my live Chrome, his two passkeys / FV7 recovery (time-locked) / FV8 retire the old Desk vault tables after his word.
STATE: FV1..FV8 WRITTEN AS PLAN ONLY, NOTHING BUILT YET (1 Dec 2026 00:2x PKT). Not green.

UPDATE 1 Dec 00:2x PKT: FV1 SQL E203 DONE (scratch PG16, selftest passes, CHECK_E203 10 of 10 t, run twice); FV2 Rust doors vault.rs + vault_wa.rs wired in main.rs, cargo test vault 11 passed (not installed). NEXT: FV3 kernel, FV4 UI. Endpoints are /founder/v1/vault/*.

UPDATE 1 Dec 2026 00:3x PKT (his sql-run paste): FV1 = GREEN in the database: E203 selftest ALL RULES PASSED, CHECK_E203 10 of 10 OK, E65 sweep OK. WIRED: YES / REAL: YES for the SQL only; the vault as a whole is NOT green (FV2 doors not installed, FV3 kernel, FV4 UI, FV6 live open). NEXT: FV3 kernel (custom getrandom to the host ABI), FV4 UI.

## 31 Dec 2026 00:19 PKT, his word on the dates
- "YEH FOUNDER KA KAAM MARCH MAIN LE JAO". FV-5, FV-6, FV-8 and FV-9 move from 31 December 2026 to 31 March 2027. No line leaves the list; all four stay open.
