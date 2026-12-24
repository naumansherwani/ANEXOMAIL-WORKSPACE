# Settings Center: who gets what, by package (his 24 Dec 2026 05:55 word)

> The MASTER table of everything built for Max, by package, is `docs/claude/AWAM-MAX-FIRST-PACKAGE-TABLE-24DEC.md` (24 Dec 2026 07:26 word). This file keeps the 30 Settings rows.

His words: "YEH CODES MAX KE BAAD MAIN PREMIUM KO JAYE GAY ... TABLE ... KAUN SE FEATURES KIS PACKAGE KO JAYE GAY ... MAX PACKAGE SE SHURU
KERO KYUN KE YEH SAB SE ADVANCE AUR PURI WEBSITE HAIN ... JAB YEH 100% GREEN HOGA PHIR BAKI PACKAGES KO USE KE HISAB SE ENDPOINTS,
RESTICTIONS GATES ENTRY YA NO ENTERY DAI GAY ... PACKAGE CARD SE MATCH KERO FOOTER KE VAADA SE MATCH KERO."

How to read it:
- Today every row below is built for **Business Max** (scope `max` in SQL E270, Rust doors `settings.center*`).
- The other columns are the PLAN for P10 (restrictions last). His word decides each line before it is enforced.
  Enforcement will be one place each: SQL `package_entitlements230` / plan list, the Rust door refusal, and the screen gate in
  `src/lib/plan-surface.ts`. Nothing is enforced for the other packages yet.
- HAAN = gets it, NAHI = does not, "own page" = the package already has its own older settings page for this.
- Card = the line on the package card (`src/lib/plans.ts`); Footer = the promise line in `src/components/site/SiteFooter.tsx`.

## The table

| # | Feature (Settings Center) | Basic | Pro | Business | Business Pro | Premium | Max | Card / footer it matches |
|---|---|---|---|---|---|---|---|---|
| 1 | Your name, photo link, language | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | every package |
| 2 | Undo send seconds | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | Basic card: "undo send (30s)" |
| 3 | Send confidence check | NAHI | HAAN | HAAN | HAAN | HAAN | HAAN (built) | plan list |
| 4 | Device clock check against our server | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | Footer: signed answers need a right clock |
| 5 | Time zone automatic, ask on travel, manual zone | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | Calendar section of every card |
| 6 | **Your city and area, found by itself; Detect my city** (24 Dec 05:55) | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | Calendar section |
| 7 | **Time format: Automatic, 12 hour, 24 hour, with the real time shown** (24 Dec 05:55) | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | Calendar section |
| 8 | Home clock when away, extra time zones (3), world clock | NAHI | HAAN | HAAN | HAAN | HAAN | HAAN (built) | Pro calendar lines |
| 9 | Date format, week start, reminders in local time | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | Calendar section |
| 10 | Focus with allowed people, focus by time or meeting, one mailbox in Focus, repeat senders | NAHI | NAHI | HAAN | HAAN | HAAN | HAAN (built) | proposal |
| 11 | Pause notifications, quiet hours, only VIPs | NAHI | HAAN | HAAN | HAAN | HAAN | HAAN (built, E271 acts) | proposal |
| 12 | Priority mail on top, new mail sound, meeting reminder minutes | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | every package |
| 13 | Security alerts always shown | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | Footer: Passkeys, DBSC |
| 14 | Eye comfort, level, schedule, grey after hours | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built, device only) | proposal |
| 15 | Text size, animation speed, slim sidebar, density, reduce motion | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | every package |
| 16 | Business Max look switches (running light, icon tiles) | NAHI | NAHI | NAHI | NAHI | own look | HAAN (built) | Max only (Premium gets its own skin) |
| 17 | Who opened your account (privacy record) | NAHI | HAAN | HAAN | HAAN | HAAN | HAAN (built) | Footer: hash chains |
| 18 | Privacy tips with Fix it | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | proposal |
| 19 | **Remove location from photos I send (JPEG, PNG, WebP, HEIC, AVIF)** | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | proposal: privacy for everyone |
| 20 | **Remove device details from photos I send** | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | proposal |
| 21 | Read receipts (RFC 8098, own company only) | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built, E271) | proposal |
| 22 | Block tracking pixels | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | every package |
| 23 | Mail key and key directory | NAHI | NAHI | NAHI | NAHI | HAAN | HAAN (built) | Footer: Mail keys, key transparency; matrix L5/L6 |
| 24 | Company: require passkey for every sign-in | NAHI | NAHI | HAAN | HAAN | HAAN | HAAN (built) | Footer: Passkeys |
| 25 | Company: warn on outside recipients, retention window, company footer | NAHI | NAHI | HAAN | HAAN | HAAN | HAAN (built, E271 retention) | Business cards |
| 26 | Setting history with the reason, and a way back | NAHI | HAAN | HAAN | HAAN | HAAN | HAAN (built) | Footer: hash chains |
| 27 | Signed head of the setting history (Ed25519 + ML-DSA-65, RFC 9162 receipt) | NAHI | NAHI | NAHI | NAHI | HAAN | HAAN (built) | Footer: Signatures, Merkle logs; matrix L5 |
| 28 | Safe defaults (drift) and scheduled changes with Cancel | NAHI | NAHI | HAAN | HAAN | HAAN | HAAN (built) | proposal |
| 29 | Find a setting (/ key), meaning line, Reset this tab with dry run, save bar with reason | HAAN | HAAN | HAAN | HAAN | HAAN | HAAN (built) | every package |
| 30 | One switch look (demo v4) | own look | own look | own look | own look | own look | HAAN (built) | Premium and Max never mixed |

## Rules that stay
- No AI anywhere in this table (his 24 Dec 04:30 word: AI is a separate product).
- Premium takes the Max code but its OWN colours and look (never mixed with Max).
- A line on a card or in the footer is a promise: a NAHI here must never be sold on that package's card.
- When Max is 100% GREEN, this table is turned into the P10 entry rules, one package at a time, each with his word.
