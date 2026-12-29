# AW-HARD-TEST: HIS WORDS, WORD FOR WORD (29 Dec 2026 13:39 PKT). SIDE: AWAM. Five tasks: real tests, package limits, upgrade offers, golden path, polish.

---BEGIN HIS WORDS---
TASK 1: "Juda" features ka real test ==
Har feature ko actually chala ke verify karo, sirf UI pe dekh ke nahi. Har test ka result likho: PASS/FAIL. HER FAIL wala ROOT SE fix karo.

[ ] Duplicate score: wohi contact 2 dafa CSV import karo. Expected: duplicate detect ho, 100 mein se score aaye, merge suggestion aaye.
[ ] Company enrichment: sirf email address daalo, website na do. Expected: company ka naam, industry, size khud bhare.
[ ] Web form embed: form banao, kisi ALAG test HTML page pe embed karo, submit karo. Expected: lead seedha CRM/People mein aaye.
[ ] Offline note: WiFi band karo, contact pe note likho, WiFi on karo. Expected: note sync ho jaye, timeline pe sahi time pe lage.
[ ] Field encryption: koi custom field "sensitive" mark karo, doosre (kam role wale) user se login karke dekho. Expected: woh field nazar na aaye.
[ ] IP allowlist: ghalat IP se login try karo. Expected: block ho, audit log mein entry aaye.
[ ] Round-robin: 5 leads ek saath daalo. Expected: team members mein barabar barabar baten.
[ ] SLA timer: ek deal 7 din idle karo (date backdate karke). Expected: deal laal ho, manager ko alert/mail aaye.
[ ] E-sign: quote banayo, test phone pe kholo, sign karo. Expected: status "signed", CRM record update, notification aaye.
[ ] Payment: test card se payment karo. Expected: invoice paid, record CRM mein auto-update.

== TASK 2: Tier limits enforce karo (pricing page jo waada karti hai woh sach hona chahiye) ==
[ ] Business (60 users): 61st user invite karo. Expected: block NAHI, upgrade prompt aaye ("Business Pro — 570 users, £2,850/month").
[ ] Business: 6th deal stage banane ki koshish karo. Expected: limit message + upgrade prompt.
[ ] Business: 4th web form banane ki koshish karo. Expected: limit message + upgrade prompt.
[ ] Business: 2nd pipeline banane ki koshish karo. Expected: limit message + upgrade prompt.
[ ] Business Pro: 4th pipeline aur 51st automation rule pe same behavior.
[ ] Kisi bhi limit cross karne pe ERROR/CRASH nahi hona chahiye — sirf upgrade screen.

==TASK 3: Upgrade hooks lagao (5 jagah) ==
Jab user limit cross kare, yeh message aaye (niche "Abhi upgrade karo" button ke saath):
- 4th web form: "Business Pro mein unlimited forms hain — £2,850/month, poori company ek price."
- 2nd pipeline: "Business Pro mein 3 pipelines hain."
- 51st automation rule: "Business Premium mein unlimited automation hain."
- Client portal tab pe click (Business/Pro user): "Client portal sirf Business Premium mein — £21,000/month."
- Invoicing/payment button pe click (Business/Pro): "Invoices aur payments Business Premium mein."

== TASK 4: Golden Path — kal subah 15 minute, khud chalna ==
Har kadam pe expected result check karo. Koi FAIL = launch nahi, pehle fix:
1. Naya account signup (passkey) → welcome mail GMAIL INBOX mein aaye (spam nahi)
2. 3 leads daalo → Deals pipeline mein move karo → deal value sahi total ho
3. Ek quote banao → e-sign bhejo → phone pe sign karo → status "signed"
4. Support access: request bhejo → admin approve (passkey) → viewer khula → signed raseed bani → time khatam → viewer band
5. Invoice banao → test payment → CRM record pe "paid"
6. Reports kholo → revenue/win rate numbers step 2-5 se match hon

== TASK 5: UI fixes (polish) ==
[ ] Heartbeat/live pulse SIRF "Today" tab mein rahe. Deals, Forecast, Reports mein live pulse band — "Updated X min ago" + manual refresh dikhe.
[ ] "At risk" / "Slowing" label ke neeche reason likha aaye: "No activity 6 days · last email 22 Dec".
[ ] "4 deals need you today" pe click karne pe wohi 4 deals ki list khule, har deal pe "Kar lo" button.
[ ] Currency formatting standardize: headers mein £210,000, small cards mein £280k — mixed na ho.
[ ] Month labels: "This month / Next month / March" (saal ke bina kabhi confuse na ho).
[ ] Left nav badges (People 4, Calendar 2...) — tooltip mein likho ke yeh kya hain (pending? unread?).
[ ] "Reading your proposal — now": verify karo yeh LINK CLICK tracking hai (accurate + compliant), email open tracking NAHI (Apple fake opens + EU disclosure).
[ ] Thin fonts ka weight thora barhao — projector/light mein parhna mushkil hai. KITNE PHASES KA KAAM HUWA HAI 3HOURS HO CHUKAY HAIN KITNA KAAM HUWA HAI KITNA BAKI HAI CLAUDE JO CODES LIKHE HAIN USE KO INTACT RAKHO CODES CONTINOUE KERO, EK EK LINE READ KERO GATES KO DO. KAAM JALDI COMPLETE KERO 3HOURS LIYE HAIN TUMNE ALREADY. CLAUDE JO CODES LIKHE HAIN USE KO INTACT RAKHO CODES CONTINOUE KERO LOOPHOLES ROOT SE HAMEHSA KE LIYE KHATHAM KERO AUTOFIX LOOPHOLES SYSTEM PERFECT KE KITNE KAREEB HAI
---END HIS WORDS---
