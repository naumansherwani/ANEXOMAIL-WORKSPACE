import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

const raw = readFileSync(new URL("./org-export.ts", import.meta.url), "utf8");
// code only: comments may name the road, the code and the screen words may not
const src = raw.replace(/\/\*[\s\S]*?\*\//g, "").replace(/^\s*\/\/.*$/gm, "");

describe("org export (P7.2 AW-DX)", () => {
  test("ticket comes through the kernel road, never the old Bun route", () => {
    expect(src).toContain('rpc<Ticket>("org.export.ticket"');
    expect(src).not.toContain("/api/org/export");
  });
  test("the download address carries only the one-time ticket, never a bearer token", () => {
    expect(src).toContain("/rpc/org.export.download?t=");
    expect(src.toLowerCase()).not.toContain("bearer");
    expect(src).not.toContain("anexo.session.token");
  });
  test("the ticket shape is checked before it is used", () => {
    expect(src).toMatch(/\[0-9a-f\]\{64\}/);
  });
  test("plain words for every refusal, no technology word", () => {
    for (const k of ["owner_only", "plan_refused", "too_many_exports"]) expect(src).toContain(k);
    expect(src).not.toMatch(/WebTransport|Rust|HTTP\/3/);
  });
});
