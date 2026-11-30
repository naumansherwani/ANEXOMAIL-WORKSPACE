# FV-14 vault recovery: research list and plan (his order, 1 Dec 2026)
His order: recovery with a 72 hour time lock, hourly alerts, one-click cancel, never opens the vault.

## Research (web, 1 Dec 2026)
- Bitkey "Delay and Notify" recovery (page READ): a mandatory delay that must run its full course; critical alerts in the app and on every enabled channel; the owner cancels at once if it is not theirs; recovery makes NEW keys and never opens or moves the old secret by itself. This is the model.
- Google "recovery delay", Bitwarden "account recovery delay and in-app notification", Turnkey "enforcement and recovery", Twilio MFA recovery practices (search TITLES only, not read in full).
- NIST SP 800-63B-4 account recovery: notify the subscriber on every recovery attempt (read earlier for the Desk work); WebAuthn Level 3: a credential never leaves its authenticator, so a lost passkey cannot be copied back.
- PostgreSQL 16: forced row level security, SECURITY DEFINER with a pinned search_path, forward-only state with triggers, hash chain.

## What a passkey vault can and cannot recover (decision)
- The vault key is wrapped once per passkey (E203 fvault_wrap, any ONE passkey opens it). If EVERY passkey is lost, the key can NOT come back: not by email, not by time, not by us. Said plainly on the card.
- Recovery therefore does one thing: after 72 hours it retires the old vault passkeys (E203 only lets a NEW passkey register when no active one exists), so the founder can register new passkeys and make a NEW key. The old sealed key stays in the ledger, unreadable. Recovery never opens, reads or changes a vault, a wrap or a ciphertext (the E207 selftest proves it).
- Third passkey (the safe): the seal already accepts 3 or more passkeys (E203 allows 8). Adding it needs a re-seal with the folder open; that is the "third passkey" step after his first passkeys exist (order step 2).

## Build
1. SQL E207 + CHECK_E207: fvault_recovery (72 h constraint, hash chain, forward-only guard, forced RLS), doors start / cancel / state / complete / tick / audit, selftest, 4 phone alert kinds on the E140 push queue.
2. Rust: four signed doors /founder/v1/vault/recovery-* (RFC 9421 hmac-sha512 shield from FV-15), closed-word answers; the push sender calls fvault_recovery_tick every pass (hourly alert, ready alert); payload texts for vr_*.
3. Browser: FounderRecovery card (Lost keys: recovery) in the Security folder, two taps for start and finish.
RULE 52 COMBO: S=RFC 9421 + RFC 9530 + WIMSE draft (the doors), M=N/A, L=closed words, counts and ids only in the audit ledger.
