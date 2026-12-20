# Hetzner Storage Box: important notes (his order, 20 Dec 2026 06:28 PKT)

His words: "STORAGE BOX MAIN LE JAO LEKIN YEH SERVER SE DIRECTLY CONNECTED HO. JAB MERE PASS PAISE AYE GAY USER AYE GA MAIN STORAGE BOX KO BADA KER LUN GA. ABHI 1TB MEMORY HAIN BAAD MAIN YEH 20TB TAK LE SAKTAY HAIN. ABHI 5TB PE NAHI SHIFT HO RAHA HOON KYON KE ABHI USER NAHI HAI. BAAD MAIN KERUN GA. YEH HETZNER NE BOLA HAI REPO MAIN IMPORTANT KE LIYE LIKHO."

## Today
- Box: BX11 "ANEXOMAIL WORKSPACE", u659696@u659696.your-storagebox.de, SSH port 23, 1 TB.
- Directly connected to his server: the server's own key (/etc/anexomail/org-witness-b.key) logs in over SSH port 23, the box host key is pinned in /var/lib/anexomail-org-witness-b/known_hosts (nothing trusted on the fly). No mount and no outside company in between.
- Used by: witness b (copy of its journal and heads) and, from 20 Dec, the older program install copies moved by docs/cursor-work/server/bak-move-box.sh (folder anexomail-bak-move/<server name>/ on the box, with a list of every moved file, its size and SHA-256).

## Growth (his plan, not now)
- He grows the box when paying users come: 5 TB later, up to 20 TB. Not moving to 5 TB now because there are no users yet.
- Rescale: the plan can go up or down at any time (down only when the used space fits the smaller plan).

## What Hetzner told him (his paste, kept as he gave it, facts from Hetzner, not tested by Claude)
- 100 sub-accounts per box: each user can get his own sub-directory and his own username / host name (uXXXXX-subX.your-storagebox.de), like per-user storage.
- Each sub-account can be set read-only.
- Every plan: unlimited traffic, 10 concurrent connections, no minimum contract.
- Limitation: no web interface. A web UI, share links and collaboration must be our own frontend that talks to the box over its protocols (SFTP / SMB / WebDAV). Only WebDAV and SMB can be mounted.
- Hetzner also offers Storage Share (web interface, user accounts with quotas, share links, automatic backups) but it has NO SSH. Not chosen; noted only because Hetzner named it.

## Rules that stay
- Only Caddy, Namecheap (his hands), Hetzner and his own Rust. No other vendor.
- Nothing on the box is deleted by a Claude script. The 10 concurrent connections limit: Claude's scripts use one reused SSH connection.
