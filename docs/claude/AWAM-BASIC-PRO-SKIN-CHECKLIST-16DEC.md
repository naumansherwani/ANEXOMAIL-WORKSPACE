
# Basic and Pro look, checklist (16 Dec 2026)

SIDE: AWAM. Phase BL-AWAM-BPS (under the original P10 AW-PREM look line, no new number).

His word, 16 Dec 2026 03:44 PKT: koi bhi loophole mile auto fix kero; pehle Basic aur Pro ko GREEN karenge kyunke in ke colours alag hain aur un mein yeh demo v2 banega; phir Business aur Business Pro ko GREEN karenge jin ke colours same hain; v2 demo ke codes likho Basic aur Pro ke hisab se.

| Line | What | Gate id | State |
|---|---|---|---|
| BPS-1 | Only Basic and Pro wear the look (isBasicProSkin) | BL-AWAM-BPS-1 | in code |
| BPS-2 | An account with no plan yet ("Choose your plan") keeps the plain look | BL-AWAM-BPS-2 | in code |
| BPS-3 | Basic its own line #3B82F6 > #60A5FA > #BFDBFE and its own blue ground | BL-AWAM-BPS-3 | in code |
| BPS-4 | Pro its own line #8B5CF6 > #A78BFA > #DDD6FE and its own violet ground | BL-AWAM-BPS-4 | in code |
| BPS-5 | AppShell mounts BasicProSkin with one line, the attribute is put back on leave | BL-AWAM-BPS-5 | in code |
| BPS-6 | The coloured rail, phone and chat tiles (planTiled = tiled or basicProLook; the BSK line stays word for word) | BL-AWAM-BPS-6 | in code |
| BPS-7 | The greeting emoji art for Basic and Pro (the BSK and Max line stays word for word) | BL-AWAM-BPS-7 | in code |
| BPS-8 | Colours only, nothing moves, no technology word | BL-AWAM-BPS-8 | in code |

Same structure as the approved demo v2 and the Business look: static dark ground, soft corner and bottom glow, glass cards, the header's bottom line, coloured tiles. Only the colours are each package's own. No widget file, no word, no feature changed.

TESTED (16 Dec 2026): bun basic-pro + business + max + plan-surface + rpc 40 pass 0 fail; browser render of the real CSS at 390 and 1280: tokens applied (Basic #050B1C / #3B82F6, Pro #0B0619 / #8B5CF6), glass card, header line, tile 24 px, 0 animations, no sideways scroll.

GREEN only after his ONE WEB line and my live Chrome look of a Basic and a Pro account (the Pro account pro.buyer2 is signed in in his Chrome; a Basic account waits for his word on the test account name).
