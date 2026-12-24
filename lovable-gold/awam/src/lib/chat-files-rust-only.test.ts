// P7.1 (P7 wave D): the file engine is Rust only. The browser never asks the retired Bun road, chunks go WebTransport first
// with HTTP/3 as the fallback, and the screen carries no technology word.
import { describe, expect, test } from "bun:test";
import { readFileSync, existsSync } from "node:fs";
import { fileRoadChip, fileRoadWords } from "./chat-files-road";

const src = readFileSync(new URL("./chat-files.ts", import.meta.url), "utf8");
const code = src.replace(/\/\*[\s\S]*?\*\//g, "").replace(/^\s*\/\/.*$/gm, "");

describe("P7.1 file engine is Rust only", () => {
  test("no call to the old Bun road and no chatCall fallback", () => {
    expect(code.includes("/api/chat/file")).toBe(false);
    expect(code.includes("chatCall")).toBe(false);
    expect(code.includes("bun-fallback")).toBe(false);
  });
  test("chunks: WebTransport first, HTTP/3 second, download Rust", () => {
    expect(code).toContain("/wt/filechunk");
    expect(code).toContain("`${BASE}/file/chunk`");
    expect(code).toContain("`${BASE}/file/download?${q}`");
    expect(code.indexOf("session.wt.createBidirectionalStream")).toBeLessThan(code.indexOf("`${BASE}/file/chunk`"));
  });
  test("the old Bun file router is unmounted and the file is archived", () => {
    expect(existsSync(new URL("../../server/routes/files.ts", import.meta.url))).toBe(false);
    expect(existsSync(new URL("../../lovable-gold/awam/server/routes/files.ts", import.meta.url))).toBe(true);
    const bun = readFileSync(new URL("../../server/anexochat.ts", import.meta.url), "utf8");
    expect(bun.includes('from "./routes/files"')).toBe(false);
    expect(bun).toContain("moved_to_rust");
  });
  test("plain words on screen, no technology word", () => {
    for (const r of ["webtransport", "http3", "offline"] as const) {
      const w = fileRoadWords(r) + " " + fileRoadChip(r);
      expect(/WebTransport|QUIC|HTTP|Rust|Bun/i.test(w)).toBe(false);
    }
  });
});
