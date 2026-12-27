# K11.4 WIMSE MESH: OUR OWN PROGRAMS PROVE WHO THEY ARE (SIDE: AWAM, every package; phase P7 K11.4; gate ids BL-AWAM-W4-n)

His words (verbatim):
- 28 Dec 2026 00:17 PKT: "AB NEXT PHASE 3b.4 K11.4: WIMSE Agla YEH PHASE KO HIGH LEVEL PE KERO SQL LIKHO 1000+LINES OLD SQL SE CONNECT KERO DUNIYA KA SAB SE ADVANCE WIMSE STACK LIKHO AJJ KI WEB SEARCH KERO 20 WEBSITES UN SE INSPIRATION PONTS LO GATES KO DO AUR ONE GO MAIN YEHLIKHO CODES"; "YEH SERVER PE WEB INTALLL BHUT TIME LETA HAI YEH BHI FIX KERO."
- 00:31: "DUNIYA KA ADVANCE CODES LIKHO JAHAN PE AUDIT KI ZARUART HAI GATES KO BOLO AUTO AUDIT KERO JITNE BHI LOOPHOLE HAI UN KO ROOT SE BANDH KERO AUTOFIX KA QANOON FOLLOW KERO"
- 00:39: "REPO AUDIT KERO GATES KO BOLO YEH QANOON HAI KOI BHI LOOPHOLE MILE SEEDHA AUTOFIX KERO"
- 00:49: "HACKER WALAY HARDEST DUNYA KE HAMLE KERO"
- 00:51: "FINAL COMMIT SE PEHLE LOOPHOLES FINAL TIME DEKHO ROOT SE FIX KERO KE AINDA KABHI LOOPHOLE NAHI AYE"
- 01:01: "REPO MAIN ROOT SE HAMESHA KE LIYE LOOPHOLE FIX KERO AUR PURA PHASE COMPLETE KERO"
- 01:08: "MULTIPLE ATTACKS KI MUJHE REPORT DO RASSED MAIN. SABOOT KE TAUR MAIN LAPTOP MAIN SAVE AND DOWNLOAD KERUN GA"

## Lines
| No. | What | Where in code |
|---|---|---|
| W4-1 | Workload identifier rule of our trust domain (std only, both programs) | server/rust/wimse2_core.rs |
| W4-2 | RFC 9421 covered list of draft-ietf-wimse-http-signature-09, found by tag, no keyid or alg | server/rust/wimse2_core.rs |
| W4-3 | Two request signatures, Ed25519 AND ML-DSA-65, both demanded | server/rust/wimse2_http.rs |
| W4-4 | Content-Digest sha-512 over the body | server/rust/wimse2_http.rs |
| W4-5 | Identity door wimse.wit: the witness proves itself with its registered cosign keys, with a brake | server/rust/wimse2_glue.rs |
| W4-6 | Middleware over the six witness doors: registry record, one-time nonce, signed answer bound to the request | server/rust/wimse2_glue.rs |
| W4-7 | Ratchet at the login: after the move the shared token never opens a door | server/rust/orghead_glue.rs |
| W4-8 | Witness side: own key pair, pinned engine keys (pinned after verification), no way back to the token | server/org-witness/src/main.rs |
| W4-9 | SQL E286: workloads, keys, identities, withdrawals, nonces, chained proof record, walls, guard, selftest | docs/cursor-work/sql/E286_wimse_workload_mesh.sql |
| W4-10 | Auto audit: database health answer and the engine loop that logs every finding | server/rust/wimse2_glue.rs |
| W4-11 | The shared token is retired in E225 at the moment of the move | docs/cursor-work/sql/E286_wimse_workload_mesh.sql |
| W4-12 | Repo audit fix: the E270 and E284 DDL guards no longer block unrelated installs on a data fact | docs/cursor-work/sql/E286_wimse_workload_mesh.sql |
| W4-13 | Engine install joins the mesh and the audit loop | docs/cursor-work/server/rust-engine-install.sh |
| W4-14 | Faster WEB install: unit tests cached and parallel, incremental build, time line in the summary | docs/cursor-work/server/rust-engine-install.sh |
| W4-15 | The attack run (34 attacks on the real programs), kept in the repo | docs/cursor-work/server/wimse-attack/run.sh |
| W4-16 | Gate law WIMSE MESH LAW: no commit of a changed mesh file without a clean attack run | docs/cursor-work/server/rules-gate.py |

