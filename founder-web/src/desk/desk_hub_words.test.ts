import { describe, expect, test } from "bun:test";
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
import { hubWords } from "./desk_hub_words";

describe("no Desk word on a Hub screen (his 28 Dec 2026 09:53 word)", () => {
  test("server names lose the word", () => {
    expect(hubWords("Desk database")).toBe("Hub database");
    expect(hubWords("Desk answer signer (Ed25519)")).toBe("Hub answer signer (Ed25519)");
    expect(hubWords("Admin Desk")).toBe("Resolution Hub");
    expect(hubWords("Inbound mail")).toBe("Inbound mail");
    expect(hubWords("Deskwork")).toBe("Deskwork");
  });
  test("no screen sentence in Hub page code says Desk", () => {
    const bad: string[] = [];
    const walk = (d: string) => { for (const n of readdirSync(d)) { const p = join(d, n); if (statSync(p).isDirectory()) { if (n !== "kernel") walk(p); continue; }
      if (!/\.(ts|tsx)$/.test(n) || /\.test\./.test(n) || n === "desk_hub_words.ts") continue;
      readFileSync(p, "utf8").split("\n").forEach((l, i) => { const s = l.trim(); if (/^(\/\/|\*|\/\*|import)/.test(s)) return;
        for (const m of l.matchAll(/>([^<>{}]*\bDesk\b[^<>{}]*)</g)) bad.push(`${p}:${i + 1}: ${m[1].slice(0, 80)}`);
        for (const m of l.matchAll(/(["'`])((?:(?!\1).)*?)\1/g)) { const t = m[2]; if (/ /.test(t) && /\bDesk\b/.test(t) && !/^[A-Z][a-z]+(Desk|Combobox)/.test(t)) bad.push(`${p}:${i + 1}: ${t.slice(0, 80)}`); } }); } };
    walk(import.meta.dir);
    expect(bad).toEqual([]);
  });
});
