# Lovable mistakes fixed on the Chairman's word (awam, every package)

His standing word (24 Dec 2026 01:56 PKT): "LOVABLE WALI KO SUPERSEED KERO LOVABLE WALI MISTAKES KO SARAY PACKAGES KE LIYE BANAO
TAKAY YEH LOOPHOLE YEHI PE BANDH HO JAYE ... YEH REPEAT NAHI HO ... YEH BUN SE HATA DO RULE 52 KI ADVANCE TECHNOLOGY PE LE JAO".

RULE FOR EVERY CLAUDE: a Lovable mistake is never patched quietly. It gets a row here AND a row in the database register
public.lovable_fixes268 (append-only, SHA-256 AND SHA-512 of the old thing), and a wall so it can not come back.

| # | Area | What Lovable did | Fix on his word | Wall that stops a repeat | Date |
|---|---|---|---|---|---|
| L-1 | Settings > Workspace, every package | sql/phase23_settings.sql seeded "Require two-factor for everyone" (workspace.enforce_mfa) into the one settings list every package reads. No code enforced it, so every customer was promised a second factor that his 10 Nov 2026 law (no 2FA in awam) forbids. | SQL E268: the row is moved whole to setting_defs_superseded268 (kept, never deleted), "Require passkey for every sign-in" (workspace.require_passkey) stands in its place, every earlier choice carried over once. Settings now answered ONLY by the Rust setx engine (signed settings. area, WebTransport first, signed HTTP/3); the old Bun /api/settings router answers 410 moved_to_rust (file kept, never run). | setting_defs_guard268 (ENABLE ALWAYS) refuses the old key and any setting that offers a second factor (two-factor, 2FA, MFA, TOTP, authenticator code, one-time code); DDL guard; CHECK_E268; test src/lib/lovable-fix-settings.test.ts. | 24 Dec 2026 |