## Honest limits
- The checkout call to the Polar engine stays observe (his Polar NO TOUCH word); the footer measure wimse stays 1 until his word.
- The issuer key sits in the same root-only folder as the engine keys; a separate issuer program is later work.
- The attack run is our own test in a sandbox, not an outside penetration test.
- If the engine key folder is ever lost, a witness refuses the new keys until a person removes its wimse-pin.json.

## Web search, 28 Dec 2026 (11 searches, 20 pages read)
1 datatracker.ietf.org draft-ietf-wimse-workload-creds-03; 2 datatracker.ietf.org draft-ietf-wimse-http-signature; 3 ietf.org draft-ietf-wimse-workload-identity-practices-06; 4 ietf.org draft-ietf-oauth-transaction-tokens-11; 5 ietf.org draft-ietf-wimse-arch-08; 6 datatracker.ietf.org draft-ietf-wimse-identifier-04; 7 ietf.org draft-uppalapati-wimse-pq-agent-identity-00; 8 ietf.org draft-ietf-wimse-wpt-02; 9 cloudsecurityalliance.org on building SPIFFE right; 10 csrc.nist.gov SP 800-207A; 11 rfc-editor.org RFC 9421; 12 rfc-editor.org RFC 9530; 13 hashicorp.com workload identity with Vault and SPIFFE; 14 goteleport.com SPIFFE workload identity; 15 datatracker.ietf.org draft-reddy-pquip-pqc-signature-migration; 16 paloaltonetworks.com what is SPIFFE; 17 arxiv.org 2504.14760 secrets to SPIFFE; 18 datatracker.ietf.org draft-nandakumar-wimse-wpt-message-binding-00; 19 aws.amazon.com IAM Roles Anywhere ML-DSA; 20 scworld.com SPIFFE and SPIRE.

## Applied at once
Draft-09 covered list and tag; find by tag and refuse two; nonce 144 bits, claimed once; body hash inside the signature; signed answers with the request nonce; identity 1 hour, renewed early; algorithm list is our policy; the post-quantum signature must verify; old secrets retired at the move; quiet failures named by the auto audit.

## His words after the first install (verbatim)
- 01:43 PKT: "MADARCHOD MAINAY BOLA THA MERI HAAN HAI YEH BHO JODO ABHI KE ABHI" (the checkout call joins); "YEH P11 KE PHASE MAIN LIKH DO DETAIL KE YEH ANA HAI AUR JODAY GA"; "EK EK LINE READ KEROJAHAN PE MASLA JO AUTOFIX KERO"
- 01:50: "POLAR KA KAAM RECENTLY COMPLETE GREEN KIYA THA USE KO SIRF WIMSE SE CONNECT KERNA HAI BAKI SAB INTACT RAHAY GA AUR SIRF LOOPHOLE DEKHNA HAI"
- 02:00: a version flag for the draft becoming an RFC; "JAB BHI AYE GA NAYA KUCH BHI REPO MAIN LIKHO HUM USI WAQAT FIX AUR UPDATE KARAY GAY"

## Lines added
| No. | What | Where in code |
|---|---|---|
| W4-17 | Identity door refuses any call that came through a proxy (found live in his browser) | server/rust/wimse2_glue.rs |
| W4-18 | The checkout call signs with the mesh, two signatures, and is probed every minute | server/rust/billx_glue.rs |
| W4-19 | The checkout engine checks two signatures, pinned post-quantum key, enforce by default | server/rust/polar-payment/meshcheck.rs |
| W4-20 | Safe install: preflight, proof, old program back when no proof comes | docs/cursor-work/server/polar-engine-install.sh |
| W4-21 | Wire profile flag x-wimse-profile (wimse-draft-09) on every call and answer | server/rust/wimse2_core.rs |
| W4-22 | Technology watch follows the IETF WIMSE signature draft and mails security@ | server/rust/techwatch_core.rs |
