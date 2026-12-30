# Chairman decisions and the mail content law (29 Dec 2026, STANDING)

## Law 1: every decision is discussed with him first
His 29 Dec 2026 03:51 words: "HER FASILA MERE SE POOCHAY BINA NAHI HOGA MERE SE DISCUSS KERNA LAZMI HAI YEH LAW HAI CHAIRMAN KA"
- A product decision (what a customer gets, which package, what a screen shows, what the server does differently) is put to him first, in plain words, with a recommendation.
- A loophole fix stays automatic (his standing yes of 27 Dec 04:41 and his 29 Dec 04:15 words "LOOPHOLE AUTOFIX KERO").
- When "discuss" is asked, the answer is a plain discussion outside the repo: what, why, benefit, options, recommendation.
- After his decision, the work is committed and pushed; no "commit later" talk in the reply (his 04:15 words: "YEH AINDA NAHI AYE COMMIT WALA").

## Law 2: mail content is NEVER opened on our server
His 29 Dec 2026 04:15 words: "Mail ka matan kabhi hamare server par na khule YEH TOH LAW HAI SAB SE BADA LAW HAI YEH SAB USER KE END PE DALO YEH GATE KO BATAO."
- The body of a customer mail is decrypted and shown only on the customer's own device. No staff screen, no support grant, no server program opens it.
- A support request can cover only facts about the mail (delivery state, headers chosen by the rule), never its body.
- The old consent scope "content" is retired by this law (Support access phase SA-2).

## Law 3: Support access (his 29 Dec 04:15 decisions)
- Joined to the Resolution Hub, built in the light of these decisions ("HUB SE JODO LEKIN YEH JO FAILSAY HAI UN KI ROSHNI MAIN").
- Only Business Pro, Business Premium and Business Max ("MERA YEHI FASILA HAI AUR YEH PACKAGE CARD PE MENTIIONED HONA LAZMI HAI").
- Every yes and every look gets a signed receipt the customer can check; one mail or one case only; ends by itself; the admin gets an email when a request comes; included in the package, no add-on (all "HAAN HAI").

## His other 04:15 decisions
- Server sign-in: one passphrase, like before ("YEH WAPIS SIRF ITNA KERO KE EK BAR PASSPHRASE ENTER KERUN YEH CHAL PARAY JAISE MERA SERVER PEHLE CHALTA THA") = LoginGraceTime 120.
- The repo = server match line stays as it is; the server checks itself against GitHub ("NAHI. BALAKY YEH AB SIRF COMAMND AYE GI SERVER KHUDI GITHUB SE KARAY GA JO NOMRAL TAREEKA HAI").
- The old Caddy consent road is closed ("HAAN HAI").

## His final decisions, 29 Dec 2026 06:23 PKT ("BAKI MERE FASILAY REPO MAIN AUR GATES KO DAI DO FINAL FASILA")
- Support access card: "Support can only look at one case, for a short time, and only after you approve. Every choice asks for your passkey." is the truth, on the page, in the Hub and on the three cards. The Hub still offers "Message content (15 minutes)" today; law 2 above stands, so SA-2 takes it away.
- Never on a card, in the price matrix or in the product: second factor, data on your own server, unlimited everything, unlimited storage, WhatsApp, SMS, Stripe, bought company data, AI.
- A company's own invoices: money straight to the company's own bank, matched by reference (docs/claude/CRM-ADVANCED-FEATURE-CHECKLIST-29DEC.md, decision 4).
- Every new feature gets its own working screen.

