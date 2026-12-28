# Founder, Hub, Awam: each matter on its own side (his word, 28 Dec 2026 08:29 PKT, STANDING)

His words: "YEH AGAR AWAM SE RELATED MAMLA KA HAI JO KE HUB NE DEKHNA HAI TOH YEH HUB MAIN JAYE GA FOUNDER KA TALUQ NAHI HAI YEH OLD PLAN KA HISA THA TAB MAINAY DEKHNA THA LEKIN AB YEH HUB DEKHTA HAI. JO GENIUNLY FOUNDER SE RELATED HAI WOH FOUNDER MAIN JAYE GA BAKI JO FOUNDER SE RELATED NAHI HAI WOH HUB MAIN JAYE GA AWAM KA AWAM SIDE PE JAYE GA, YAAD RKAHO."

Rule: a matter of the customers (companies, their switches, a look into a customer account, customer mailboxes, Move-In, CRM switch, support replies, storage, health, speed, admin) is the Resolution Hub's work and goes into Hub code (commandcenteros.anexomail.com). Only what is genuinely the founder's own (his company overview, his revenue, his AI product and its credits, his own Leo drafts) goes into founder code. The customer's own screens stay on the awam side. Code is never mixed.

## The 30 old founder Bun doors, sorted (Claude's sorting, put to him)
### Founder side (6)
| Door | Old Bun file |
|---|---|
| GET /api/founder/ai/credits/overview | ai-credits.ts |
| GET /api/founder/overview | founder.ts |
| GET /api/founder/ai-agents | founder.ts |
| GET /api/founder/ai-mail | founder.ts |
| POST /api/founder/ai-mail/approve | founder.ts |
| GET /api/founder/revenue/overview | revenue.ts |

### Hub side (24)
| Door | Old Bun file |
|---|---|
| GET /api/founder/admin/overview | admin.ts |
| GET /api/founder/support/replies | billing-support.ts |
| POST /api/founder/support/replies/:id/replied | billing-support.ts |
| GET /api/founder/crm/state | crm.ts |
| POST /api/founder/crm/toggle | crm.ts |
| GET /api/founder/mailboxes | founder.ts |
| POST /api/founder/mailboxes/provision | founder.ts |
| GET /api/founder/glitch/health | glitch.ts |
| POST /api/founder/movein/transition | movein.ts |
| POST /api/founder/movein/schedule | movein.ts |
| POST /api/founder/movein/arm | movein.ts |
| POST /api/founder/movein/mailbox | movein.ts |
| POST /api/founder/movein/dns | movein.ts |
| POST /api/founder/movein/runbook | movein.ts |
| POST /api/founder/movein/exception | movein.ts |
| POST /api/founder/movein/rollback | movein.ts |
| POST /api/founder/movein/invoice | movein.ts |
| GET /api/founder/org/state | org.ts |
| GET /api/founder/org/list | org.ts |
| POST /api/founder/org/kill-switch | org.ts |
| POST /api/founder/org/impersonate | org.ts |
| GET /api/founder/perf/overview | perf.ts |
| GET /api/founder/storage/volumes | storage.ts |
| POST /api/founder/storage/volume | storage.ts |

State 28 Dec 2026 08:3x: the first founder deck (server/founder/src/deck.rs + SQL E288) carried all 30 before this word; it is kept on the branch wip/k113c and is NOT installed. Next: the founder deck shrinks to the founder side only, and the Hub side gets its own Hub doors (Hub SQL AD, Control Plane, Hub engine, kernel check). K11.3.C is not complete until both are in code.
