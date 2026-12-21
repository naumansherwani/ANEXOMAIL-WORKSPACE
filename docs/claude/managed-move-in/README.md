
# MANAGED MOVE IN: THE PRODUCT (PARKED UNTIL AFTER THE AWAM LAUNCH)

> READ FIRST: BUILD-ORDER-APRIL-MAY-2027.md = the ordered build blueprint (P series first, then awam screens, then Hub), research facts, open decisions (his 22 Dec 2026 01:10 word).

PHASE NAME: **MMI-PRODUCT (Managed Move-In product)**. Under the original numbers it carries migrator phase P (order line 8), AW-DX (order row 5) on the awam side and the Hub Managed Move-In lane (R4-11 / B7). No new order number.
STATE: PARKED BY HIS WORD. Nothing of the product below is built. It starts only on his word.
WHEN: after the awam product launch, i.e. **April or May 2027**. Size: **at least 2 months** (his word), Hub software and awam software both.

## His words, 21 Dec 2026 22:42 PKT, one line each (STANDING)

1. "YEH EK EK LINE BLUEPRINT MAIN EK FOLDER BANAO USE MAIN LIKHO MANAGED MOVE IN": this folder.
2. "PHIR USE KE ANDAR HUB KA AUR HAI AUR AWAM SIDE KA HAI JAISE HUMNE PLAN KIYA HAI": HUB.md (Hub side) and AWAM.md (awam side) inside it.
3. "YEH PRODUCT KI SHAKAL BAN CHUKA HAI": Managed Move-In is a product of its own.
4. "LANDING PAGE PE AUR JAHAN JAHAN PE MANAGED MOVIE IN HAI WAHA PE SAB JAGA PE IS KO COMING SOON LIKHO": every customer surface says Coming soon.
5. "YEH MAIN PRODUCT LAUNCH KE BAAD YANI APRIL YA MAY 2027 MAIN BANYE GA YEH SAVE KER LO": built April or May 2027.
6. "YEH MANAGED MOVE IN KA KE UPER CURSOR JAYE GA BLOCK KA NISHAN AYE GA": the blocked cursor on every Managed Move-In item.
7. "IS MAIN MAIL BOX BHI OFFERD HAI WOH BHI UI MAIN BANYE GAY": the Move-In mailbox (the Hub mailbox tied to the case) is built in the UI as part of this product.
8. "YEH KAAM KAM SE KAM 2MONTHS KA HAI YEH HUB SE PE BHI SOFTWARE MAIN CHEEZEIN ADD HOGI AUR AWAM SIDE PE BHI HOGI IS KA SYETEM BANYE GA": at least 2 months, Hub and awam both.
9. "FILHAL IS KA PHASE KA JO KAAM HAI CHOTA SA WOH KER LO": now only the small part (Coming soon everywhere, the records).
10. "ANEXOCHAT PE BHI COMING SOON LIKHO AUR HER BUSINESS PACKAGE PE COMING SOON LIKHO": ANEXOChat is Coming soon too, on every Business package card.
11. "LANDING PAGE PE BHI LIKHO JAHAN JAHAN PE MANAGED MOVE IN HAI AUR ANEXOCHAT HAI COMING SOON KERO YEH CURSOR JAB JAYE GA BLOCK KA SIGN AYE GA": the landing page too, blocked cursor.
12. "ABHI MERA GOAL HAI KE AWAM SIDE KA PURA PRODUCT LAUNCH KERUN PAISA AYE GA PHIR MAIN DUSRI CHEEZEIN KERUN GA": the goal now is the awam launch.
13. "YEH PARKED KER KE AUR P SERIES MAIN JO CHOTAY KAAM HAI JAISE Microsoft 365 ... SIRF YEH KAAM KARAY GAY LEKIN ABHI PEHLE KAAM HAI JO BATYA WOH KERO PHIR BAAD MAIN DISCUSS KERTE HAIN": the small P-series items (the Microsoft app registration question first) are discussed AFTER this step.
14. "HUB SIDE PE KYA BANANA HAI YEH HUB BLUEPRINT MAIN AYE GA, AWAM SIDE PE KYA BANYEGA YEH AWAM BLUEPRINT MAIN ORIGINAL MAIN AYE GA": Hub items in the Hub blueprint, awam items in the original awam blueprint.

## What is already in code and stays (nothing removed)

| Part | State |
|---|---|
| SQL E251 (paid deal opens itself), E252 (answers, plan accept), E253 (signed step receipts), E255 (migrator work queue) | GREEN on his server, kept |
| Rust b5 Move-In doors, G30 migrator (mig_core, mig_imap, mig_mime, mig_run, mig_glue) | installed, kept |
| Customer Move-In page code (app.movein.tsx MyMoveIn, M3 panel, receipts) | kept in the file, unmounted while parked |
| Hub Managed Move-In card M5 (counts only, paid moves only) | GREEN, kept (staff side, internal) |

## The small step done now (21 Dec 2026): Coming soon everywhere

| Surface | What changed |
|---|---|
| Landing page | Hero button, Move-In section, Managed Move-In box button, last button: Coming soon, blocked cursor |
| Top menu | Move in and ANEXOChat: Coming soon, blocked cursor |
| Footer | Managed migration, Move in, the move-in address: Coming soon, blocked cursor (his verbatim order recorded) |
| Plans page | Managed Move-In card (no booking), table rows, ANEXOChat rows, Move-In questions: Coming soon |
| /move-in, /migration | Banner, every booking and quote button closed, the Polar checkout of the four bands closed |
| /anexochat, /anexovideocall | Banner, start buttons closed |
| Every Business package card (landing, Plans, Billing) | ANEXOChat lines grouped under "ANEXOChat · Coming soon", muted, blocked cursor |
| Workspace sidebar ANEXOChat, /app/chat, /app/movein | Coming soon page, nothing opens |

The switch is one list: PARKED_PRODUCTS in src/lib/coming-soon-pure.ts. A product comes back only on his word.

Hub side: HUB.md. Awam side: AWAM.md. The 10-day technical plan written earlier: docs/claude/MOVE-IN-ANEXOMAIL-PLAN-21DEC.md (kept, now part of this product).
