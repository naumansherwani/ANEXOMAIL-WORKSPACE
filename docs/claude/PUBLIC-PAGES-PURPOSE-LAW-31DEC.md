# PUBLIC PAGES HAVE A PURPOSE, AND THE LIVE MONITOR (31 Dec 2026, STANDING, SIDE: AWAM public site)

Road: WebTransport primary, HTTP/3 fallback. The gate check PUBLIC PAGES PURPOSE reads every line below and looks for its code.

## His words

21:39: HER PAGE KE DETAIL PE CLICK KERO LANDING PAGES PE FOOTER PE JITNE BHI HAI EK BHI NAHI CHODO UN KO MEANINGFUL BANAO UN KA MAQSAD DEFINED HONA CHAIYE HAIN USER JAB AYE HER BADGE PE CLICK KARAY USE KO SAMJH AYE KE IS PAGE PE MAQSAD HAI. KOI BHI FALTU HO USE KO WEB SEARCH SE DEKHO AUR USE KO WORLDCLASS AUTO BANAO TUM EK USER KI TARAH HER PEGE KE HER WORD HER DOT PE CLICK KERO LANDING PAGE SE SHURU KERO SAB DEKHO

22:05: HER PAGE KO DEKHO EK BHI NAHI CHODO LIVE CHORME SE DEKHO JO DEKH LIYA DOUBLE CHECK KERO PHIR MARK KERO GATES KO DO YEH BHI PAGE HAI LEKIN IS KOI BACK PE JANE KA PAGE NAHI. YEH ABOUT MAIN HAI JAB KE IS KO LANDING PAGE PE HONA CHAIYE HAIN YEH HMRAY PRODUCT KI LIVE SPEED NAAPTA HAI YEH USER KO LIVE SPEED DATABASE SE SERVER SE ATAI IS KO LIVE DEKHAYA JAYE YEH AUTO HER MINUTE UPDATE HOTI HAI IS KE NEECHAY EK TIMER LAGA HAI WOH DATE MONTH YEAR TIME SAB DAITA HAI IS KO INTACT RAKHO LEKIN IS KO SUPER ADVANCE BANAO USER KO DEKHAO KE KITNI TEZ BROWSER KAAM KERTA HAI NO MOCK DATA. HER PAGE KO WORLD CLASS BANAO USER KO LAGAY YEH BILLIONAIRE PAGE HAI. MAQSAD BANAO. LANDING PAGE PE EXPLORE WORKSPACE HAI WOH SEEDHA SIGN IN PE LE JATA HAI EXPLORE WORKSPACE MAIN KYA ANA CHAIYE HAIN SOCHO KHUDO MANZAR BANAO YEH BADGES JITNE BHI HAI IN KA MAQSAD BANAO. GATES KO EK EK LINE DO

22:17: Live WEB APP Performance Monitor KE NAAM SE BANAO. CINEMATIC BANAO SPEED METER JAISE HOTA HAI YEH LANDING PAGE PE DEKHAO AWAM KO MALOOM KE SERVER AUR DATABASE KI WEBSITE KO KITNI POWER AUR SPEED MIL RAHI HAI YEH DUNIYA KA DVANCE LEVEL BANAO JO KISI KE PASS BHO OFFER NAHI KERTA HAI WEBSEARCH LAZMI HAI GEATS KO EK EK LINE DO

22:25: YAHAN PE FOOTER KI TECHNOOGY BUILTIN BROWSER WASM KERNEL RUST TOKIO AXUM WEBTRANSPORT DATABASE KI TAQAT LIVE DEKHAI JAYE GI HASHES KE SAATH TAAKY HACKER SE BHI BACHA JAYE YEH LIVE SPEED SHOW KARAY GI. YEH TRANSPERENCY HAI.

22:29: Pehle 4 Guardrails. 1. PII & Topology Hide Karein: Public widget mein sirf aggregated percentiles (maslan p50/p95 ms) aur region/status dikhayein, internal hostnames, query counts, connection pools, ya error traces bilkul expose na hon. 2. Synthetic vs. Real Traffic: Server/DB probe ko read-only, cached, rate-limited rakhein taake har minute landing page refresh hone se database par load na pare. 3. Cache & Clock Clarity: Har reading ke saath UTC/local timestamp aur sample window (e.g., last 1 min / 60s roll) likhein, aur agar probe fail ho to stale / unavailable state dikhayein (fake 0ms ya frozen number nahi).

