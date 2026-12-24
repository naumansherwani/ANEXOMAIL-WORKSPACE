# P10-BL-AWAM-MAIL-TRUST feature checklist (24 Dec 2026)

SIDE: AWAM, every package (each by his table). Phase P10. His 24 Dec 2026 words:
- 07:39: "MERE FOOTER PE JAO JO BHI VAADA HAI WOH PURA HOGA AB ONE GO MAIN KAAM HOGA"; DBSC: "ENFORCE IT NOW ... CHAIRMAN ORDER"; PostgreSQL 16: "SABIT KERO JAISE BHI KERNA HAI"; colleague list: "BUS YEH LAST KAAM HAI YEH KERO".
- 07:45: "MTA _STS SAB KO MILE BUSINESS PRO KO AUR IS SE UPER WALON KO MILE GA Mail trust MTA-STS · DANE · DMARC (RFC 9989)".
- 07:50 / 07:52: "E273 ... DUNIYA KA SAB SE ADVANCE SQL ... MILITARY GRADE ... WEB SEARCH KERO ... 1000LINES + ... HYBIRD ... KIS PACKAGE KO MILNA HAI STRICTLY LIKHO ... DATA BASE MAIN".
- 08:05: "FOOTER MAIN AWAM KA VAADA KHUDA KE BAAD SAB SE ZEDIA IMPORTANT HAI ... PRICING PAGE BHI MATIRIX BY PLAN KO UPDATE KERO PACKAGE BY PACKAGE".

His package table (strict, as data in mail_trust_packages273):

| Package | MTA-STS | DANE |
|---|---|---|
| Basic, Pro | Included | — |
| Business | Included | — |
| Business Pro | Included | Automatic key rollover (his 08:17 word) |
| Business Premium, Business Max | Included | Automatic key rollover |
| Mail lock (OpenPGP PQC compose button) | Premium and Max only | |

Web search (24 Dec 2026, honest count: 2 searches, 3 pages read): RFC 8461 (MTA-STS: policy at https://mta-sts.<domain>/.well-known/mta-sts.txt, text/plain, 200 only, no redirect, version first, mode enforce|testing|none, max_age at most 31557600, mx patterns with a whole left label wildcard only, TXT _mta-sts "v=STSv1; id=" 1 to 32 alphanumerics, CRLF lines), RFC 8460 (TLS reporting: _smtp._tls "v=TLSRPTv1; rua=", 11 result types), RFC 7671 (DANE operations: 8.1 publish the next key at least two TTLs before it is used, then remove the old one; 5.1 recommends "3 1 1").

Rule 52 technology: the policy heads are signed with Ed25519 AND ML-DSA-65 (the answer keys), RFC 9162 receipts, SHA-256 AND SHA-512 chains, forced row level security, ENABLE ALWAYS walls, a DDL guard; the engine part is Rust and Tokio (one loop for the head signer, the mail server key reader and the DANE look), the doors travel the signed mail. area checked by the Rust WASM kernel.

Files of this phase: E273_mail_trust_mta_sts_dane.sql, CHECK_E273.sql, mtasts_core.rs, mtasts_glue.rs, dbscx_core.rs, dbscx_glue.rs, loginx_glue.rs, wkd_glue.rs, mail-trust-look.sh, dbsc-mode.sh, plans.tsx, colleague-list-pure.ts, ColleagueList.tsx.

P10-1 E273_mail_trust_mta_sts_dane.sql holds his package table as data (mail_trust_packages273), changed only through one door with a ledger line, walled, never mixed (BL-AWAM-AUTH-579).
P10-2 CHECK_E273 of 33 rows: walls, chain, drift EMPTY, property, audit, matrix equals his word, no client right, DDL guard, PostgreSQL 16 version, install line (BL-AWAM-AUTH-580).
P10-3 mtasts_core.rs reads a policy strictly (RFC 8461: CRLF, version first, four keys, mx patterns, max_age bound) (BL-AWAM-AUTH-581).
P10-4 mtasts_glue.rs serves /.well-known/mta-sts.txt by the Host mta-sts.<domain>, only for a verified company domain whose package includes it, text/plain, no redirect (BL-AWAM-AUTH-582).
P10-5 The policy head is signed with Ed25519 AND ML-DSA-65 only when the database head text equals the engine's (BL-AWAM-AUTH-583).
P10-6 The mail server key is read (TLSA 3 1 1) and the DANE look runs through the server's own resolver with the DNSSEC bit; DANE rollover guard in SQL (RFC 7671 8.1) (BL-AWAM-AUTH-584).
P10-7 The engine's one tls-ask address also answers for mta-sts.<domain> through mail_trust_domain_ok273 (BL-AWAM-AUTH-585).
P10-8 The mtasts module is installed with the engine and probed after install; it needs wkd and ansign (BL-AWAM-AUTH-586).
P10-9 DBSC enforce: a sign-in bound in Chrome renews only from that device; old sessions are protected by the arming rule; the browser sends the bound cookie only to auth.refresh (BL-AWAM-AUTH-587).
P10-10 Caddy handle for mta-sts.<domain> in plan mode first, applied only on his word (in code: docs/cursor-work/server/caddy-mtasts.sh, after his fresh ss paste of 24 Dec 2026 08:34, SERVER-FIRST receipt 86; no port, no listener). Gate id BL-AWAM-AUTH-588.
P10-11 Read-only proof: PostgreSQL version, the package matrix, DNS, DNSSEC, TLSA against the live key, the policy file (BL-AWAM-AUTH-589).
P10-12 Pricing page Feature Matrix by Plan: MTA-STS, DANE and DBSC rows package by package, Coming soon until seen live (BL-AWAM-AUTH-590).
P10-13 Colleague list on the Members page: every active colleague with the kernel-checked photo and the designation, every package (BL-AWAM-AUTH-591).
P10-14 Repo law: the awam footer promise is the most important thing after God; every line with its state and proof (BL-AWAM-AUTH-592).
| P10-15 | DANE parked for every package by his 24 Dec 2026 09:30 final word (never part of Anexomail until his own Swiss server): docs/cursor-work/sql/E274_dane_parked_every_package.sql + CHECK_E274.sql; footer, sign-in panel and pricing row removed | in code |
| P10-16 | Caddy MTA-STS handle: host line removed (Caddy's wildcard is one label), applied handle repaired by caddy-mtasts.sh | in code |
