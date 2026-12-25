import { describe, expect, test } from "bun:test";
import { createHash } from "node:crypto";
import { PartBook, manifestText, partCount, partOk, partRange, planProblem, splitAnswer, WORDS, type DownloadPlan } from "./attach-download";

const k = {
  sha256Bytes: (b: Uint8Array) => createHash("sha256").update(b).digest("hex"),
  sha512Bytes: (b: Uint8Array) => createHash("sha512").update(b).digest("hex"),
};
const PB = 8 * 1024 * 1024;

function rfc9162(leaves: string[]): string {
  const h = (...p: Buffer[]) => createHash("sha256").update(Buffer.concat(p)).digest();
  const node = (xs: Buffer[]): Buffer => {
    if (xs.length === 1) return h(Buffer.from([0]), xs[0]);
    let s = 1;
    while (s * 2 < xs.length) s *= 2;
    return h(Buffer.from([1]), node(xs.slice(0, s)), node(xs.slice(s)));
  };
  return node(leaves.map((l) => Buffer.from(l, "hex"))).toString("hex");
}

function planFor(data: Uint8Array): DownloadPlan {
  const n = partCount(data.length);
  const parts = Array.from({ length: n }, (_, i) => k.sha256Bytes(data.subarray(i * PB, Math.min(data.length, (i + 1) * PB))));
  const root = rfc9162(parts);
  const sha = k.sha256Bytes(data);
  return { grant: "a".repeat(64), id: "x", name: "f.bin", mime: "application/octet-stream", size: data.length, parts: n, part_bytes: PB, file_sha256: sha, root,
    part_sha256: parts, sig: "v1.k.1.a.b", nonce: root.slice(0, 32), text: manifestText("org", sha, data.length, n, root), sig_path: "/receipt/attach.manifest", wt: "/wt/attachdown", fallback: "/file/attach/part" };
}

describe("K11.1 verified download (pure)", () => {
  const data = new Uint8Array(PB + 777).map((_, i) => i % 251);
  const p = planFor(data);

  test("the plan numbers equal the engine and SQL E279 (8 MiB parts, a small file is one part)", () => {
    expect(partCount(1)).toBe(1);
    expect(partCount(PB)).toBe(1);
    expect(partCount(PB + 1)).toBe(2);
    expect(partRange(1, PB + 5)).toEqual([PB, PB + 5]);
    expect(partRange(2, PB + 5)).toBeNull();
  });

  test("a good plan holds together; every changed field is refused", () => {
    expect(planProblem(k, p)).toBeNull();
    expect(planProblem(k, { ...p, root: "b".repeat(64), nonce: "b".repeat(32) })).toBe("root");
    expect(planProblem(k, { ...p, parts: 3 })).toBe("plan");
    expect(planProblem(k, { ...p, part_sha256: [p.part_sha256[1], p.part_sha256[0]] })).toBe("root");
    expect(planProblem(k, { ...p, text: manifestText("org", p.file_sha256, p.size + 1, p.parts, p.root) })).toBe("text");
    expect(planProblem(k, { ...p, nonce: "c".repeat(32) })).toBe("nonce");
    expect(planProblem(k, { ...p, grant: "nothex" })).toBe("shape");
  });

  test("a part is kept only with its signed hash and exact length", () => {
    expect(partOk(k, p, 0, data.subarray(0, PB)).ok).toBe(true);
    expect(partOk(k, p, 1, data.subarray(PB)).ok).toBe(true);
    const bad = data.slice(PB);
    bad[3] ^= 1;
    expect(partOk(k, p, 1, bad).ok).toBe(false);
    expect(partOk(k, p, 1, data.subarray(PB, PB + 10)).ok).toBe(false);
    expect(partOk(k, p, 0, data.subarray(PB)).ok).toBe(false);
    expect(partOk(k, p, 0, data.subarray(0, PB)).sha512).toHaveLength(128);
  });

  test("the resume book asks only the missing parts and joins in order", async () => {
    const b = new PartBook(3);
    b.keep(1, new Uint8Array([2]));
    expect(b.missing()).toEqual([0, 2]);
    b.keep(0, new Uint8Array([1]));
    b.keep(1, new Uint8Array([9]));
    b.keep(2, new Uint8Array([3]));
    expect(b.done()).toBe(true);
    expect([...new Uint8Array(await b.blob("x").arrayBuffer())]).toEqual([1, 2, 3]);
  });

  test("the stream answer is length, head, bytes; damaged answers are refused", () => {
    const head = new TextEncoder().encode(JSON.stringify({ status: 200 }));
    const raw = new Uint8Array([0, 0, 0, head.length, ...head, 7, 8]);
    expect(splitAnswer(raw)?.head.status).toBe(200);
    expect([...splitAnswer(raw)!.body]).toEqual([7, 8]);
    expect(splitAnswer(new Uint8Array([0, 0, 9, 9, 1]))).toBeNull();
    expect(splitAnswer(new Uint8Array([0, 0]))).toBeNull();
  });

  test("screen words carry no technology word", () => {
    for (const w of Object.values(WORDS)) expect(w.toLowerCase()).not.toMatch(/webtransport|http|sha|merkle|grant|manifest|kernel/);
  });
});

