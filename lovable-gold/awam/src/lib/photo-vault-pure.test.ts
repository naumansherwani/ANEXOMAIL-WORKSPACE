import { describe, expect, test } from "bun:test";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { BIG_MAX, BIG_PX, SMALL_MAX, SMALL_PX, designationClean, fromB64, newRequestId, toB64, vaultNotReady, verifyPicture } from "./photo-vault-pure";

const h = { sha256: (b: Uint8Array) => createHash("sha256").update(b).digest("hex"), sha512: (b: Uint8Array) => createHash("sha512").update(b).digest("hex") };
const R = (p: string) => readFileSync(new URL(p, import.meta.url), "utf8");

describe("photo vault, browser rules", () => {
  test("the numbers equal the Rust core and SQL E272", () => {
    const core = R("../../server/rust/photox_core.rs");
    expect(core).toContain(`BIG_PX: u32 = ${BIG_PX};`);
    expect(core).toContain(`SMALL_PX: u32 = ${SMALL_PX};`);
    expect(core).toContain(`BIG_MAX: usize = ${BIG_MAX.toLocaleString("en").replace(/,/g, "_")};`);
    expect(core).toContain(`SMALL_MAX: usize = ${SMALL_MAX.toLocaleString("en").replace(/,/g, "_")};`);
    const sql = R("../../docs/cursor-work/sql/E272_profile_photo_vault.sql");
    expect(sql).toContain(String(BIG_MAX)); expect(sql).toContain(String(SMALL_MAX));
  });
  test("a picture is drawn only when both hashes hold", () => {
    const bytes = new Uint8Array([82, 73, 70, 70, 1, 2, 3, 4]);
    const good = { photo: true as const, mime: "image/webp", b64: toB64(bytes), sha256: h.sha256(bytes), sha512: h.sha512(bytes), px: 720 };
    expect(verifyPicture(good, h)?.bytes).toEqual(bytes);
    expect(verifyPicture({ ...good, sha512: "0".repeat(128) }, h)).toBeNull();
    expect(verifyPicture({ ...good, sha256: "0".repeat(64) }, h)).toBeNull();
    expect(verifyPicture({ ...good, mime: "image/svg+xml" }, h)).toBeNull();
    expect(verifyPicture({ ...good, b64: "not base64!" }, h)).toBeNull();
    expect(verifyPicture(good, null)).toBeNull();
    expect(verifyPicture({ photo: false }, h)).toBeNull();
  });
  test("base64 both ways, big input", () => {
    const big = new Uint8Array(200_000).map((_, i) => i % 251);
    expect(fromB64(toB64(big))).toEqual(big);
    expect(fromB64("aGk")).toBeNull();
  });
  test("designation equals the server rule", () => {
    expect(designationClean("  Head   of  Finance ")).toBe("Head of Finance");
    expect(designationClean("")).toBe("");
    expect(designationClean("<b>CEO</b>")).toBeNull();
    expect(designationClean("x".repeat(61))).toBeNull();
    expect(designationClean("مدیر مالیات")).toBe("مدیر مالیات");
  });
  test("request ids and the old-road switch", () => {
    expect(newRequestId()).toMatch(/^[0-9a-f]{32}$/);
    expect(newRequestId()).not.toBe(newRequestId());
    expect(vaultNotReady("unknown_proc") && vaultNotReady("photo_not_ready")).toBe(true);
    expect(vaultNotReady("infected") || vaultNotReady("scanner_unavailable")).toBe(false);
  });
  test("the device code imports no Hub or founder file and asks the signed me. doors only", () => {
    const src = R("./photo-vault.ts");
    for (const other of ["admin" + "-desk", "founder" + "-web"]) expect(src.includes(other)).toBe(false);
    for (const p of ["me.photo.put", "me.photo.get", "me.photo.remove", "me.designation.set"]) expect(src).toContain(`"${p}"`);
    expect(src).toContain("sha512Bytes");
  });
});
