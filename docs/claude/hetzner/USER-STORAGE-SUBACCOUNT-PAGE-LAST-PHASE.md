# Per-user storage page: the LAST phase of the awam blueprint (his word, 20 Dec 2026 06:48 PKT)

His words: "YEH KAAM SAB SE END PE HOGA JAB SARAY PACKAGES GREEN HO KE USER KE LIYE WEBSITE READY HOGA PHIR HER PACKAGE MAIN YEH KER DAI GAY."

## When
Only after every package is GREEN and the website is ready for the user. Then it is done package by package. Nothing of it is built before that. No new phase number: it is the last item under the existing blueprint (rows 10 and 11 section, "Last item").

## What Hetzner told him (his paste, kept as given; facts from Hetzner, not tested by Claude)
- Each user can get a Storage Box sub-account: its own host name `uXXXXX-subX.your-storagebox.de`, its own user name `uXXXXX-subX`, its own password (set at creation, reset in the Console under Actions > Reset password), access only to its own sub-directory, optionally read-only. 100 sub-accounts per box.
- The three details a user needs: host, user name, password.
- Protocols: WebDAV (https://uXXXXX-subX.your-storagebox.de), SFTP (port 22, always on), SMB (needs SMB Support switched on). Only WebDAV and SMB can be mounted as a drive.
- A user outside the server's own network needs External Reachability switched on for the box (Console > Storage Boxes > the box > Actions > Change settings).
- No web interface on the box: the page, share links and collaboration are our own frontend over SFTP / SMB / WebDAV.
- Console path: Storage Boxes > the box > Subaccounts tab > Create subaccount.

## What the page will be (design, not code)
- In the AnexoMail app, a storage page where the user sees and uses the three details for his own sub-account (host, user name, password shown once at creation or reset), with the read-only option where the package says so.
- Created per package once the package is GREEN; one sub-account per company or user as the package decides.
- The passwords are never stored in plain text by us and never printed in logs, replies or records.

## Rules
Rule 52 combo applies when it is built; mobile 390, tablet 820 and laptop 1200+ look is part of GREEN; his own word decides every step. Gate id BL-AWAM-HETZNER-LAST-1.