23:07: TUNE BACKEND KI TECHNOLOGY SAR LIKH DI HAI TEXT MAIN. HATAAO IS KO MAINAY SIRF BOLA THA KE SPEED LIVE MEASURE HO BACKNED KA EK BHI WORD NAZAR NAHI AYE TUNE ACHA BANYA HAI LEKIN TUNE SAB KUCH EXPOSE KIYA HAI YEH FIX KERO. SHA-256 SHA-512 YEH REMOVE KERO. YEH STORAGE MAT DAKHAO SIRF SPEED DEKHANI HAI YEH FIX KERO BAKI SAB INTACT SAHI HAI. "Billing & Seats Policy" YEH KER DO IS MAIN SARI INFORMATION DALO YEHI PACKAGE CARDS PE BHI DEPLOY KERO YEH LIKHA AYE JAISA TARTEEKA HAI AJJ WASIYE HI INTACT KERO BAKI YEH BILLING POLICY REMOVE KERO.

23:09: LIVE MONITOR MAIN SAB EXPOSE KIYA HAI TECHNOLOGY TEXT MAIN LIKHI HAI JO BOLA HAO WOH HATAO. BAKI INTACT RAKHO YEH WALA HISA What works for you at this moment

## End of his words

## Lines

| Line | What | File | Code |
|---|---|---|---|
| PP-1 | Every badge and card says what it is, what it does for you and how to check it yourself | src/lib/what-is.ts | `check: string;` |
| PP-2 | The three badges of the front page open their meaning | src/routes/index.tsx | `<WhatIs k={b.k}>` |
| PP-3 | The four proofs, the rooms, the keys and the facts of the front page open their meaning | src/routes/index.tsx | `<WhatIs k={s.k} more` |
| PP-4 | The proofs on Security open their meaning | src/routes/security.tsx | `<WhatIs k={s.k} more` |
| PP-5 | Security, Ownership, Partners, Enterprise, Privacy and Status say which questions they answer, each with a way to its answer | src/components/site/WhatIs.tsx | `What this page answers` |
| PP-6 | Status, Handbook, Privacy, Partners and Enterprise have a way back | src/components/site/BackLink.tsx | `router.history.canGoBack()` |
| PP-7 | Explore workspace opens the workspace story, never the sign-in | src/routes/index.tsx | `to="/explore"` |
| PP-8 | The story: five steps the visitor does himself, with a record his own browser can prove | src/lib/explore-story.ts | `export async function firstBroken(` |
| PP-9 | No page promises what is not there | src/lib/what-is.test.ts | `no page promises what is not there` |
| PP-10 | The page never throws a visitor to its top because the engine did not answer | src/routes/__root.tsx | `if (!isMissingFile(` |
| LM-1 | Live Web App Performance Monitor by name on the front page | src/routes/index.tsx | `<Eyebrow>Live Web App Performance Monitor</Eyebrow>` |
| LM-2 | Speed dials with a needle: your speed, the workspace, this page (the dial of the server power left by his 23:07 word) | src/components/site/LiveSpeed.tsx | `name="Your speed right now"` |
| LM-3 | Again by itself every ten seconds while it is looked at, and at once when the person comes back to the tab (his 23:21 word); date and time stand under it | src/components/site/LiveSpeed.tsx | `Last checked ${m.at.toLocaleString` |
| LM-4 | No mock data: no answer or a false answer gives no number | src/lib/live-speed.ts | `throw new Error("answer_not_genuine")` |
| LM-5 | The list of what works for the visitor stands under the speed meter again, without any hash or storage (his 23:27 word); the status page names none | src/lib/live-speed.test.ts | `never name the technology behind it` |
| LM-6 | No hashes on the screen; the browser still refuses an answer that is not genuine | src/lib/live-speed.ts | `if (!line.check(line.text))` |
| LM-7 | Guardrail 1: the public answer carries speed and state only, nothing of the machine | server/rust/b5_glue.rs | `"speed": { "p50_ms": p50, "p95_ms": p95, "window_s": 3600 }` |
| LM-8 | Guardrail 2: read-only, one round in half a minute for all visitors together | server/rust/b5_glue.rs | `at.elapsed() < Duration::from_secs(30)` |
| LM-9 | Guardrail 3: local time, UTC time and the window are written; an old reading is called stale | src/lib/live-speed.ts | `export const isStale` |
| LM-10 | The status page asks the real mail server and the real virus checker; the workspace answers with a real question behind it | server/rust/b5_glue.rs | `rows("organisations?select=id&limit=1")` |
| LM-11 | p50 needs 5 readings and p95 needs 20, else no share is shown | server/rust/b5_core.rs | `let need = if share > 50 { 20 } else { 5 };` |
| LM-12 | The browser's own check with its real time | src/components/site/LiveSpeed.tsx | `["Built into your browser", ` |
| LM-13 | The live connection is really opened and timed, never claimed; a network that keeps it shut is told so | src/lib/live-speed.ts | `export async function openLiveLine` |
| LM-14 | The virus check is asked for real before it is called on guard | src/components/site/LiveSpeed.tsx | `["Virus check", "ClamAV looks at every attachment first"` |
| LM-15 | The list names no signature and has no line under Database (his 23:40 word) | src/components/site/LiveSpeed.tsx | `["Database", "", ` |
| BP-1 | One name, Billing & Seats Policy, with all its information in one footer section | src/components/site/SiteFooter.tsx | `title: "Billing & Seats Policy",` |
| BP-2 | The same name on every price card, its line and place unchanged | src/components/site/PolicyGuidanceLink.tsx | `Billing &amp; Seats Policy` |

