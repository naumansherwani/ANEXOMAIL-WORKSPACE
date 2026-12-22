import { describe, expect, test } from "bun:test";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { attachHeadText, checkManifest, merkleRoot, ATTACH_HEAD_PATH } from "./attach-manifest";

const sha = (b: Uint8Array) => createHash("sha256").update(b).digest("hex");
const h = (s: string) => createHash("sha256").update(s).digest("hex");
const k = { sha256Bytes: sha, answerVerify: (_: unknown) => 0 } as never;
const leaves = [h("p0"), h("p1"), h("p2")];
const head = (sig: string | null) => ({ tree_size: 5, root: "a".repeat(64), last512: "b".repeat(128), text: attachHeadText("org", 5, "a".repeat(64), "b".repeat(128)), sig, nonce: "a".repeat(32), path: ATTACH_HEAD_PATH });
const sig = `v1.0123456789abcdef.1797000000.${"a".repeat(86)}.${"b".repeat(4412)}`;
const man = (over: Record<string, unknown> = {}) => ({ upload: "u", root: merkleRoot(k, leaves)!, parts: leaves, file_sha256: "c".repeat(64), file_sha512: "d".repeat(128), head: head(sig), ...over });

describe("E265 manifest checked on this device", () => {
  test("the RFC 9162 root equals the root of SQL attach_mth265 and of Rust attachup_core mth (same three leaves)", () => {
    expect(merkleRoot(k, leaves)).toBe("adfc041dcc3c95f02453787450002613d61c869a9298ced53448e24e16ff7a2b");
    expect(merkleRoot(k, [h("p0"), "ZZ"])).toBeNull();
  });
  test("a genuine manifest with a signed head passes all three checks", () => {
    expect(checkManifest(k, { edPub: "e", pqPub: "p" } as never, leaves, man())).toEqual({ ok: true, signed: true, reason: null });
  });
  test("another part list, another root or a bad file hash is refused (no tick, the upload stops)", () => {
    expect(checkManifest(k, null, [h("p0"), h("p2"), h("p1")], man()).reason).toBe("parts");
    expect(checkManifest(k, null, leaves, man({ root: "e".repeat(64) })).reason).toBe("root");
    expect(checkManifest(k, null, leaves, man({ file_sha512: "ab" })).reason).toBe("file_hash");
  });
  test("a head that is missing or fails its signatures is never shown as signed", () => {
    expect(checkManifest(k, { edPub: "e", pqPub: "p" } as never, leaves, man({ head: null }))).toEqual({ ok: true, signed: false, reason: "not_signed_yet" });
    const bad = { sha256Bytes: sha, answerVerify: () => 5 } as never;
    expect(checkManifest(bad, { edPub: "e", pqPub: "p" } as never, leaves, man()).reason).toBe("signature");
    expect(checkManifest(k, { edPub: "e", pqPub: "p" } as never, leaves, man({ head: { ...head(sig), text: "anexo-attach-head-v1|org|6|x|y" } })).signed).toBe(false);
  });
  test("wiring: the chunked upload records its own part hashes and checks the manifest before it reports success", () => {
    const src = readFileSync(new URL("./chunked-upload.ts", import.meta.url), "utf8");
    expect(src).toContain("own[i] = header[\"x-part-sha256\"]");
    expect(src).toContain("verifyManifest(own, done.manifest)");
    expect(src).toContain("manifest_mismatch");
  });
});
