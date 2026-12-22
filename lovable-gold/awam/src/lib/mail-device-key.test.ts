// AW-PQC N2: the REAL device wasm file (pinned) makes a key and opens a mail that the ENGINE code locked (vector made by server/rust/pqckey_core.rs).
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { KERNEL_PIN } from "@/lib/kernel/pin.gen";
import { Kernel } from "@/lib/kernel/kernel";
import { dearmor, deviceWords, isLockedBody, makeWith, openWith, parseOpened, splitMade } from "@/lib/mail-device-key";

const wasm = new Uint8Array(readFileSync(`public${KERNEL_PIN.url}`));
const kernel = () => Kernel.load({ bytes: wasm, sha256: KERNEL_PIN.sha256, WT: null });
const vector = readFileSync("web-wasm/src/device_vector.txt", "utf8");
const seed = new Uint8Array(64).fill(9);

describe("device mail key (N2)", () => {
  test("the one pinned kernel carries the module, another file is refused", async () => {
    expect((await kernel()).info.modules).toContain("mailkey@1");
    const bad = wasm.slice();
    bad[bad.length - 1] ^= 1;
    await expect(Kernel.load({ bytes: bad, sha256: KERNEL_PIN.sha256, WT: null })).rejects.toThrow();
  });

  test("makes the key and opens the engine's lock: subject, text and the file come back", async () => {
    const ex = await kernel();
    const k = makeWith(ex, "ali@company.com", seed, 1_800_000_000);
    expect("error" in k).toBe(false);
    if ("error" in k) return;
    expect(k.primaryFpr).toMatch(/^[0-9a-f]{64}$/);
    expect(isLockedBody(vector)).toBe(true);
    const r = openWith(ex, dearmor(vector)!, k.secretSubkey);
    expect("error" in r).toBe(false);
    if ("error" in r) return;
    expect(r.subject).toBe("Quarterly figures");
    expect(r.text).toBe("Hello Ali, the figures are attached.");
    expect(r.files[0].name).toBe("Report Q4.pdf");
    expect(r.files[0].type).toBe("application/pdf");
    expect(new TextDecoder().decode(r.files[0].bytes)).toBe("%PDF-1.7 test");
  });

  test("another device key does not open it, and a changed mail is refused", async () => {
    const ex = await kernel();
    const other = makeWith(ex, "ali@company.com", new Uint8Array(64).fill(8), 1_800_000_000);
    if ("error" in other) throw new Error("make");
    expect(openWith(ex, dearmor(vector)!, other.secretSubkey)).toEqual({ error: 10 });
    const k = makeWith(ex, "ali@company.com", seed, 1_800_000_000);
    if ("error" in k) throw new Error("make");
    const bad = dearmor(vector)!;
    bad[bad.length - 20] ^= 1;
    expect("error" in openWith(ex, bad, k.secretSubkey)).toBe(true);
    expect(makeWith(ex, "Not An Address", seed, 1_800_000_000)).toEqual({ error: 3 });
  });

  test("pure helpers", () => {
    expect(splitMade(new Uint8Array(5))).toBeNull();
    expect(dearmor("hello")).toBeNull();
    expect(isLockedBody("plain text")).toBe(false);
    expect(parseOpened(new TextEncoder().encode("just text")).text).toBe("just text");
    for (const c of [3, 4, 10, 11, 12, 13, "no_storage", "load", 99]) expect(String(deviceWords(c))).not.toMatch(/ML-KEM|wasm|IndexedDB|RFC|kernel/);
  });
});
