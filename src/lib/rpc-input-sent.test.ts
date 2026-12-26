import { expect, test } from "bun:test";
import { Glob } from "bun";
import { readFileSync } from "node:fs";

/** 27 Dec 2026: nine write actions (end a device's session, block a device, the ownership check and others) gave their data only to the old road's `body`
 *  and nothing to the engine, so the engine answered "session_id is required". A call that has a body must hand it to the engine as the third argument. */
function argsOf(src: string, from: number): string[] {
  const out: string[] = [];
  let depth = 0;
  let cur = "";
  for (let i = from; i < src.length; i += 1) {
    const c = src[i]!;
    if ("({[".includes(c)) depth += 1;
    if (")}]".includes(c)) {
      if (depth === 0) break;
      depth -= 1;
    }
    if (c === "," && depth === 0) {
      out.push(cur);
      cur = "";
    } else cur += c;
  }
  if (cur.trim()) out.push(cur);
  return out.map((s) => s.trim()).filter(Boolean);
}

export function forgottenInputs(src: string): string[] {
  const bad: string[] = [];
  for (const m of src.matchAll(/rpcOrRest(?:<[^(]*?>)?\(/g)) {
    const a = argsOf(src, m.index + m[0].length);
    if (a.length === 2 && /\bbody\b/.test(a[1]!)) bad.push(a[0]!);
  }
  return bad;
}

test("the finder sees a forgotten input and accepts a sent one", () => {
  expect(forgottenInputs('rpcOrRest<X>("a.b", { path: "/p", method: "POST", body })')).toEqual(['"a.b"']);
  expect(forgottenInputs('rpcOrRest("a.b", { path: "/p", method: "POST", body: { x: 1 } }, { x: 1 })')).toEqual([]);
  expect(forgottenInputs('rpcOrRest("a.b", { path: "/p" })')).toEqual([]);
});

test("every engine call that has a body hands it to the engine", async () => {
  const bad: string[] = [];
  let files = 0;
  for await (const f of new Glob("src/**/*.{ts,tsx}").scan(".")) {
    if (f.endsWith(".test.ts") || f.endsWith(".test.tsx")) continue;
    files += 1;
    for (const p of forgottenInputs(readFileSync(f, "utf8"))) bad.push(`${f} ${p}`);
  }
  expect(files).toBeGreaterThan(300);
  expect(bad).toEqual([]);
});
