# INTEGRATIONS / APP MARKETPLACE: HIS WORDS, WORD FOR WORD (29 Dec 2026 11:18 PKT)
NOTE OF THE REPO: one technology word of his text is banned in this repo by his own 2 Dec 2026 law; where he wrote it, this file says [event call] in brackets (9 places). Every other word is his.

SIDE: AWAM, CRM. STATUS: SAVED ONLY, NOT PLANNED, NOT IN CODE. His order: "YEH SAVE KERO. DISCUSS HOGA JAB KAAM COMPLETE HO JAYE GA."
No Claude starts any of it before that discussion. His text stands below between the two lines, unchanged.

---BEGIN HIS WORDS---
A. One-Click OAuth Connectors (Non-Technical Awam Ke Liye — MS Office, Google, Stripe)

User ko koi API key copy-paste nahi karni paregi, bas ek button dabana hoga:
• Kaise hoga: Aap Microsoft Azure (Entra ID) aur Google Cloud Console mein ek free "OAuth App" register karenge (iska koi bill nahi aata).
• User Flow: User aapke CRM ke Settings > Integrations mein jayega → "Connect Microsoft 365" ya "Connect Google Workspace" par click karega → Microsoft/Google ka login page khulega → User "Allow" karega.
• Backend Magic: Microsoft/Google aapke backend ko ek access_token aur refresh_token dega. Ab jab user CRM se MS Word/Excel file kholega ya OneDrive/Google Drive se doc link karega, toh woh user ke apne MS Office / Google quota par chalega. Aapka bill $0 rahega.

B. BYOK — Bring Your Own Key (AI, SMS, Payment, ya Custom APIs Ke Liye)

Jahan paid APIs hoti hain (jaise OpenAI, WhatsApp API, Stripe, Mailgun), wahan user apni API Key khud dalega:
• User Flow: User aapke UI mein ek form dekhega: "Apni API Key yahan paste karein" (saath mein ek chota "Docs / Guide" link hoga ke key kahan se nikalni hai).
• Backend Magic: Backend us key ko AES-256 encryption ke saath database mein save karega. Jab bhi us user ka workflow chalega, backend database se usi user ki key utha kar API call karega. Sara bill usi user ko jayega.

2. UI Aur Backend Mein Kya Banana Parega? (Step-by-Step)


Layer	Kya Banana Hai?	Kaise Kaam Karega?
Frontend (UI)	Integrations Marketplace Page	Cards bane honge: MS Office 365, Google Drive, Stripe, OpenAI, Custom [event call]. Har card par "Connect" button aur "How to get API Key (Docs)" ka link hoga.
Database	user_integrations Table	Columns: user_id, provider (e.g., ms_office, google), encrypted_credentials (JSON), status (active/expired), updated_at.
Backend (Auth)	OAuth Callback Routes	/api/integrations/{provider}/connect aur /callback routes jo user ko Microsoft/Google bhejenge aur token wapas la kar encrypt karke save karenge.
Backend (Adapter)	Unified Connector Service	Ek single service file jo check karegi ke user ne kaunsa tool connect kiya hai (e.g., MS Office ya Google Docs) aur usi ke token se file open/sync karegi.
Documentation	Self-Serve Help Docs	Har connector ke saath 4-step screenshot guide (e.g., "How to connect your Microsoft 365 in 60 seconds") taake user aapko support call na kare.
 3. MS Office Aur Docs Ko CRM Mein Kaise Chalayein? (Bina License Cost Ke)

* Microsoft Graph API (Free for Developers): Jab user apna Microsoft 365 account OAuth se connect karega, toh aap Microsoft Graph API ke zariye uski Word, Excel, aur OneDrive files ko seedha apne CRM ke deal page par embed aur edit karwa sakte hain. License user ka apna MS 365 account use hoga.
* [event calls] & Custom API Connector (Zapier Style): Ek generic "Custom [event call] / REST API" card bana dein. Awam apni kisi bhi local software ya third-party app ka URL aur Header dalegi, aur aapka CRM event hone par wahan data bhej dega.

Sab Se Bara Faida Aapko Kya Hoga?