## His decisions, 29 Dec 2026 15:50 PKT ("MERE FAISLAY REPO MAIN LIKHO")
1. Single sign-on (SAML / OIDC): removed for ever, not even Coming soon ("SSO KHATHAM KERO NO COMING SOON"). The card line leaves the Business Max card and the price matrix in the next code commit.
2. Mail open and link click tracking: never ("NA LAGAO"). Mails carry no pixel and no tracked link; the two Business card lines leave the card and the price matrix in the next code commit.
3. Online card payment by a client: his words "HAAN YEH MERE ACCOUNT MAIN AYE GA". Recorded word for word; whose account (his own, or the customer company's own bank as decided at 06:23) is asked of him before any code.
4. The "New email" button on the live dashboards: removed ("HATA DO"), done when the approved demos are joined to the screens (order row 3c.4).
5. What Hub staff may see in a support case: only the mail headers and the account details, never what a message says ("YEH HAAN HAI").
6. Quote co-editing (two people typing in one quote at once): stays on the list ("YEH LIST LIKHTE JAO BUS").

## His decision, 30 Dec 2026 01:23 PKT (closes item 3 above)
"MERE PASS SIRF WOH PAISA AYE GA JO MAIN PACKAGE/PLAN MAIN CARD PE OFFER KERTA HOON"; "AGAR PAISA CLIENT KA HAI TOH ZAHIR SI BAAT HAI WOH CLIENT KE PASS JAYE GA"; "KHUD FASILA KERO".
Subscriptions of the package cards go to him, as today. Money a customer company earns from its own clients goes into that company's own bank; Anexomail never receives, holds or moves it.

## His decisions, 30 Dec 2026 01:40 PKT (word for word; "YEH MERE FASILAY HAI YEH REPO MAIN GATES KO BATAO")
1. "Open/click tracking: NAHI lagana — MANZOOR (aur yeh tumhari sab se badi taqat hai)". "Apple Mail ka fake opens aur EU ki disclosure — yeh dono sar dard hain." "Hum track nahi karte". "CRM mein jo \"Sofia has waited 4 days\" wali insight hai, woh activity timestamps se aati hai (jab us ne khud kuch kiya), tracking se nahi. Woh waise hi rahegi."
2. "Paisa seedha company ke bank — MANZOOR". "Online card payment → Seedha company ke bank (decided)."
3. New email button: "Button product mein rehne do — woh real feature hai, hatao ge toh user ko mail ka rasta nahi milega." "Faisla: product = button hai, demos = button nahi dikhta." This replaces the 15:50 word "HATA DO" (item 4 of that list).
4. "Hub staff sirf headers + tafseel, matan kabhi nahi — MANZOOR (yeh architecture ka dil hai)". "staff ko kabhi bhi, kisi bhi haalat mein mail ka content nahi milna chahiye, sirf admin-approved viewer customer ke device pe khulta hai. Headers (from/to/date/subject) aur account tafseel itni hai ke staff case solve kare." "Faisla: yeh qanoon kabhi mat todna".

## His decision, 30 Dec 2026 09:05 PKT
On the question whether the two tracking lines of the Business card become "No open or click tracking": "YEH MERI HAAN HAI GATES KO BATAO". The two old lines leave the Business card and the price matrix, and the new line stands in their place, together with the same change in the package table of the database (SQL E293), so card and database never say two things.

## His decisions, 30 Dec 2026 10:19 PKT (word for word; the newest word stands over every older line above)
1. SSO: "SSO: Coming soon — MANZOOR". "Passkeys + DBSC device-bound sessions pehle se enterprise-level hain. SSO/SAML sirf Max tier ke 2-3 bade clients maangein ge — tab tak aa jayega. Faisla: Coming soon rakho, Max ke feature list mein waise hi likha hai, koi waada toot nahi raha." This replaces his 29 Dec 15:50 word "SSO KHATHAM KERO NO COMING SOON": the Business Max line stays, as Coming soon, on that package only.
2. Tracking: "Open/click tracking: NAHI lagana — MANZOOR (aur yeh tumhari sab se badi taqat hai)". "\"Sofia has waited 4 days\" wali insight ... activity timestamps se aati hai ... Woh waise hi rahegi." Unchanged.
3. Client money: "Paisa seedha company ke bank — MANZOOR". "Stripe/PayFast BYOK mein payment seedha client ke apne merchant account mein jata hai — tumhara koi liability nahi, koi PCI-DSS headache nahi. Faisla: wahi rakho." The decision (straight to the company) is unchanged. The two payment companies he names are not built from this line alone: his 29 Dec 06:23 word keeps Stripe off the cards and the product, so which of the two stands is his to say.
4. New email button: "\"New email\" button live dashboard PE HOGA LEKIN DEMO MAIN NAHI HOGA DATABASE LIVE SAB KUCH DEKHAYA GA — MANZOOR". "Faisla: product = button hai, demos = button nahi dikhta. (Ya phir demo mode mein ek flag banao DEMO_MODE=1 jo sirf presentation ke waqt chhupata hai.)"
5. Hub staff: "Hub staff sirf headers + tafseel, matan kabhi nahi — MANZOOR (yeh architecture ka dil hai)". "staff ko kabhi bhi, kisi bhi haalat mein mail ka content nahi milna chahiye, sirf admin-approved viewer customer ke device pe khulta hai." "Faisla: yeh qanoon kabhi mat todna".
6. hello@anexomail.com: "HELLO@ KA LUN BACHA. CHUO". No mailbox is made and it is not raised with him again.

## BACKEND PEHLE, DEMOS BAAD MEIN (his 30 Dec 2026 10:19 PKT law, "KANOON SUN LO GATES KO BATAO")
His words: "JAB TAK BACKEND KAAM COMPLATE NAHI HOGA DEMO WALA KAAM PE NAHI JAYE GA MERI BAAT KO WRONG QOUTE NAHI KERNA HAI". "3C.2 MAIN SUPPORT ACCESS KA BACKEND SA-7, SA-11 se 15 baqi PHIR 3c.3 CRM backend (E291, E292) SQL GREEN; E293 agla kaam YEH JAB SAB BACKEND READY HOGA LIVE HOGA PHIR 3C.4 DEMOS PACKAGES EK SAATH BANAYE GAY AUR WOH JOD JAYE GAY APNE KAAM KE SAATH USE KE BAAD YEH QANOON KHATHAM WAPIS ROUTINE WALA KAAM". "TUNE ADVANCE NAHI JANA HAI TARTEEB FOLLOW KERNA KHUD KE BAAD MERA QANOON HAI".
The order, never skipped and never run ahead of:
1. 3c.2: Support access backend, SA-7, then SA-11 to SA-15.
2. 3c.3: SQL E293.
3. All of that live on his server.
4. 3c.4: the four package demos built together and joined to their backend.
5. Then this law ends and the routine order comes back.
While he is still giving his answers, no code is written: "TU SIRF MERE JAWAB GATES KO DAI AUR REPO MAIN TAB TAK TUNE CODES NAHI LIKHNA HAI".

## HIS DECISIONS, 30 Dec 2026 11:33 PKT (the newest word; it stands over every older line above; his full message: docs/claude/CHAIRMAN-FAISLE-30DEC-1133.md)
1. Single sign-on: "SSO SAB JAGA SE DELETE KERO", "SSO BHI NAHI KABHI HOGA". Never, on no package, no Coming soon. The same message first says Coming soon; his later two sentences in it decide. Replaces the 10:19 word. The line leaves the Business Max card, the price table and the database together with SQL E293.
2. Tracking: never. The Business card says "No open or click tracking" ("Haan HAI MERI"), with SQL E293.
3. Money: "MAIN SIRF SUBSCRITION DAITA HOON ANEXOMAIL WORKSPACE BUS". "MERE PASS KISI KA PAISA NAHI AYE." A company's client pays into that company's own bank; Anexomail never touches, holds or passes it on. The invoice carries only the company's own bank words; a payment is only written down: how much, when, which reference. The company saves its bank words in the database with SQL E293 ("HAAN YEH DATABASE MAIN DALO", "USER KO COMPANY KO KHUSH RAHAY"). No reading of bank statements, no online payment. Subscription billing and its mails are Polar's.
4. Stripe: "STRIPE SE NAFRAT HAI KABHI NAHI AYE GA". Never. What comes in its place is his to name later.
5. Premium card line "clients pay online": deleted, with nothing in its place ("YEH VAADA DELETE HOGA").
6. Quote co-editing: yes, only Business Premium and Business Max, and it is written clearly on those two cards ("YEH HAAN AUR SIRF PREMIUM AUR MAX MAIN MILE GA CARDS PACKAGE PE SAAF LIKH DO"). Coming soon until it is live.
7. Business Max card, deleted for good: 99.99% uptime ("NAHI HOGA FEATURE X MAIN NAHI DUN GA DELETE"), dedicated server ("BIG FUCKING NO"), on-premise or private cloud ("LIFETIME MAIN BHI OFFER NAHI KERUN GA"), account manager ("PACKAGE MAIN NO HAI"), direct engineer line ("PACKAGE CARD PE KISI KO NAHI DUN GA").
8. Security review papers: off the card, an inside matter of the Resolution Hub, written in the Hub blueprint.
9. Moving a client's old CRM and mail by our team: off the card, written in the repo only, no priority, he is reminded of it; it is not printed in the blueprint tables of a reply.
10. New features first for Max, and Max's vote on the next feature: "YEH DONO KOI FEATURE NAHI HAI YEH KAAM KA PATTERN HAI YEH HAAN HAI MERI". Yes, as the way of working.
11. NOT ANSWERED BY HIM, asked again: the two Max lines "Custom training sessions for your team" and "Quarterly business review with our team". They stay as they are until his word.
12. SA-14, the lock on mail: "YEH BANAYE GA SAB ABHI KE ABHI TARTEEB SE BANYE GA", "haan HAI MERI". Built now, inside 3c.2, in its turn. The lock uses the footer technology, the user sees it himself, the page carries guidelines in professional language ("HUM SIRF GUIDLINES LIKH DAI GAY PAGE KE ANDAR PROFFESSIONAL LANGUAGE MAIN"). The rules are held by SQL; no long separate work. The same message also says "after launch"; his later words in it decide.
13. Until SA-14 is live: WRITE "Support access mein mail ka matan sirf aap ke device pe, aap ki ijazat se khulta hai — hamare server par kabhi nahi." NEVER WRITE "Hum aap ki mail nahi parh sakte."
14. Hub staff: SA-7, then SA-11, SA-12, SA-13, SA-14, SA-15 ("YEH HAAN HAI MERI"). Staff see only headers and account details of that one case.
15. SQL E293: 1200 lines or more, a plain file as E289 and the files before it. What it holds: docs/claude/E293-PLAN-30DEC.md.
16. Currency: "POUND CURRENCY KO HARDCODED NAHI KERO DUNIYA KI HER CURRENCY KO ADD KERO TAKAY USER KO US KI CURRENCY MAIN PAISE DEKHAY". In E293.
17. Changing a role, the company name, receipts: the company does it itself, we build the system.
18. Promises: a phase of its own, with playbooks inside it; he gives the list and the package table himself: docs/claude/AW-PROMISE-PHASE-30DEC.md.
19. Google and Microsoft files: his to raise, in the sign-in (AUTH) phase. Claude does not ask about it.
20. hello@anexomail.com: "YEH BANAYE GA HUB KI BARI MAIN". The mailbox is made in the Hub's turn. Replaces item 6 of the 10:19 list.
21. "SEMINAR CANCEL AB SEMINAR KAA NAAM NAHI AYE". There is no seminar date any more and no plan leans on it.
22. The 18 ANEXOChat card lines stand in the ANEXOChat blueprint.
23. The remaining list (E293, the page that keeps what it showed, the promise reminder, the company's bank words, SA-7, SA-11 to SA-15, the demos' look, co-editing): "SAB PE HAAN HAI".

## HIS DECISIONS, 30 Dec 2026 12:11 to 12:16 PKT (the newest word; word for word in docs/claude/CHAIRMAN-FAISLE-30DEC-1211.md)
1. Training sessions and the quarterly meeting (Business Max): "NEVER DELETE KERO", "HATA DO. HATA DO". Off the card for ever. Answers item 11 of the 11:33 list.
2. The lock on the mail body (SA-14): "ABHI WALI BAAT HAI LAUNCH TAB HOGA JAB MAIN BOLUN GA". It is built now, in its turn; the launch day is his alone. "JO KERNA HAI WEBSEARCH SE ADD KERO PHIR BANAO": the web search comes first, then the code.
3. The virus check of attachments: "LIFETIME RAHY GA YEH LEKIN DISTUB NAHI". It stays for ever and no feature may disturb it.
4. The approved demo looks come in their turn (3c.4). "BUSINESS PRO KE COLOURS SE MAIN MUTMIN NAHI HOON": Business Pro gets new colours that Claude proposes in its turn, a little below Premium and far above Business. The other packages stay as they are: "BAKI PACKAGES SE BHUT HAPPY HOON".
5. Currency: "CURRENCY DUNIYA KI TOP KI HOGI SARI". All the top currencies of the world; the customer picks his own; what he does with it is his matter; no conversion by us.
6. Cards: "CARDS PACKAGE KE UPDATE KERO", now, before SQL E293. The database follows with E293, which must carry every changed line (gate CARD CHANGES 30DEC).
7. The card swung like a hanger under the cursor: "STABLE LAGAY".
8. ANEXOChat: "KOI BHI CHEEZE EQUAL NAHI HAI". One list, the same lines in the same order on all four company cards.
9. SA-7: "NO CODES" for now. It starts on his word.

## HIS DECISION, 30 Dec 2026 12:20 PKT (with a photo of the setup card over the Max dashboard)
"YEH BADA FEATURE HAI ZARUR LEKIN YEH WRONG APPROARCH HAI, MAX KA BAKI SAB PACKAGES KA OPEN HOTA HAI YEH CARD EK DUM SAMNE ATA HAI YEH NAHI ANA CHAIYE HAIN YEH FEATURE JIS SE REALTED HAI WAHAN AYE GA". No card ever opens by itself over a person's work, on any package. Every feature stands on the page it belongs to.

## HIS DECISIONS, 30 Dec 2026 12:43 PKT (the newest word; word for word in docs/claude/CHAIRMAN-FAISLE-30DEC-1243.md)
1. His income: only the subscription, "User ke zariye AUR POLAR MERA PAYMENT KE MAMALA DEKHTA HAI". Polar handles his payments.
2. SQL E293: "DUNIYA KI ADVANCE SQL LIKHI JAYE GI". The primary way is the plain file as before E290: "PRIMARY TARTEEKA INTACT RAHY GA E290 SE PEHLE JAISE SQL LIKHI JATI THI ROUTINE MAIN". The E290 form only when a file really does not run.
3. Two people writing one quote together, Premium and Max: "MERI HAAN HAI".
4. Move-in by our team: "FUTURE KA HAI LAUNCH KE BAAD KI BAAT HAI". He decides after he sees how the product is received.
5. The virus check stays for ever, on the same road: kernel in the browser, both signatures, WebTransport, Rust, Tokio.
6. Currency: "SETTINGS MAIN CURRENCY KA OPTION HOGA WOH OPT KARAY GA CRM PE WOH SHOW HOGA". The company picks its currency in Settings and the CRM shows it.
7. Role, company name, receipts done by the company itself: "LEKIN DUNIYA KA ADVANCE SYSTEM WORKING".
8. Promises and playbooks: "PHASE 3c.5 RAKH LO AGAR YEH AVAILABLE HAI". The number was free; the phase is 3c.5.
9. Google and Microsoft files: "AUTH WALAY PHASE MAIN BHUT KUCH ANA HAI". He raises it himself.
10. hello@: "JAB HUB KA MAILBOX BANAYE GA".
11. The install screen: "YEH AJJ KE BAAD MUJHE FAILED AUR ERROR WALI LINES NAHI DEKHAY ... AGAR WEB PULL FAILED HAI TOH WOHI AYE GA FAILED WAJA AYE GI AGAR WEB INSTALL SAHI HUWA HAI TOH WEB INSTALL SUCESS AYE GA". The screen says WEB INSTALL SUCCESS, or WEB INSTALL FAILED with the reason. A side matter that does not touch the website is named calmly and Claude reports it to him in words; it is never hidden from him.
12. "NO CODES KAAM HOGA SHAAM KO TARTEEB SE": after this record no code until the evening, then in the order, on his start word.

## HIS DECISION, 30 Dec 2026 12:54 PKT (the movement of the cards; replaces item 7 of the 12:11 list)
"MUJHE LIKE KERTA HOON CARD KA HLNA LEKIN 7 DEEGREE ZEDIA THA IS KO MUNASIB KERO CARD HILAY LEKIN MUNASIB MAZA AYE. SIRF FIX KERO AUR HER PAGE PE JAHAN PE CARDS HAIN LANDING PAGE PE BHI". The cards of every public page move gently under the cursor, by one rule (src/lib/card-tilt.ts). The rest of the work waits for the evening.

## HIS DECISION, 30 Dec 2026 13:20 PKT (the price cards)
"MUJHE SAAF SUTHRA PRICE CARD CHAIYE HAIN ANEXOHAT KE FEATURES REPO MAIN LIKHE HAIN WAHAN YEH LIKHO PRICE CARDS PE SE HATAO". ANEXOChat stands on no price card and in no price table row until P11; its full list is in docs/claude/ANEXOCHAT-STANDALONE-PACKAGES-PLAN-13DEC.md. For the rest of the price page he asked for advice; nothing of it is decided or in code until his yes (docs/claude/PRICE-PAGE-ADVICE-30DEC.md).

## HIS DECISION, 30 Dec 2026 20:11 PKT (cards, matrix, core rules, last code; word for word in docs/claude/CARD-LIVE-AND-CORE-RULES-LAW-30DEC.md)
"USI WAQAT ADD HOGA PACKAGE CARD PE LEKIN HER FEATURE ADD KER KE CLUSTER YANI BAHARA HUWA NAHI DEKHNA HAI SIRF WOH JO MOAT LAGAY GAY". "COMING SOON WALAY SAB BANAY GAY UN KO LIVE WORKING WIRE KERNA QANOON HAI". A card takes a feature only when it is seen working live and sets us apart; the matrix takes every working feature; every Coming soon is built and seen live. The gate decides by the core rules of docs/claude/CORE-RULES.json.