## His words of 23:19 to 23:27

- 23:19: "YEH DEKHO BROWSER MAIN WEBTRANSPROT KA ZIKAR NAHI HAI?" with the rows: your browser's own check, core engine (Rust, Axum, Tokio), WebTransport, mail and attachments, virus check (ClamAV).
- 23:21: "NAAM DO SIRF IN KA AUR YEHAUTO REFRESH KAAM NAHI KERTA HAI YEH AUTO REFRESH KERO"
- 23:23: "STORGE HATAO IS LIVE MAIN SE AUR JO PEHLE WALA THA USE MAIN SIRF SHA KE SCRETS HATANE KO BOLA THA."
- 23:27: "PEHLE WALA SAHI THA TUNE USE MAIN SHA DALA HUWA THA JIS KI CODES THAY WOH DANGEROUS HAI, ABHI WALA BHI SAHI JO SPEED METER HAI USE MAIN KUCH ADD NAHI KERO."
- 23:40: "A Rust WebAssembly kernel checks Ed25519 and ML-DSA-65 IS MAIN SE SIRF YEH HATA DO Ed25519 and ML-DSA-65 AUR PostgreSQL 17, asked by the engine DATA KE BASE KE NEECHAY WALI LINE HATA DO YEH WALI BAKI SAB INTACT RAHAY GA."

## Pages looked at (built site, 1440 and 390; live in the own Chrome tab of Claude at 1536 on 31 Dec 2026, 23:41 to 23:43)

| Page | Looked at | Live |
|---|---|---|
| / | 82 presses at two widths, monitor and signed line with a real engine | 31 Dec 23:41, live: WebTransport connected in 699 ms, asked again by itself at 23:41:14 and 23:41:25 |
| /explore | five steps, the record changed and put back | 31 Dec 23:42, live, no fault, no sideways scroll |
| /security | four proofs and three questions | 31 Dec 23:42, live, no fault, no sideways scroll |
| /ownership | three questions | 31 Dec 23:42, live, no fault, no sideways scroll |
| /partners | three questions; the console and the proof pack say Coming soon | 31 Dec 23:42, live, no fault, no sideways scroll |
| /enterprise | three questions; passkey in place of multi-factor | 31 Dec 23:42, live, no fault, no sideways scroll |
| /privacy | three questions | 31 Dec 23:42, live, no fault, no sideways scroll |
| /status | two questions, way back, outage shown when the mail server is off | 31 Dec 23:42, live, no fault, no sideways scroll |
| /docs | all jumps; true hours from the plan cards | 31 Dec 23:42, live, no fault, no sideways scroll |
| /about | read whole; the speed part moved to the front page | 31 Dec 23:42, live, no fault, no sideways scroll |
| /plans | read whole | 31 Dec 23:42, live, no fault, no sideways scroll |
| /billing-policy | read whole, all jumps | 31 Dec 23:42, live, no fault, no sideways scroll |
| /auth | opened only, nobody signed in | 31 Dec 23:42, live, no fault, no sideways scroll |

## Web pages read

https://web.dev/articles/rail.md (what a person feels at 100 ms, 1 s and 10 s: the zones of the dial), https://web.dev/articles/fcp (a tab in the back has no honest first paint), https://dev.to/boop_one/why-we-made-our-monitoring-stats-public-3beo (public numbers), https://dev.to/mirasloan/reading-a-vendors-security-page-what-actually-matters-vs-whats-marketing-filler-5ae5 (a claim must be checkable), https://www.nngroup.com/articles/duplicate-links/ (two links to one page confuse; asked of him for the footer).
