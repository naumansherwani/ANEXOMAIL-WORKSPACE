// 24 Dec 2026, his words: the Lovable "Require two-factor for everyone" row is superseded for every package (SQL E268),
// settings are answered only by the Rust engine, and two micro polish fixes (calendar globe room, Org empty proof line).
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

const read = (p: string) => readFileSync(new URL(`../../${p}`, import.meta.url), "utf8");

describe("Lovable two-factor setting superseded, settings on Rust only", () => {
  test("E268 moves the old row out, puts the passkey row in and walls the way back", () => {
    const sql = read("docs/cursor-work/sql/E268_settings_lovable_supersede.sql");
    expect(sql).toContain("'workspace.require_passkey', 'workspace', 'Require passkey for every sign-in'");
    expect(sql).toContain("delete from public.setting_defs where key = 'workspace.enforce_mfa'");
    expect(sql).toContain("enable always trigger setting_defs_guard268");
    expect(sql).toContain("lovable_fixes268");
  });
  test("the awam settings screen asks only the Rust doors (no Bun road)", () => {
    const s = read("src/lib/settings.ts");
    // K11.3 (28 Dec 2026): stricter, the old path is not even written any more.
    expect(s).toContain("const get = <T>(procedure: string, input?: unknown) => rpc<T>(procedure, input);");
    expect(s).toContain("const post = <T>(procedure: string, body: unknown) => rpc<T>(procedure, body);");
    expect(s).not.toContain("/api/settings");
    expect(read("server/index.ts")).toContain('app.use("/api/settings", (_req, res) => { res.status(410)');
  });
  test("no awam screen offers a second factor setting", () => {
    expect(read("src/routes/app.settings.workspace.tsx")).not.toMatch(/two-factor/i);
  });
});

describe("micro polish of 24 Dec 2026 01:29", () => {
  test("the globe keeps 4px more room after the clock and sits on its line", () => {
    const w = read("src/components/app/calendar/WorldClocks.tsx");
    expect(w).toContain('cn("ml-1 flex items-center gap-1.5", className)');
    expect(w).toContain("inline-flex h-7 min-w-7 items-center justify-center rounded-full");
  });
  test("Org shows one quiet line with a way to Domains when no domain is verified", () => {
    const o = read("src/routes/app.org.index.tsx");
    expect(o).toContain('data-testid="proof-empty"');
    expect(o).toContain('<Link to="/app/domains"');
    expect(o).toContain("No domain verified yet.");
  });
});
