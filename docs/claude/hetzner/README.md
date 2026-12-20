# Hetzner folder (his order, 20 Dec 2026 06:48 PKT)

His words: "YEH JITNI BHI LIST HAI AWAM KE BLUEPRINT MAIN AYE GA AUR YEH HETZNER KE NAAM SE FOLDER BANAO REPO MAIN USE MAIN YEH SAB DALO."

Everything about his Hetzner Storage Box lives in this folder. Nothing here is a new phase number.

| File | What it holds |
|---|---|
| HETZNER-STORAGE-BOX-NOTES-20DEC.md | Box facts (BX11, 1 TB, SSH port 23), his growth plan (1 TB now, 5 TB later, up to 20 TB), Hetzner's notes and the protocol / sub-account steps |
| HETZNER-PLAN-LIMITS-AND-SCALE-20DEC.md | Hetzner text word for word: Storage Box hard limits (BX41 20 TB, 100 sub-accounts, 10 connections), plan mapping per package, large plans on own Hetzner servers (CCX, SX295-1, Object Storage), why one server cannot carry 10 million users |
| USER-STORAGE-SUBACCOUNT-PAGE-LAST-PHASE.md | The per-user storage page (host, user name, password per user) = the LAST item of the awam blueprint |

Standing rules: only Caddy, Namecheap (his hands), Hetzner and his own Rust; no script of Claude deletes anything on the box; the server 1 / server 2 tunnels, /etc, /root, his backups, any src folder, anexvox and his other projects are never touched.

## His rule, 20 Dec 2026 (STANDING)

His words: "VOLUME 40GB HAI AB YEH SERVER MAIN RAKHO BAKI KA DATA STORAGE BOX MAIN NAHI LEKE JAO."

- No more data goes from the server to the Storage Box. bak-move-box.sh is NOT run again unless he says so.
- The 40 GB Volume (/mnt/HC_Volume_107947627, in fstab with nofail) is the place for extra space on the server.
- Anything moved onto the Volume: a read-only look first, then a script with backup and a way back, only on his word. Protected areas (server 1 / server 2 tunnels, /etc, /root, his backups, src folders, anexvox and his other projects) are never touched.
- The box move of 20 Dec is finished and proven: bak-move-verify.sh said 1441 files listed, 1441 OK on the box with the same SHA-256 (16244.7 MB), on both 0, LOST 0.
