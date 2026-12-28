import { describe, expect, test } from "bun:test";
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";

// K11.3.C C-2 (28 Dec 2026): founder hooks live only in src/lib/founder-*.ts; no awam file may import them, and no awam library may name a founder door.
const walk = (d: string): string[] => readdirSync(d).flatMap((f) => { const p = join(d, f); return statSync(p).isDirectory() ? walk(p) : /\.tsx?$/.test(f) && !f.includes(".test.") ? [p] : []; });
const files = walk("src");

describe("founder code stays out of the awam code", () => {
  test("only founder files import a founder module", () => {
    const bad = files.filter((f) => !/founder/i.test(f) && /from "@\/lib\/founder-(security-platform|settings|integrations|analytics|org|crm|revenue|admin-center|perf|movein|release)"/.test(readFileSync(f, "utf8")));
    expect(bad).toEqual([]);
  });
  test("no awam library names a founder door", () => {
    const libs = ["security-platform", "settings", "integrations", "analytics", "org", "crm", "revenue", "admin-center", "perf", "movein", "release", "billing-platform", "mail", "calendar", "signin", "api"];
    for (const l of libs) expect(readFileSync(`src/lib/${l}.ts`, "utf8")).not.toContain("/api/founder");
  });
});
