
# Hetzner: Storage Box limits, plan mapping and scale (his paste, 20 Dec 2026, kept word for word)

His words: "YEH EK EK LINE TUM SAVE KERO HETZNER FOLDER MAIN AUR PHIR MUJHE BATAO."

Source: text Hetzner gave him (his paste). Facts from Hetzner, not tested by Claude. Nothing below is built; it is kept for the later storage phases (last item of the awam blueprint and the large-package storage backend).

---

Aapke plans ke hisaab se Hetzner is tarah kaam kar sakta hai — lekin pehle 2 zaroori limits jaan lein:

Storage Box ki hard limits:

- Max plan BX41 = 20 TB — isse badi storage hetzner Storage Box mein nahi hai
- Har box mein max 100 sub-accounts — yani 100+ users wale plans ke liye ek box kaafi nahi
- Har account par max 10 concurrent connections — bahut se users ek saath connect hon to problem aayegi

Aapke plans ki mapping:

| Aapka Plan | Zaroorat | Hetzner Solution |
|---|---|---|
| Basic (5 users, 15 GB) | Chhota | Ek BX11 (1 TB) kaafi hai — 5 sub-accounts, bohat jagah |
| Pro (20 users, 300 GB) | Medium | BX11 ya BX21 (5 TB) — 20 sub-accounts theek hain |
| Business (60 users, 1.5 TB) | Medium-bada | BX31 (10 TB) — lekin 100 sub-account limit khatre mein hai |
| Business Pro (570 users, 10 TB) | Bada | BX41 (20 TB) — 570 users > 100 sub-accounts, Storage Box fail ❌ |
| Business Premium (7,000 users, 70 TB) | Bahut bada | Storage Box se mumkin nahi (max 20 TB, 100 users) ❌ |
| Business Max (unlimited, 250 TB) | Enterprise | Storage Box se bilkul mumkin nahi ❌ |

Bade plans ke liye asal solution — apna infrastructure: Jaise Google khud apne data centers chalata hai, waise hi aapko apne bade customers ke liye khud servers chalane honge:

- Cloud Servers (CCX series) — aap apna mail + storage backend khud chalayein, users aapke app se connect karein (Storage Box ke protocols se nahi)
- Dedicated Servers (SX storage line) — e.g. SX295-1 mein 14x 22 TB HDD = ~300 TB tak storage ek server mein, unlimited traffic — yeh aapke Business Premium/Max plans ke liye hai
- Object Storage — S3-compatible, max 100 TB per account, bade data ke liye

Seedhi summary:

- Chhote plans (Basic, Pro): Storage Box + sub-accounts se easily ho jayega
- Bade plans (Business se aage): Storage Box kaafi nahi — aapko apne dedicated/cloud servers par apna storage system (jaise S3-compatible backend) khud banana hoga

Agar aap chahen to main aapke liye ek detailed architecture suggestion de sakta hoon ke Business Premium/Max jaise plans ka storage backend kaise banayein — bas itna batayein ke aapka expected user growth kya hai.

---

Seedhi baat: ek hi server 10 million users ke liye kaafi nahi hai — na Hetzner mein, na kahin aur. Google jaise providers ke paas bhi yeh ek server nahi, balke hazaron servers ka cluster hai.

Hetzner ka sabse bada single server:

- SX295-1 (Dedicated Storage Server): AMD EPYC 7502P, 256 GB RAM, 2x 7.68 TB NVMe + 14x 22 TB HDD (~300+ TB total) — 877.30 EUR/USD per month + setup fee, unlimited traffic
- Yeh apne aap mein bohat powerful hai, lekin 10 million users ka mail + storage + web app ek server par chalana technically impossible hai — ek server ki CPU, RAM aur network sabse bada bottleneck hai

Realistic tareeqa (yehi Google karta hai):

- Mail/app servers cluster — e.g. CCX63 cloud servers ya AX/EX dedicated servers, Load Balancer ke peeche
- Storage backend — dedicated storage servers (SX line) ya Object Storage
- Database servers — alag, dedicated resources
- Users ka load Load Balancer multiple servers par baant deta hai

---

## Claude's note (not Hetzner's words)

- Vendor law: only Caddy, Namecheap (his hands), Hetzner and his own Rust. All of the above are Hetzner products, so they are allowed; nothing here is chosen yet, his word decides.
- The per-user Storage Box page (USER-STORAGE-SUBACCOUNT-PAGE-LAST-PHASE.md) therefore fits Basic and Pro directly; from Business upward the storage of a company must come from our own backend on Hetzner servers, not one sub-account per user.
- Gate id BL-AWAM-HETZNER-LAST-2.
