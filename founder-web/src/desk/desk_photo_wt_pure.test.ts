import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { photoLines, photoReqLine, readPhotoData, readPhotoFrame, PHOTO_LINE_MAX } from "./desk_photo_wt_pure";

const A = "0a1b2c3d-0000-4000-8000-00000000abcd";
describe("photo over WebTransport, the pure part", () => {
  test("the request line is exactly what the server accepts", () => {
    expect(photoReqLine(A, "small")).toBe(`PHOTO ${A} small\n`);
    expect(photoReqLine(A, "big")).toBe(`PHOTO ${A} big\n`);
    for (const bad of [A.toUpperCase(), A.slice(1), `${A} `, "x", ""]) expect(photoReqLine(bad, "small")).toBeNull();
    expect(photoReqLine(A, "huge")).toBeNull();
    expect(photoReqLine(`${A}\nPHOTO ${A}`, "small")).toBeNull();
  });
  test("an answer is accepted only for the request it answers and only in the closed shape", () => {
    const ph = { ok: true, owner: A };
    expect(readPhotoData({ owner: A, size: "small", photo: ph }, A, "small")).toEqual({ kind: "photo", photo: ph });
    expect(readPhotoData({ owner: A, size: "small", photo: null, why: "not_allowed" }, A, "small")).toEqual({ kind: "refused", why: "not_allowed" });
    expect(readPhotoData({ owner: A, size: "big", photo: ph }, A, "small").kind).toBe("bad");
    expect(readPhotoData({ owner: A.replace("0a", "0b"), size: "small", photo: ph }, A, "small").kind).toBe("bad");
    expect(readPhotoData({ owner: A, size: "small", photo: ph, extra: 1 }, A, "small").kind).toBe("bad");
    expect(readPhotoData({ owner: A, size: "small", photo: null }, A, "small").kind).toBe("bad");
    expect(readPhotoData({ owner: A, size: "small", photo: null, why: "Not A Word!" }, A, "small").kind).toBe("bad");
    expect(readPhotoData({ owner: A, size: "small", photo: [1] }, A, "small").kind).toBe("bad");
    for (const x of [null, 1, "x", []]) expect(readPhotoData(x, A, "small").kind).toBe("bad");
  });
  test("lines are split and an endless line is a protocol error", () => {
    expect(photoLines("a\nb\nc")).toEqual({ lines: ["a", "b"], rest: "c" });
    expect(photoLines("")).toEqual({ lines: [], rest: "" });
    expect(photoLines("x".repeat(PHOTO_LINE_MAX + 1))).toBeNull();
  });
  test("a frame body must be the photo track with a whole seq", () => {
    expect(readPhotoFrame(JSON.stringify({ seq: 2, track: "photo", data: { a: 1 } }))).toEqual({ seq: 2, data: { a: 1 } });
    expect(readPhotoFrame(JSON.stringify({ seq: 2, track: "summary", data: {} }))).toBeNull();
    expect(readPhotoFrame(JSON.stringify({ seq: 0, track: "photo", data: {} }))).toBeNull();
    expect(readPhotoFrame(JSON.stringify({ seq: 1.5, track: "photo", data: {} }))).toBeNull();
    expect(readPhotoFrame("not json")).toBeNull();
  });
  test("the stream file verifies every line in the kernel and the loader still checks the digest", () => {
    const io = readFileSync(new URL("./desk_photo_wt.ts", import.meta.url), "utf8");
    expect(io).toContain("verify_photo_frame(pub,"); expect(io).toContain("stream_hello(token,"); expect(io).toContain("bridgeSession()");
    expect(io).not.toMatch(/fetch\(|XMLHttpRequest|WebSocket/);
    const ld = readFileSync(new URL("./desk_photo.ts", import.meta.url), "utf8");
    expect(ld).toContain("photoOverWt(owner, size)"); expect(ld).toContain("(await sha256Hex(bytes)) !== g.sha256");
    expect(ld.indexOf("photoOverWt(owner, size)")).toBeLessThan(ld.indexOf('"/desk/v1/photo/get"'));
  });
});