1. Zero Variable Cost: Chahe 10,000 users aa jayein aur lakhon docs/APIs chalayein, aapke server par sirf lightweight API calls ka load hoga—koi third-party license bill nahi aayega.
2. No API Rate-Limit Block: Kyunki har user ki apni token/key chal rahi hogi, is liye ek user ke zyada kaam karne se baqi users ka system kabhi block ya slow nahi hoga. yeh feature CRM ke andar hi "Settings > Integrations / App Marketplace" ke naam se diya jata hai—aur har modern CRM (HubSpot, Salesforce, Zoho, Pipedrive) mein yeh bilkul isi jagah hota hai.

Is se aapka CRM ek Open Platform ban jata hai: user ko jo built-in chahiye (AnexoMail, AnexoChat, Video) woh foran milta hai, aur jise apna MS Office, Google Drive, ya koi external API jorni hai woh khud connect kar leta hai—aapko koi bill nahi aata.
CRM Mein Yeh Kahan Aur Kaise Dikhaya Jata Hai? (3 Jagah)
1. Main Hub: `Settings > Integrations` (App Marketplace Page)
Yahan ek clean grid page hota hai jahan sab connectors ke cards hote hain (search aur category filter ke saath):

* Productivity & Docs: Microsoft 365 (Word/Excel/OneDrive), Google Workspace (Docs/Drive)
* Payments & Billing: Stripe, PayPal, Local Bank/JazzCash/PayFast API (BYOK)
* AI & Automation (Optional BYOK): OpenAI / Gemini API Key, Custom [event calls]
* Har Card Par 3 Cheezein:
   1. "Connect" / "Manage" Button (OAuth login ya API key input modal kholne ke liye)
   2. Status Badge (`Connected` green dot ya `Not Connected`)
   3. "Setup Guide / Docs" Link (Taake awam khud padh kar connect kar le, aapki support team par load na pare)

2. In-Context Action: Deal / Contact Page Ke Andar
Sirf settings mein rakhne ke bajaye jahan kaam ho raha ho wahan bhi option dein:

* Misal ke tor par, kisi Deal Page par "Attach / Create Document" ka button ho.
* Click karne par dropdown aaye:
   * Create Native AnexoDoc (Built-in)
   * Attach from Microsoft OneDrive / Word (Agar connected nahi hai toh wahin "Connect MS 365" ka prompt aa jaye)
   * Attach from Google Drive

3. Workflow Automation Builder Ke Andar (Actions)
Jab user `IF/THEN` workflow bana raha ho:

* "IF Deal Won → THEN [Trigger Custom [event call] / Send Data to Connected App]"
* Yahan user apni kisi bhi external app ki API/[event call] URL daal sakta hai.

Sab Se Best Strategy Aapke Liye
Apne CRM ke sidebar mein niche "Apps / Integrations" ka ek icon rakhein. Wahan do tabs banayein:

1. Native Apps (Included Free): AnexoMail, AnexoChat, AnexoVideo, AnexoDocs (Yeh pehle se ON honge—aapka main selling point).
2. Connect Your Own (BYOK / OAuth): MS Office 365, Google Drive, Stripe, Custom [event calls] (Jise chahiye woh apna account khud jore, zero cost to you).

Is tarah user ko yeh bhi ehsaas hota hai ke use 4 mehnge tools free built-in mil rahe hain, aur saath hi aazadi bhi hai ke woh apna MS Office ya koi aur API khud connect kar sakta hai.Apne `Settings > Integrations / App Marketplace` ko 5 main categories mein baantein—is se local (Pakistan) aur international dono clients ko unki zaroorat ke har tool ka one-click ya BYOK (Bring Your Own Key) option mil jayega, aur aap par ek rupay ka bhi API bill nahi aayega.
Aapke paas AnexoMail, AnexoChat, Video, aur Live Docs pehle se built-in hain, is liye Marketplace mein sirf woh connectors rakhein jo clients ke existing files, payments, aur external systems ko aapke CRM se joren:
1. Productivity & Cloud Docs (OAuth — Free for You)
Clients ke paas purani files aur sheets pehle se hoti hain; unhein import/attach karne ke liye yeh 2 sab se zaroori hain:

* Microsoft 365 (Word, Excel, OneDrive): Microsoft Graph API ke zariye client apne MS Office documents CRM ke deal page par khol aur edit kar sakega (client ka apna MS license use hoga).
* Google Workspace (Docs, Sheets, Drive): Google Drive se proposals, spreadsheets, aur folders link karne ke liye.

2. Payments & Invoicing (BYOK — Client Apni Key Dalega)
Invoices aur quotes ki payment direct client ke bank/merchant account mein jaye, is liye local aur global dono gateways rakhein:

* Global Gateways: Stripe aur PayPal (International clients ke liye; user apni `Publishable Key` aur `Secret Key` dalega).
* Local Pakistan Gateways (Bada Advantage): PayFast, Safepay, JazzCash, aur EasyPaisa Merchant API (Local Pakistani businesses ke liye yeh sab se bada selling point hoga).

3. Communication & Marketing Channels (BYOK — Client Apna Account Jorega)
Jahan client ko bulk ya official messaging chahiye:

* WhatsApp Cloud API (Official Meta): Client apna Meta Business `Phone Number ID` aur `Access Token` dalega (bill seedha client ke Meta account par jayega).
* SMS Gateways (Local + Global): Twilio (Global) aur Jazz / Telenor / Zong Corporate SMS API ya Branded SMS Pakistan (Local OTP aur alerts ke liye).
* Custom SMTP / Mailgun / Amazon SES: Agar koi client AnexoMail ke ilawa marketing bulk emails ke liye apna SMTP server lagana chahe.

4. AI & Smart Add-ons (100% Optional BYOK)
Aapka core CRM bina AI ke chalta hai, lekin jo client AI summaries ya email drafting chahe, woh apni key laga le:

* OpenAI (ChatGPT API)
* Google Gemini API
* Anthropic (Claude API)
(Is se aap AI features bhi de denge aur token ka ek rupay ka bill bhi aap par nahi aayega).

5. Automation, Accounting & Universal Connectors (Sab Se Zaroori)
Har company koi na koi accounting ya custom software use karti hai:

* Accounting Software: QuickBooks Online aur Xero (Invoices aur paid deals auto-sync karne ke liye).
* Lead Capture: Facebook / Meta Lead Ads (FB ads se aane wali leads seedha CRM pipeline mein girein) aur WordPress / Elementor Form Connector.
* Universal Connectors (Sab Ke Baap):
   * Custom [event calls] (Incoming & Outgoing): Kisi bhi external software se data lene ya bhejne ke liye.
   * REST API Keys & Developer Docs: Taake kisi company ka apna developer aapke CRM ko unke ERP ya POS se khud jor le.
   * Zapier / Make (Integromat) [event call]: Is ek connector ke zariye client khud hi aapke CRM ko 5,000+ apps se jor sakta hai.

UI Mein Kaise Dikhayein? (Simple Layout Tip)
Marketplace page ke top par 2 Tabs rakhein:

1. Built-in by Anexo (Active & Free): AnexoMail, AnexoChat, AnexoVideo, AnexoDocs (In par "Included" ka green badge laga ho taake client ko aapki asli value nazar aaye).
2. Connect Your Own Apps (BYOK / OAuth): Upar wali 5 categories ke cards, jin par "Connect" button aur saath mein "Setup Guide" ka link ho.

Aap in mein se pehlay phase (MVP) mein kin 4–5 connectors ko launch karna HAI. YEH EK EK LINE REPO MAIN LIKHO JAISE HAIN WAISYE LIKHO AUR YEH SAVE KERO. DISCUSS HOGA JAB KAAM COMPLETE HO JAYE GA. CLAUDE JO CODES LIKHE HAIN USE KO INTACT RAKHO CODES CONTINOUE KERO
---END HIS WORDS---

## TO DISCUSS WITH HIM (Claude's notes, not his words, nothing decided)
1. Parts of this text differ from his own earlier final decisions: WhatsApp and SMS never, Stripe data never, no AI in the awam product, client money goes straight to the company's own bank (29 Dec 06:23), no business with outside vendors (13 Nov). His word is needed on which one stands.
2. Three pieces already exist in the uncommitted CRM work: API keys, event calls to the company's own systems, and web forms.
3. The first 4 or 5 connectors are his choice.
