# AW-CLOSED-COUNTRIES, the hard wall of the closed countries (SIDE: AWAM, every package; order row 3c.3d-1)

His words, 1 Jan 2027: "BANNED COUNTRIES KI IPS BHI BLOCKED KERO", "IN BAANED COUNTRIES HARDEST BANNED LAGAO, IP blocking ke saath account-level country eligibility bhi implement karo", "BANNED COUNTRIES KE LIYE OLD SQL READ KERO PHIR DUNIYA KA SAB SE ADVANCE SAL LIKHO", "YEH DEEWAR ITNI HARD HO KE HACKER BHI YEH SIGNATURES TOR NAHI SAKTAY HAIN FULL MILITARY GRADE LEVEL PE KER DO YEH WASM KERNEL KO ACTIVATE KERO DUAL SINATURES HASES KE SAATH ADD KERO".

The list: Afghanistan, Israel, North Korea, Syria (banned-countries/banned.json). Palestine is not on it. "Extreme" was read as the hardest technique, not as more countries.

Technology: WebTransport primary, HTTP/3 fallback for the doors; PostgreSQL walls; Ed25519 AND ML-DSA-65; SHA-256 AND SHA-512; the browser kernel; nftables on the server.

Web search, pages read: OFAC FAQ 73; Radar on sanctions geolocation; nft-geo-filter; ipverse rir-ip; Robtex on the delegated files of the registers; Kelley Drye on the SAP settlement. Applied: address, country and address ending together and not one alone; the check at sign-up AND at each sign-in; the registers themselves as source; a record of each refusal.

| Line | What | File | In the code |
|---|---|---|---|
| CC-1 | The one list of the closed countries; every copy equals it and it can only grow | server/rust/signx_core.rs | `pub const BLOCKED_COUNTRIES: [&str; 4] = ["AF", "IL", "KP", "SY"];` |
| CC-2 | One rule for a visitor: country, clock of the device, ending of the address | server/rust/signx_core.rs | `pub fn closed_visitor(` |
| CC-3 | The database holds the same list, append-only, SHA-256 AND SHA-512 chained | docs/cursor-work/sql/E296_closed_countries_wall.sql | `closed_countries296` |
| CC-4 | A wall on every table that carries a country: no road past the door | docs/cursor-work/sql/E296_closed_countries_wall.sql | `aa_closed296` |
| CC-5 | Create your workspace asks the rule before anything is kept | server/rust/startx_glue.rs | `sc::closed_visitor(` |
| CC-6 | The payment page is refused before it is opened | server/rust/billpub_glue.rs | `closed_note("checkout"` |
| CC-7 | The sign-up asks the country and the clock; before this step it never did | server/rust/acctx_glue.rs | `closed_note("signup"` |
| CC-8 | Every sign-in road ends for an account of a closed country: password, link, social | server/rust/loginx_glue.rs | `closed_account(&uid, "signin")` |
| CC-9 | The passkey is no way around | server/rust/passkey_glue.rs | `closed_account(&m.user_id, "signin")` |
| CC-10 | A session that is already open ends at its next renewal | server/rust/loginx_glue.rs | `closed_account(uid, "refresh")` |
| CC-11 | An account that came in before stays kept, is shut and can be opened again only through the door of the database | docs/cursor-work/sql/E296_closed_countries_wall.sql | `closed_account296` |
| CC-12 | A line in the chained record for each refusal, without name or address | docs/cursor-work/sql/E296_closed_countries_wall.sql | `closed_note296` |
| CC-13 | The page gets the closed list inside the signed answer; the browser kernel checks both signatures | server/rust/startx_glue.rs | `"closed": { "countries"` |
| CC-14 | The networks of the four countries from the public registers, checked and built again each day | docs/cursor-work/server/country_wall.py | `def build(` |
| CC-15 | The network list is signed with Ed25519 AND ML-DSA-65 by the engine | server/rust/wallx_glue.rs | `pub(crate) fn sign_round(` |
| CC-16 | The wall loads a list only when both hashes and both signatures are right, checked by a second program | docs/cursor-work/server/country_wall.py | `def check(` |
| CC-17 | The wall in the kernel of the server: plan first, own address never dropped, put back when somebody takes it away, one step back | docs/cursor-work/server/country_wall.py | `def tick(` |
| CC-18 | Each signed list is one line of a chained story in the database | docs/cursor-work/sql/E296_closed_countries_wall.sql | `closed_seal296` |
| CC-19 | Both attacks, on the doors and on the wall, with a receipt that seals the files | docs/cursor-work/server/closed-attack/hack.py | `ATTACKS` |
| CC-20 | The real installer joins and builds the engine before a commit, as on his server | docs/cursor-work/server/engine-try.sh | `ENGINE TRY` |

Honest limits: a register says to whom a network was given, not where it is used, so a person with a foreign network or a VPN is caught only by country, clock, address ending or phone; other servers may still deliver mail on port 25; a person who already is root on the server can switch the wall off, the record and the mail then say so. IPv6 packets could not be sent in the sandbox, only the loaded set was compared.

State 1 Jan 2027 04:4x PKT: SQL E296 GREEN by his 04:15 paste (13 of 13, drift 0). The pages are installed. The engine did not build on his server (wallx_glue lacked the two lines the installer asks of every module), it is cured and waits for his WEB line; after it the apply line of the wall. The doors and the wall are not GREEN.
