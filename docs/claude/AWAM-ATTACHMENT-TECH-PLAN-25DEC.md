# AWAM ATTACHMENT TECHNOLOGY: ONE ROAD FOR THE WHOLE WEBSITE (25 Dec 2026 05:4x PKT, PLAN FOR HIS DISCUSSION, NO CODE YET)

His words: 05:19 "EMAIL ATTACHMENT WEBTRANSPORT, TOKIO, AXUM, RUST, HASHES AUR JITNE BHI WEBSEARCH MAIN THAY SAB WOH USE PE EMAIL ATTACHMENT HOGA";
05:33 "MAIL ATTCHMENT KI TECHNOLOGY MERE SE DISCUSS KERO YEH SAB SE IMPOTANT HAI, FOUNDER KI BAAT HUHI THI BAAD MAIN HUMNE IS KO AUR BHI ADVANCE BANYA THA.
YEH PURI WEBSITE KE LIYE FEATURE HAIN." Side: AWAM, every package. Phase K11.1 (S2). Road: WebTransport primary, HTTP/3 fallback; engine Rust + Tokio + Axum.

## Where it came from (all in the repo)
1. Founder plan 12 Nov (FOUNDER-MAILBOX-PLAN-12NOV.md): Tokio + Rust + WebTransport, one stream per chunk, up to 8 parallel, resumable, HTTP/3 fallback,
   AES-256-GCM per chunk, Storage Box holds only ciphertext, ClamAV on every file.
2. Made more advanced 23 Dec (AWAM-MAX-MAILBOX-FEATURE-CHECKLIST-23DEC.md MBX-C27..C54, SQL E265, GREEN): parts over /wt/upload (8 MiB, 4 parallel),
   each part SHA-256 AND SHA-512, RFC 9162 Merkle root of the parts, company chain, signed heads only grow (Ed25519 AND ML-DSA-65), receipt with
   inclusion proof, the engine and the browser kernel both recompute the root, the browser checks both head signatures. Business and above only; upload only.

## What is missing today (counted by the gate FOOTER TRUTH, http_only_file_roads = 3)
- Download of a mail attachment: plain HTTP/3 GET, no WebTransport, no per-part proof to the browser.
- Single upload (Basic, Pro and every small file): XHR over HTTP/3.
- Appeal evidence upload: XHR over HTTP/3.
- At rest: files on the Storage Box are NOT encrypted per file (the founder plan's AES-256-GCM was never brought to awam).

## The one road (proposal, every package, mail + appeal evidence; ANEXOChat files join in P11 by his word)
| No. | Part | Technology | Source |
|---|---|---|---|
| A1 | Every upload, every size, every package | the E265 parts road: /wt/upload, one QUIC stream per part, 4 to 8 parallel, resume from the parts already stored; HTTP/3 parts road only when WebTransport does not open | E265, founder plan |
| A2 | Proof of every part | SHA-256 AND SHA-512 per part, RFC 9162 root, head signed Ed25519 AND ML-DSA-65, receipt with inclusion proof | E265 |
| A3 | Download | new door /wt/attachdown: the engine sends each part on its own stream with its RFC 9162 inclusion proof against the SIGNED root of the upload; the browser kernel checks every part BEFORE it keeps it (verified streaming); a changed part is refused at once | Bao verified streaming (rikettsie.github.io/posts/bao-verified-streaming), RFC 9162 |
| A4 | Resume and ranges on download | the browser keeps a bitmap of verified parts and asks only the missing ones; a range is proven alone | Bao slices; RFC 9110 ranges on the fallback |
| A5 | Fallback | HTTP/3 GET with ranges, the same per-part proof in a header; never plain trust | draft-ietf-httpbis-resumable-upload-16 says ranges cover downloads |
| A6 | At rest | each part sealed AES-256-GCM with its own nonce, a per-file key wrapped by the vault key; the Storage Box holds only ciphertext; ClamAV scans the plain bytes in the engine before sealing | founder plan 12 Nov |
| A7 | Safe opening | html, svg, xml, js, wasm served only as a download, CSP sandbox, nosniff, RFC 6266 file name | P7.1 filex_core.rs served_type |
| A8 | Record | every upload and every download a line on the company chain (who, when, which file hash, outcome), failures too; no file name or address in the line | OWASP Logging (Rule 52 L) |
| A9 | Package limits | size per package stays as the E201 package facts (25, 35, 45, 60, 100 MB); the road is the same for all | his table |

## Open questions for him
1. A6 (at-rest encryption) is new work and touches attach_glue.rs (CORE FREEZE): with or after K11.1?
2. Old files already on the Storage Box: seal them in a background pass, or only new files?
3. A8 download record: every package, or Business and above (Basic and Pro a count only)?
4. mail-attachments.ts and attach_glue.rs need his unfreeze line for this step.
