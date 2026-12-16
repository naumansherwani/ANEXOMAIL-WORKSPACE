
# DNS providers registry, checklist (16 Dec 2026)

SIDE: AWAM. Phase: P9 AW-ONB > AW-DOMAIN-SETUP (S1) > step AW-DNS-PROVIDERS (the Domains page step 2, add the records at your DNS provider). No new number. For EVERY package (his word: mandatory for all packages).

His word, 16 Dec 2026 21:54 PKT: yeh ek SQL add kerna hai ke jab bhi DNS in registered companies se hoga, agar user ke pass in main se nahi toh woh manually karay ga; old SQL read kero, old SQL ka refrence do; 900+ lines; Rule 52; web search se bhi lo; gates ko list do; yeh list sab packages ke liye mandatory hain. 22:04: SQL E247 duniya ka advance level, web search se jo mila woh sab SQL ke andar.

SQL: docs/cursor-work/sql/E247_dns_provider_registry.sql (905 lines) + CHECK_E247.sql (16 rows). Old SQL read and named in the file: E15, E225, E228, E230, E240, E243, E244, E246.

| Line | What | Gate id | State |
|---|---|---|---|
| DNS-1 | The registry table with his columns (slug, display_name, ns_patterns, login_url, is_active) plus kind, home_domains, evidence, row hashes | BL-AWAM-DNS-1 | in code |
| DNS-2 | Pattern rule: never too broad (*.com, *.*.com, *.co.uk refused) | BL-AWAM-DNS-2 | in code |
| DNS-3 | Nameserver names compared lower case, no root dot (RFC 4343) | BL-AWAM-DNS-3 | in code |
| DNS-4 | Login link strictly HTTPS on the provider's own domain (no user part, port, query, fragment) | BL-AWAM-DNS-4 | in code |
| DNS-5 | Banned vendor refused by the SHA-256 of each word; the name is never in a file | BL-AWAM-DNS-5 | in code |
| DNS-6 | Wall: rows written only through the door, never deleted, slug never changes, hashes are the database's own (P0E47) | BL-AWAM-DNS-6 | in code |
| DNS-7 | Door: dry run by default, refusals as data, one E225 ledger line per real change with SHA-256 and SHA-512, read back | BL-AWAM-DNS-7 | in code |
| DNS-8 | Door repairs a row changed behind the wall (same is decided from the real columns) | BL-AWAM-DNS-8 | in code |
| DNS-9 | Matcher: match, partial, mixed, none; none or mixed = the customer does it by hand; only ON rows count | BL-AWAM-DNS-9 | in code |
| DNS-10 | Seen record: which provider a company domain sits at, append-only, only a change is written, nameservers only as SHA-256 | BL-AWAM-DNS-10 | in code |
| DNS-11 | Overlap census: two ON providers may never claim one nameserver | BL-AWAM-DNS-11 | in code |
| DNS-12 | Drift census: patterns, links, banned words, row hashes | BL-AWAM-DNS-12 | in code |
| DNS-13 | Hub numbers per provider, counts only | BL-AWAM-DNS-13 | in code |
| DNS-14 | Forced RLS, RESTRICTIVE deny for client roles on the three tables | BL-AWAM-DNS-14 | in code |
| DNS-15 | His list seeded through the door; Hetzner names corrected from the web page | BL-AWAM-DNS-15 | in code |
| DNS-16 | Rows whose nameservers were not proven are kept OFF with their evidence (never a guess shown as fact) | BL-AWAM-DNS-16 | in code |
| DNS-17 | DDL guard: walls stay ENABLE ALWAYS, no drop, the pattern rule cannot be loosened | BL-AWAM-DNS-17 | in code |
| DNS-18 | Selftest with refusals, rolled back | BL-AWAM-DNS-18 | in code |
| DNS-19 | Install line with SHA-256 and SHA-512 of the bodies and of the list | BL-AWAM-DNS-19 | in code |
| DNS-20 | CHECK_E247: overlap census empty on live data | BL-AWAM-DNS-20 | in code |
| DNS-21 | CHECK_E247: matcher on the live list | BL-AWAM-DNS-21 | in code |

## His list, row by row

ON (18): Namecheap, GoDaddy, Porkbun, Squarespace Domains, Gandi, OVHcloud, Hetzner, DigitalOcean, AWS Route 53, Hover, DreamHost, Bluehost, HostGator, Name.com, 1&1 IONOS, Network Solutions, Enom, Hostinger.

OFF until their nameservers are proven (28): Dynadot, Tucows / OpenSRS, Akamai Edge DNS, Azure DNS, Google Cloud DNS (same nameservers as the Squarespace row), Bunny DNS, Vultr, Linode, Oracle Cloud DNS, 101domain, EuroDNS, TransIP, Strato, Arsys, Register.com, Moniker, Epik, Rebel, Web.com, SiteGround, A2 Hosting, Liquid Web, InMotion Hosting, Kamatera, Contabo, Scaleway, Gcore, Infomaniak. A row is switched ON through the door dns_provider_set247, no code change.

NOT seeded (1): the first row of his note. It is the vendor on his own ban list (docs/claude/VENDOR-BAN-LIST.json); the wall refuses it by SHA-256.

Corrections from the web (16 Dec 2026): Hetzner secondary names are robotns2.second-ns.de and robotns3.second-ns.com (his note: robot-ns*.second-ns.de); Bunny's *.b-cdn.net is a content address, not a nameserver; Dynadot's pages did not name its nameservers.

## Not in code yet (next step, his word)

The Rust lookup (mail.domains.lookup) and the Domains page still use their own fixed list of five patterns. Wiring them to dns_provider_match247 and dns_provider_seen_record247 is the next step; until then E247 is data and doors only. The Domains page also still has a tab for the banned vendor, written before this file: his word decides.
