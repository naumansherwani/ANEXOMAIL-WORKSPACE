# Org audit log: world research (12 Dec 2026, his 19:26 order: research Tencent, WeCom, DingTalk, Infomaniak and 50+ such products so we reach the best product)

SIDE: AWAM main line, phase BL-AWAM-ORG, sub-phase ORG-S3. Docs only. Every line is from a page read or a result list, in my own words. "Not mentioned" = the page did not say it; it does not prove the feature is absent.

## PRESERVED
- Demo v3 (artifact version 4) kept word for word: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-ORG-S3-DEMO-V3-PRESERVE-12DEC.html (working copy beside it: AWAM-ORG-S3-BUTTONS-DEMO-12DEC.html). Never edited; a new version gets a new file.

## HOW MANY PRODUCTS (honest count)
About 33 products have a written answer below (22 from one retention list page, 11 from their own pages). Not 50. WeCom and Tencent Exmail: the pages found were about other things (IP limits, Tencent Cloud), so no answer for them. WhatsApp key transparency: result list only.

## A. Their own pages read
| Product | Kept | Export | Customer can check the log himself |
|---|---|---|---|
| Microsoft Purview (USA) | 180 days; 1 year premium; up to 10 years add-on | CSV, API | not mentioned |
| Google Workspace (USA, read 11 Dec) | 1 to 3,650 days | storage, BigQuery, Pub/Sub | not mentioned |
| Proton for Business (Switzerland) | permanent, nobody can edit or delete (an access rule) | CSV, 10,000 at a time | not mentioned |
| Infomaniak (Switzerland) | not mentioned | not mentioned; search and filter by term, product, action | not mentioned |
| Zoho Mail (India) | admin activity 1 year | CSV, password-protected file, scheduled export | not mentioned |
| Yandex 360 (Russia) | not mentioned; must be switched on, higher plans only | API, 100 per page; shows IP and Success or Error per event | not mentioned |
| NAVER WORKS (Korea) | up to 180 days | download | not mentioned |
| DingTalk Yida (China) | 6 months | Excel, 10,000 per export, link expires in 7 days, every export is itself logged | not mentioned |
| Lark (China / Singapore) | page body not readable | - | not mentioned |
| Alibaba Cloud Drive and Photo (China) | 180 days | export | not mentioned |
| kintone cybozu.cn (Japan) | on another page | on another page | not mentioned |

## B. One retention list (turngate.io), kept periods only
1Password 365 d; Adobe 90 d; Asana 90 d; Box indefinite; Datadog 3 d (more bought); Dropbox 30/180/365 d; Duo 180 d; GitHub 180 d; Google Workspace mostly 6 months; HubSpot 1 year; Intuit 2 years; Jira Cloud 180 d; Linear 90 d; Microsoft 365 1 year main, 180 d other; Monday indefinite; Notion indefinite (Enterprise); Okta 90 d; Salesforce indefinite; Slack indefinite; Workday 30 d; Zoom operations indefinite; Figma and Zendesk not listed.

## C. Who DOES let the customer check (the important correction)
- Anthropic Access Transparency log (beta): only staff-access events; C2SP tlog-tiles Merkle tree (RFC 6962 hashing); signed checkpoints with ONE ECDSA P-256 signature; inclusion proof and consistency proof; the customer saves checkpoints and checks that a newer one extends the saved one; key fingerprints published on the page; the origin is derived by the customer from his own org id; an open-source verifier; no witnesses mentioned; events can take up to 2 business days.
- Apple iMessage Contact Key Verification (consumer keys, not admin logs): a verifiable log-backed map; devices check inclusion and consistency themselves; devices gossip log hashes inside messages to catch a split view; a promised maximum delay (48 hours) before a change must be in the log; internal auditor first, public auditing planned.
- So: the TECHNIQUE is not new in the world. What the pages read do not show anywhere: a business mail workspace where EVERY admin action of the company is in such a log, signed by TWO algorithms (Ed25519 AND post-quantum ML-DSA-65) and cosigned by witnesses. That is the honest claim, nothing more.

## D. What the best of them do that the demo does NOT yet do (proposals for v4, his word decides)
1. "Since your last visit": the browser keeps the last head it checked and proves the new head extends it (consistency proof). Anthropic and Apple both do this.
2. Published key fingerprints on a page of ours, and the company id used as part of what is signed, so a head of one company can never pass as another's.
3. An open verifier: a page (or small program) that checks a saved receipt or evidence pack offline.
4. A promise in numbers: a line appears in the log within {n} minutes, and the page says when it is late.
5. Every export is itself a line in the log; download links expire (DingTalk).
6. Password-protected export and scheduled export (Zoho).
7. Each line shows Success or Error and the network address (Yandex).
8. Choosable retention view for the auditor, while the chain itself is never deleted.

## E. Why we build it (for him, plain)
- A company admin can remove people, switch policies, open emergency access. Today in every product read, the customer must simply trust the provider's log. With ORG-S3 the customer checks it on his own device: nobody, not even Anexomail staff, can quietly change or hide a line.
- Business benefit: audits and disputes are answered with a receipt, not with "trust us"; staff access by Anexomail is visible on the company's own chain; this is a selling point for Business Pro, Premium and Max buyers (banks, law firms, government suppliers).
- Impact: trust becomes provable, so the price of Premium and Max is backed by something no researched competitor documents.
