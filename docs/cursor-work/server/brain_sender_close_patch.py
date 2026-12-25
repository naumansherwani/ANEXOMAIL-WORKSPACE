#!/usr/bin/env python3
# K11.1 ATT-42 (his 25 Dec 2026 06:08 word D2: the old Bun sender is closed for every package). Patches the LIVE brain files
# (/opt/anexomail/src/routes/mail.ts and mail-worker.ts) the same way the repo files were changed: the send route answers 410 before it reads
# anything, and the Bun standby worker does not start (the engine worker delivers every queued mail). Prints: same | patched. Exit 3 = markers missing.
import sys
mail_in, worker_in, mail_out, worker_out = sys.argv[1:5]
m = open(mail_in, encoding="utf-8").read()
w = open(worker_in, encoding="utf-8").read()
M_OLD = 'mailRouter.post("/send", async (req, res) => {\n'
M_NEW = M_OLD + '  if (BUN_SENDER_CLOSED) return res.status(410).json({ error: "moved_to_engine", message: "Mail is sent by the engine. Please try again." });\n'
M_DECL = '// K11.1 ATT-42: the old Bun sender is CLOSED for every package; the engine sends every mail.\nexport const BUN_SENDER_CLOSED = true;\n'
W_OLD = 'export function startMailWorker() {\n'
W_NEW = ('// K11.1 ATT-42: the Bun standby worker is CLOSED; the engine worker delivers every queued mail.\nexport const BUN_WORKER_CLOSED = true;\n' + W_OLD +
         '  if (BUN_WORKER_CLOSED) {\n    console.log("[mail-worker] Bun worker closed (K11.1 ATT-42): the engine delivers queued mail");\n    return;\n  }\n')
done_m = "BUN_SENDER_CLOSED" in m
done_w = "BUN_WORKER_CLOSED" in w
if done_m and done_w:
    print("same"); sys.exit(0)
if (not done_m and m.count(M_OLD) != 1) or (not done_w and w.count(W_OLD) != 1):
    print("markers missing: send route %d, worker %d" % (m.count(M_OLD), w.count(W_OLD))); sys.exit(3)
if not done_m:
    m = m.replace(M_OLD, M_DECL + M_NEW, 1)
if not done_w:
    w = w.replace(W_OLD, W_NEW, 1)
open(mail_out, "w", encoding="utf-8").write(m)
open(worker_out, "w", encoding="utf-8").write(w)
print("patched")
