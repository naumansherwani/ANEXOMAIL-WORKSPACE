# BL-29CC1-D4 (SIDE: ADMIN DESK) LIVE WIRE: THE STRICT DECISIONS (his 2 Dec 2026 00:52 order: decide the 3 questions BY WEB SEARCH, strict, "yeh hacker ke liye darwaza nahi ho, hacker mere tak sari life nahi pahunch sakay"). NO CODE YET. Checklist lines D4-1..D4-16 are told to the gates; their gate ids are added WITH the code (universal law).

## WEB SEARCH (2 Dec 2026, written here at once)
1. Zero standing privileges / just-in-time access (Cloud Security Alliance, 1Password, Okta, Palo Alto guides): grant a privilege only when needed and for the shortest time; time-bound grants that EXPIRE BY THEMSELVES (30 to 60 minutes for routine admin work, longer only with a written reason); approval with a reason; every privileged session logged and killable at once.
2. NIST SP 800-63-4 part B, AAL3: a hardware-bound authenticator whose private key can NOT be exported, phishing resistant (verifier impersonation resistance), replay resistant, proof of the person's intent on every (re)authentication, SYNCABLE passkeys are NOT allowed at AAL3, overall re-authentication at least every 12 hours and inactivity at most 15 minutes.
3. One-way gateways / data diodes (OPSWAT, NSA zero-trust segmentation guidance): segmentation enforced so that a compromise of one side leaves NO return path into the protected side; stolen credentials cannot send commands inward; a diode is a network design control and must be paired with detection.
4. Synthetic transactions in production (Martin Fowler, Microsoft engineering playbook): fake traffic is TAGGED (a flag, an identifiable account name) so it stays out of real analytics and real data; a dedicated, clearly named test account.

## THE THREE DECISIONS (strict)
Q1 WHO SWITCHES THE BRIDGE ON: ONLY the Desk OWNER, on the Desk, with a FRESH hardware-bound passkey touch (device-bound, never a synced passkey; hybrid Ed25519 + ML-DSA-65 touch as the Security Vault unlock) that is BOUND TO THE ACTION: what he touches is "bridge ON for N hours for key fingerprint F" (what you approve is what is signed). No agent, no script, no SQL line, no founder-side call can switch it on. The setup script only PREPARES keys; it never switches ON.
Q2 THE FIRST TEST ESCALATION: a clearly named TEST company ("TEST-" reserved prefix), never a real customer. The case is labelled test, closes by itself, and is EXCLUDED from every count, alert and analytics number (tag, as Fowler does).
Q3 AFTER ON: it does NOT stay on. ON is a LEASE (window) that closes ITSELF on the server clock: choices 15 minutes, 1 hour, 8 hours, 24 hours (the maximum), default 1 hour; renewing needs a NEW touch; OFF is one touch at any time (kill switch). While it is OFF the founder escalations are not lost: the F3 outbox keeps them and waits (no attempt is burnt) and they flow when a window opens.

## WHY A HACKER CANNOT USE IT (layers, each found in code by the gate when built)
 D4-1 The setup script never switches ON (prepares seeds, env and fingerprints only).
 D4-2 ON = owner only + fresh hardware-bound touch bound to the action (window length + key fingerprint); agents and the founder side are refused.
 D4-3 The window is a LEASE kept in SQL: the on-check compares the server clock with the lease end, so an expired window is closed even if nobody does anything (fail closed); maximum 24 hours.
 D4-4 Renewing needs a new touch; OFF is one touch; both write audit lines on the Desk.
 D4-5 The founder outbox waits while the window is closed (already built in F3, E212).
 D4-6 NETWORK PIN: the bridge door answers only requests from the configured founder address (both live on the same server); a request from any other address is dropped before any crypto (reduces the attack surface to one address).
 D4-7 DORMANCY ALERT: the first crossing after more than 24 hours of silence raises an alert to the owner (anomaly: a sleeping wire that wakes up).
 D4-8 TEST company prefix: reserved, labelled, excluded from counts and analytics, auto-closed.
 D4-9 BLAST RADIUS (tested): even with BOTH founder keys stolen an attacker can do only two things, read the closed counts and make an escalation case, 10 a minute, only inside an open window, every crossing logged on both sides; he can read no customer data, no mail, no key and write nothing else.
 D4-10 KEY REGISTRATION CEREMONY: the founder's fingerprint is shown on the founder printout AND on the Desk screen; the owner compares them and confirms before the key is registered (out of band comparison); no key is registered from a request alone.
 D4-11 KEY AGE ALERT: warn at 80 days, critical at 90 days, replace by register-new then retire-old (the owner can change the numbers).
 D4-12 ONE WAY: no Desk to founder call exists anywhere (a gate check); the founder never exposes a receiving door for the Desk; the answer carries everything.
 D4-13 Audit lines on BOTH sides for ON, OFF, renew, key register, key retire (words only).
 D4-14 LIVE PROOF, in this order: window opened by his touch, ONE TEST escalation sent, a case with its SLA appears in the Desk Cases (my live Chrome look), the window is closed, a second call is refused with the word off.
 D4-15 PANIC: the founder panic lock also closes the bridge window (proposal for him to accept).
 D4-16 The Desk's OWN use: the Bridge page (BR-1..BR-10) is the Desk's tool too (the owner and staff read the wire state, the crossing log, the intake list and the verify results); it is not only a pipe to the founder, and it adds NO new channel.

## ONE OS (his sentence: Command Center OS x Founder OS, integrated inside the founder, one Anexomail OS)
LOOK: the Founder page (F4) shows the Desk's counts, the escalation form and the live list of cases inside the Founder screen; the Desk Bridge page (D5) shows the same wire from the Desk end. So the founder lives in ONE OS.
UNDERNEATH: two separate vaults stay separate (own processes, own databases, own keys, own passkeys; Desk Isolation law). The wire between them is the signed one-way door above. One OS to look at, two vaults to break into, and the second vault is behind a lease that is closed most of the time.

## ORDER (unchanged): D4 live wire -> D5 Desk Bridge page -> F4 founder Bridge page (his demo first).
