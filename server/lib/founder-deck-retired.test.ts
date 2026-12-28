import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { FOUNDER_DECK_RETIRED, founderDeckRetired } from "./founder-deck-retired";

const list = JSON.parse(readFileSync("docs/claude/state/K11-3-C-LIST.json", "utf8")).founder_bun_true as { method: string; path: string }[];
const call = (method: string, path: string) => {
  let status = 0, nexted = false;
  founderDeckRetired({ method, path } as any, { status: (s: number) => { status = s; return { json: () => undefined }; } } as any, () => { nexted = true; });
  return nexted ? "next" : status;
};

describe("K11.3.C: the founder deck doors are closed on the old server", () => {
  test("every one of the 30 answers 410", () => {
    expect(list.length).toBe(30);
    for (const r of list) expect(call(r.method, r.path.replace("/api/founder", "").replace(":id", "2fc0579f-8113-47ea-b116-bb5a8db9202a"))).toBe(410);
  });
  test("other founder doors and the wrong method pass on", () => {
    expect(call("GET", "/release/overview")).toBe("next");
    expect(call("POST", "/overview")).toBe("next");
    expect(call("GET", "/movein/cockpit")).toBe("next");
    expect(FOUNDER_DECK_RETIRED.length).toBe(2);
  });
  test("the ways round it are closed: case, HEAD, double slash, encoding", () => {
    for (const [m, p] of [["GET", "/Overview"], ["HEAD", "/overview"], ["GET", "//org//list"], ["GET", "/%6fverview"], ["POST", "/CRM/Toggle"], ["GET", "/overview/"]] as const) expect(call(m, p)).toBe(410);
    expect(call("GET", "/%E0%A4%A")).toBe(400);
  });
  test("the layer stands before the founder gate", () => {
    const idx = readFileSync("server/index.ts", "utf8");
    expect(idx.indexOf('app.use("/api/founder", founderDeckRetired)')).toBeLessThan(idx.indexOf('app.use("/api/founder", founderGate)'));
  });
});
