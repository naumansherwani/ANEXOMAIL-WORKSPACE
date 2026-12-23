# Checklist: Lovable fixes and the 24 Dec 2026 micro polish (awam, every package)

| # | Line | Code |
|---|---|---|
| LF-1 | The Lovable two-factor setting is moved out and replaced by the passkey setting | docs/cursor-work/sql/E268_settings_lovable_supersede.sql, docs/cursor-work/sql/CHECK_E268.sql |
| LF-2 | A wall refuses the old key and any second-factor setting for ever | setting_defs_guard268 in E268 |
| LF-3 | Every Lovable fix has a register row with SHA-256 AND SHA-512 | lovable_fixes268 in E268, docs/claude/AWAM-LOVABLE-FIXES-REGISTER-24DEC.md |
| LF-4 | Settings answered only by the Rust setx engine, the Bun router retired | src/lib/settings.ts, server/index.ts |
| LF-5 | Calendar: 4px more room between the clock and the globe, globe on the clock line | src/components/app/calendar/WorldClocks.tsx |
| LF-6 | Org: one quiet line "No domain verified yet. Verify in Domains" when no domain is verified | src/routes/app.org.index.tsx |