import { merkleRoot } from "./attach-manifest";
import { PART_BYTES as UP_PART, PARALLEL_PARTS } from "./chunked-upload-pure";
import { PART_BYTES as DOWN_PART, IN_FLIGHT } from "./attach-download";

describe("K11.1 ATT-2 and ATT-3: one set of numbers and one Merkle rule for Rust, SQL and the browser", () => {
  test("part size and parts in flight equal the upload road (and E265, attroad_core.rs)", () => {
    expect(DOWN_PART).toBe(UP_PART);
    expect(DOWN_PART).toBe(8388608);
    expect(IN_FLIGHT).toBe(PARALLEL_PARTS);
  });
  test("the shared three-leaf vector (attroad_core.rs shared_vector_with_sql_e279, SQL attach_vector279)", () => {
    const l = ["a".repeat(64), "b".repeat(64), "c".repeat(64)];
    const h = (...p: Buffer[]) => createHash("sha256").update(Buffer.concat(p)).digest();
    const lf = (x: string) => h(Buffer.from([0]), Buffer.from(x, "hex"));
    const want = h(Buffer.from([1]), h(Buffer.from([1]), lf(l[0]), lf(l[1])), lf(l[2])).toString("hex");
    expect(merkleRoot(k, l)).toBe(want);
  });
});

import { manifestSignedOk } from "./attach-download";

describe("K11.1 the manifest statement check", () => {
  const p = { sig: "v1." + "a".repeat(16) + ".1766600000.x.y", sig_path: "/receipt/attach.manifest", nonce: "n".repeat(32), text: "t" } as any;
  const keys = { edPub: new Uint8Array(32), pqPub: new Uint8Array(1952) };
  test("the kernel's 0 means genuine; any other answer is refused", () => {
    expect(manifestSignedOk({ answerVerify: () => 0 } as any, keys, p)).toBe(true);
    expect(manifestSignedOk({ answerVerify: () => 3 } as any, keys, p)).toBe(false);
  });
  test("the statement path, the method and the time come from the signed shape", () => {
    let seen: any = null;
    manifestSignedOk({ answerVerify: (a: any) => ((seen = a), 0) } as any, keys, p);
    expect(seen.method).toBe("STATEMENT");
    expect(seen.path).toBe("/receipt/attach.manifest");
    expect(seen.nowS).toBe(1766600000);
    expect(manifestSignedOk({ answerVerify: () => 0 } as any, keys, { ...p, sig_path: "/other" })).toBe(false);
    expect(manifestSignedOk({ answerVerify: () => 0 } as any, keys, { ...p, sig: "v1.only.three" })).toBe(false);
  });
});
