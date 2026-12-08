import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { ACCEPT, BIG_PX, MAX_UPLOAD, SMALL_PX, WHY_WORDS, ZOOM_MAX, ZOOM_MIN, drawRect, clampZoom, cropBox, dragCrop, initials, newPhotoRequestId, parseGet, parseMeta, parsePut, pickProblem, whyWords } from "./desk_photo_pure";

const U = "123e4567-e89b-12d3-a456-426614174000", S = "a".repeat(64);
describe("HUB 3f profile photo, pure rules", () => {
  test("PP-1 the choice: jpg, png, webp up to 1 GB, plain messages otherwise", () => {
    expect(pickProblem({ type: "image/jpeg", size: 2_000_000 })).toBeNull();
    expect(pickProblem({ type: "image/png", size: MAX_UPLOAD })).toBeNull();
    expect(pickProblem({ type: "image/webp", size: 1 })).toBeNull();
    expect(pickProblem({ type: "image/jpeg", size: MAX_UPLOAD + 1 })).toContain("1 GB");
    expect(pickProblem({ type: "image/gif", size: 10 })).toContain("not a picture");
    expect(pickProblem({ type: "image/svg+xml", size: 10 })).toContain("not a picture");   // SVG can carry script: never accepted
    expect(pickProblem({ type: "application/pdf", size: 10 })).toContain("not a picture");
    expect(pickProblem({ type: "image/png", size: 0 })).toContain("empty");
    expect(pickProblem(null)).toContain("first");
    expect(ACCEPT).toEqual(["image/jpeg", "image/png", "image/webp"]); expect(MAX_UPLOAD).toBe(1073741824);
  });
  test("PP-2 the square crop: zoom, centre, always inside the picture", () => {
    expect(cropBox(2000, 1000, { zoom: 1, cx: 0.5, cy: 0.5 })).toEqual({ sx: 500, sy: 0, side: 1000 });
    expect(cropBox(2000, 1000, { zoom: 2, cx: 0.5, cy: 0.5 })).toEqual({ sx: 750, sy: 250, side: 500 });
    expect(cropBox(2000, 1000, { zoom: 2, cx: 0, cy: 0 })).toEqual({ sx: 0, sy: 0, side: 500 });
    expect(cropBox(2000, 1000, { zoom: 2, cx: 1, cy: 1 })).toEqual({ sx: 1500, sy: 500, side: 500 });
    expect(cropBox(1000, 2000, { zoom: 1, cx: 0.5, cy: 0.5 })).toEqual({ sx: 0, sy: 500, side: 1000 });
    for (const z of [1, 3.3, 99, NaN, 1.0001]) for (const c of [-1, 0, 0.3, 1, 2, NaN]) { const b = cropBox(1234, 987, { zoom: z, cx: c, cy: c }); expect(b.sx).toBeGreaterThanOrEqual(0); expect(b.sy).toBeGreaterThanOrEqual(0); expect(b.sx + b.side).toBeLessThanOrEqual(1234); expect(b.sy + b.side).toBeLessThanOrEqual(987); expect(b.side).toBeGreaterThanOrEqual(1); }
    expect(clampZoom(0)).toBe(ZOOM_MIN); expect(clampZoom(0.5)).toBe(0.5); expect(clampZoom(100)).toBe(ZOOM_MAX); expect(clampZoom(NaN)).toBe(1);
  });
  test("PP-2 dragging moves the picture under the round preview", () => {
    const c = { zoom: 2, cx: 0.5, cy: 0.5 };
    const d = dragCrop(c, 50, 0, 2000, 1000, 250);   // 250 px preview of a 500 px source square: 2 source px per screen px
    expect(d.cx).toBeCloseTo(0.5 - (50 * 2) / 2000, 6); expect(d.cy).toBe(0.5);
    expect(dragCrop(c, 99999, 99999, 2000, 1000, 250).cx).toBe(0); expect(dragCrop(c, -99999, -99999, 2000, 1000, 250).cy).toBe(1);
  });
  test("PP-3 the two sizes are the ones the server checks", () => { expect(BIG_PX).toBe(512); expect(SMALL_PX).toBe(96); });
  test("request ids are fresh and have the server shape", () => { const a = newPhotoRequestId(), b = newPhotoRequestId(); expect(a).not.toBe(b); expect(/^[A-Za-z0-9_-]{16,64}$/.test(a)).toBe(true); });
  test("PP-7 initials when there is no photo", () => { expect(initials("Nauman Sherwani")).toBe("NS"); expect(initials("  ali  ")).toBe("A"); expect(initials("")).toBe("?"); expect(initials(null)).toBe("?"); expect(initials("Ali Raza Khan")).toBe("AK"); });
  test("answers are read strictly", () => {
    expect(parseMeta({ people: [{ owner: U, version: 2, sha256: S }] })).toEqual([{ owner: U, version: 2, sha256: S }]);
    expect(parseMeta({ people: [] })).toEqual([]);
    expect(parseMeta({ people: [{ owner: "x", version: 2, sha256: S }] })).toBeNull(); expect(parseMeta({ people: [{ owner: U, version: 0, sha256: S }] })).toBeNull(); expect(parseMeta({ people: [{ owner: U, version: 1, sha256: "zz" }] })).toBeNull(); expect(parseMeta(null)).toBeNull(); expect(parseMeta({})).toBeNull();
    expect(parseGet({ none: true })).toEqual({ none: true });
    expect(parseGet({ ok: true, owner: U, version: 1, mime: "image/webp", size: "small", sha256: S, b64: "QUJD" })?.none).toBe(false);
    expect(parseGet({ ok: true, owner: U, version: 1, mime: "image/gif", size: "small", sha256: S, b64: "QUJD" })).toBeNull();
    expect(parseGet({ ok: true, owner: U, version: 1, mime: "image/webp", size: "small", sha256: S, b64: "not base64!" })).toBeNull();
    expect(parseGet({ ok: true, owner: U, version: 1, mime: "image/webp", size: "huge", sha256: S, b64: "QUJD" })).toBeNull();
    expect(parseGet("x")).toBeNull();
    expect(parsePut({ ok: true, duplicate: false, version: 3 })).toEqual({ version: 3, duplicate: false }); expect(parsePut({ ok: false })).toBeNull(); expect(parsePut({ ok: true, version: 0 })).toBeNull();
  });
  test("every refusal word of the server has plain words", () => {
    for (const k of ["bad_input", "not_a_picture", "wrong_size", "too_big", "digest_mismatch", "not_scanned", "idempotency_conflict", "slow_down", "no_photo", "scanner_unavailable"]) expect(WHY_WORDS[k]).toBeTruthy();
    expect(whyWords(429, null)).toContain("Too many"); expect(whyWords(413, null)).toContain("too large"); expect(whyWords(422, { why: "not_a_picture" })).toContain("not a picture"); expect(whyWords(500, null)).toContain("Data unavailable");
    // the SQL and Rust refusal words are all covered
    const sql = readFileSync(new URL("../../../docs/claude/anexomail-command-center/admin-desk/sql/AD74.sql", import.meta.url), "utf8"), rs = readFileSync(new URL("../../../docs/claude/anexomail-command-center/admin-desk/server/src/photo.rs", import.meta.url), "utf8");
    for (const m of sql.matchAll(/jsonb_build_object\('why', '([a-z_]+)'\)|why := '([a-z_]+)'/g)) expect(WHY_WORDS[m[1] ?? m[2]]).toBeTruthy();
    for (const m of rs.matchAll(/=> "([a-z_]+)"/g)) expect(WHY_WORDS[m[1]]).toBeTruthy();
  });
  test("source rules: every call is a signed door, the original is never sent", () => {
    const src = readFileSync(new URL("./desk_photo.ts", import.meta.url), "utf8") + readFileSync(new URL("./desk_photo_pure.ts", import.meta.url), "utf8");
    expect(src).toContain('from "./desk_kernel"'); expect(src).not.toMatch(/\bfetch\(/); expect(src).not.toContain("XMLHttpRequest");
    expect(src).toContain("big_b64") ; expect(src).not.toMatch(/b64\(await file|b64\(file/);
    expect(src).toContain("sha256Hex(bytes)");
  });
});
import { test as t2, expect as e2 } from "bun:test";
t2("his 22:05 word: the picture can sit anywhere inside the circle (zoom below 1) and is drawn with a white margin", () => {
  const b = cropBox(2000, 1000, { zoom: 0.25, cx: 0.5, cy: 0.5 });   // square of 4000 around a 2000 x 1000 picture
  e2(b.side).toBe(4000); e2(b.sx).toBe(-1000); e2(b.sy).toBe(-1500);
  const left = cropBox(2000, 1000, { zoom: 0.25, cx: 0, cy: 0 }), right = cropBox(2000, 1000, { zoom: 0.25, cx: 1, cy: 1 });
  e2(left.sx).toBeLessThan(b.sx); e2(right.sx).toBeGreaterThan(b.sx); e2(left.sy).toBeLessThan(b.sy); e2(right.sy).toBeGreaterThan(b.sy);
  const r = drawRect(2000, 1000, b, 400);   // whole picture lands in the middle band
  e2([r.x, r.y, r.sw, r.sh]).toEqual([0, 0, 2000, 1000]); e2([r.dx, r.dy, r.dw, r.dh]).toEqual([100, 150, 200, 100]);
  const inside = drawRect(2000, 1000, { sx: 500, sy: 0, side: 1000 }, 512); e2([inside.dx, inside.dy, inside.dw, inside.dh]).toEqual([0, 0, 512, 512]);
  e2(pickProblem({ type: "image/png", size: 900 * 1024 * 1024 })).toBeNull(); e2(pickProblem({ type: "image/png", size: 1024 * 1024 * 1024 + 1 })).toContain("1 GB");
});
import { clampMove as cm } from "./desk_photo_pure";
t2("his 22:18 word: the window drags by its title and always stays on the screen", () => {
  const nat = { left: 300, top: 60, right: 860, bottom: 700 };   // a 560 x 640 window on a 1160 x 800 screen
  e2(cm(0, 0, nat, 1160, 800)).toEqual({ x: 0, y: 0 });
  e2(cm(-9999, -9999, nat, 1160, 800)).toEqual({ x: -292, y: -52 }); e2(cm(9999, 9999, nat, 1160, 800)).toEqual({ x: 292, y: 92 });
  const tall = cm(0, -9999, { left: 300, top: 60, right: 860, bottom: 1400 }, 1160, 800); e2(tall.y).toBe(-52);   // taller than the screen: the title stays reachable
  e2(cm(NaN, Infinity, nat, 1160, 800).x).toBe(0);
});
import { ownerByName as obn, parseMeta as pm } from "./desk_photo_pure";
t2("PP-21 a colleague's picture beside a NAME only when the name is unique; any doubt = initials", () => {
  const A = "11111111-1111-4111-8111-111111111111", B = "22222222-2222-4222-8222-222222222222", C = "33333333-3333-4333-8333-333333333333", h = "a".repeat(64);
  const list = pm({ people: [{ owner: A, version: 1, sha256: h, name: "Ayesha Khan", unique: true }, { owner: B, version: 2, sha256: h, name: "Bilal R.", unique: false }, { owner: C, version: 1, sha256: h, name: "Bilal R.", unique: false }] })!;
  e2(obn(list, "Ayesha Khan")).toBe(A); e2(obn(list, "  ayesha khan ")).toBe(A);
  e2(obn(list, "Bilal R.")).toBeNull(); e2(obn(list, "Nobody")).toBeNull(); e2(obn(list, null)).toBeNull(); e2(obn(list, "")).toBeNull();
  e2(obn(pm({ people: [{ owner: A, version: 1, sha256: h }] })!, "Ayesha Khan")).toBeNull();   // an older answer without names: never a guess
  e2(obn(pm({ people: [{ owner: A, version: 1, sha256: h, name: "Ayesha Khan", unique: true }, { owner: B, version: 1, sha256: h, name: "ayesha khan", unique: true }] })!, "Ayesha Khan")).toBeNull();   // two listed with the same name: refuse even if the flag says unique
  e2(pm({ people: [{ owner: A, version: 1, sha256: h, name: 5 }] })).toBeNull(); e2(pm({ people: [{ owner: A, version: 1, sha256: h, unique: "yes" }] })).toBeNull();
});
