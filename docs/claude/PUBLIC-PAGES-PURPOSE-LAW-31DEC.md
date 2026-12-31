# PUBLIC PAGES HAVE A PURPOSE, AND THE LIVE MONITOR (31 Dec 2026, STANDING, SIDE: AWAM public site)

Road: WebTransport primary, HTTP/3 fallback. The gate check PUBLIC PAGES PURPOSE reads every line below and looks for its code.

## His words

21:39: HER PAGE KE DETAIL PE CLICK KERO LANDING PAGES PE FOOTER PE JITNE BHI HAI EK BHI NAHI CHODO UN KO MEANINGFUL BANAO UN KA MAQSAD DEFINED HONA CHAIYE HAIN USER JAB AYE HER BADGE PE CLICK KARAY USE KO SAMJH AYE KE IS PAGE PE MAQSAD HAI. KOI BHI FALTU HO USE KO WEB SEARCH SE DEKHO AUR USE KO WORLDCLASS AUTO BANAO TUM EK USER KI TARAH HER PEGE KE HER WORD HER DOT PE CLICK KERO LANDING PAGE SE SHURU KERO SAB DEKHO

22:05: HER PAGE KO DEKHO EK BHI NAHI CHODO LIVE CHORME SE DEKHO JO DEKH LIYA DOUBLE CHECK KERO PHIR MARK KERO GATES KO DO YEH BHI PAGE HAI LEKIN IS KOI BACK PE JANE KA PAGE NAHI. YEH ABOUT MAIN HAI JAB KE IS KO LANDING PAGE PE HONA CHAIYE HAIN YEH HMRAY PRODUCT KI LIVE SPEED NAAPTA HAI YEH USER KO LIVE SPEED DATABASE SE SERVER SE ATAI IS KO LIVE DEKHAYA JAYE YEH AUTO HER MINUTE UPDATE HOTI HAI IS KE NEECHAY EK TIMER LAGA HAI WOH DATE MONTH YEAR TIME SAB DAITA HAI IS KO INTACT RAKHO LEKIN IS KO SUPER ADVANCE BANAO USER KO DEKHAO KE KITNI TEZ BROWSER KAAM KERTA HAI NO MOCK DATA. HER PAGE KO WORLD CLASS BANAO USER KO LAGAY YEH BILLIONAIRE PAGE HAI. MAQSAD BANAO. LANDING PAGE PE EXPLORE WORKSPACE HAI WOH SEEDHA SIGN IN PE LE JATA HAI EXPLORE WORKSPACE MAIN KYA ANA CHAIYE HAIN SOCHO KHUDO MANZAR BANAO YEH BADGES JITNE BHI HAI IN KA MAQSAD BANAO. GATES KO EK EK LINE DO

22:17: Live WEB APP Performance Monitor KE NAAM SE BANAO. CINEMATIC BANAO SPEED METER JAISE HOTA HAI YEH LANDING PAGE PE DEKHAO AWAM KO MALOOM KE SERVER AUR DATABASE KI WEBSITE KO KITNI POWER AUR SPEED MIL RAHI HAI YEH DUNIYA KA DVANCE LEVEL BANAO JO KISI KE PASS BHO OFFER NAHI KERTA HAI WEBSEARCH LAZMI HAI GEATS KO EK EK LINE DO

22:25: YAHAN PE FOOTER KI TECHNOOGY BUILTIN BROWSER WASM KERNEL RUST TOKIO AXUM WEBTRANSPORT DATABASE KI TAQAT LIVE DEKHAI JAYE GI HASHES KE SAATH TAAKY HACKER SE BHI BACHA JAYE YEH LIVE SPEED SHOW KARAY GI. YEH TRANSPERENCY HAI.

22:29: Pehle 4 Guardrails. 1. PII & Topology Hide Karein: Public widget mein sirf aggregated percentiles (maslan p50/p95 ms) aur region/status dikhayein, internal hostnames, query counts, connection pools, ya error traces bilkul expose na hon. 2. Synthetic vs. Real Traffic: Server/DB probe ko read-only, cached, rate-limited rakhein taake har minute landing page refresh hone se database par load na pare. 3. Cache & Clock Clarity: Har reading ke saath UTC/local timestamp aur sample window (e.g., last 1 min / 60s roll) likhein, aur agar probe fail ho to stale / unavailable state dikhayein (fake 0ms ya frozen number nahi).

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
| LM-2 | Speed dials with a needle: road, database, server power in reserve | src/components/site/LiveSpeed.tsx | `aw-dial-needle` |
| LM-3 | Again every minute, with date, month, year and time under it | src/components/site/LiveSpeed.tsx | `Last checked ${m.at.toLocaleString` |
| LM-4 | No mock data: no answer or a false answer gives no number | src/lib/live-speed.ts | `throw new Error("answer_not_genuine")` |
| LM-5 | The kernel in the browser, the road, the Rust engine, the database and the hashes live in one chain | src/components/site/LiveSpeed.tsx | `What works for you at this moment` |
| LM-6 | SHA-256 and SHA-512 of each answer joined to the one before | src/lib/live-speed.ts | `${before}\n${body}` |
| LM-7 | Guardrail 1: only shares and status leave the server, never a host name, a count or an error | server/rust/b5_glue.rs | `never how many there were` |
| LM-8 | Guardrail 2: read-only, one round in half a minute for all visitors together | server/rust/b5_glue.rs | `at.elapsed() < Duration::from_secs(30)` |
| LM-9 | Guardrail 3: local time, UTC time and the window are written; an old reading is called stale | src/lib/live-speed.ts | `export const isStale` |
| LM-10 | The status page asks the real mail server and the real virus checker | server/rust/b5_glue.rs | `async fn hello(addr: String` |
| LM-11 | p50 needs 5 readings and p95 needs 20, else no share is shown | server/rust/b5_core.rs | `let need = if share > 50 { 20 } else { 5 };` |

## Pages looked at (built site, 1440 and 390; the live look comes after the install)

| Page | Looked at | Live |
|---|---|---|
| / | 82 presses at two widths, monitor and signed line with a real engine | after the install |
| /explore | five steps, the record changed and put back | after the install |
| /security | four proofs and three questions | after the install |
| /ownership | three questions | after the install |
| /partners | three questions; the console and the proof pack say Coming soon | after the install |
| /enterprise | three questions; passkey in place of multi-factor | after the install |
| /privacy | three questions | after the install |
| /status | two questions, way back, outage shown when the mail server is off | after the install |
| /docs | all jumps; true hours from the plan cards | after the install |
| /about | read whole; the speed part moved to the front page | after the install |
| /plans | read whole | after the install |
| /billing-policy | read whole, all jumps | after the install |
| /auth | opened only, nobody signed in | after the install |

## Web pages read

https://web.dev/articles/rail.md (what a person feels at 100 ms, 1 s and 10 s: the zones of the dial), https://web.dev/articles/fcp (a tab in the back has no honest first paint), https://dev.to/boop_one/why-we-made-our-monitoring-stats-public-3beo (public numbers), https://dev.to/mirasloan/reading-a-vendors-security-page-what-actually-matters-vs-whats-marketing-filler-5ae5 (a claim must be checkable), https://www.nngroup.com/articles/duplicate-links/ (two links to one page confuse; asked of him for the footer).
