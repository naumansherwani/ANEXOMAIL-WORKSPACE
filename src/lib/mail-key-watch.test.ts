import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { Kernel } from "./kernel/kernel";
import { KERNEL_PIN } from "./kernel/pin.gen";
import { b64urlBytes } from "./payment-receipt";
import {
  ANSWER_LIFE_CAP_S, KEY_LOG_HEAD_PATH, watchNeedsOwner, contactCode, freshAnswerOk, freshUsable, keyFileBase64, keyHeadCheck, keyLineOk, keyLogHeadText, keyProof, keyWitness, proofWords,
  readKeptFp, readSeenHead, watchState, writeKeptFp, writeSeenHead, type FreshAnswer, type LogConsistency, type WatchAnswer,
} from "./mail-key-watch";

// THE VECTOR IS REAL: the answers of SQL E261 (pqc_watch261, pqc_key_fresh261, pqc_log_consistency261, pqc_contact_code261) on a scratch database for two made-up
// companies (Business Premium and Business Max); the two heads of the key log were signed by the ENGINE'S OWN code (ansign_glue::sign_statement, Ed25519 AND ML-DSA-65)
// and stored through pqc_log_head_store261, which recomputed size, root and SHA-512.
const v = JSON.parse(readFileSync("web-wasm/src/mail_key_log_vector.txt", "utf8")) as {
  watch_ok: WatchAnswer; watch_changed: WatchAnswer; watch_max: WatchAnswer; fresh_premium: FreshAnswer; fresh_max: FreshAnswer; consistency: LogConsistency;
  code: { a: string; b: string; text: string }; key: { kid: string; ed25519: string; ml_dsa_65: string };
};
const keys = { kid: v.key.kid, edPub: b64urlBytes(v.key.ed25519)!, pqPub: b64urlBytes(v.key.ml_dsa_65)! };
const kernel = await Kernel.load({ bytes: new Uint8Array(readFileSync(`public/kernel/anexo-kernel-${KERNEL_PIN.version}.wasm`)), sha256: KERNEL_PIN.sha256 });
const w = v.watch_ok;
const l = w.line!;
const ts = Number(l.head!.sig.split(".")[2]);
const flip = (s: string) => (s[5] === "A" ? `${s.slice(0, 5)}B${s.slice(6)}` : `${s.slice(0, 5)}A${s.slice(6)}`);
const read = (p: string) => readFileSync(p, "utf8");

describe("the mail key record checked on the person's own device (real kernel, the engine's own signatures)", () => {
  test("a genuine record passes all five checks on a first look", () => {
    const p = keyProof(kernel, keys, w.address, l, w.world_fp, ts, null, null);
    expect(p).toEqual({ ok: true, steps: ["ok", "ok", "ok", "ok", "ok"], reason: null, witness: "first_look" });
    expect(proofWords(p)).toContain("All five checks passed on this device");
  });

  test("the head text, path and nonce are exactly what the engine signs", () => {
    const h = l.head!;
    expect(h.path).toBe(KEY_LOG_HEAD_PATH);
    expect(keyLogHeadText(h.tree_size, h.root, h.last512)).toBe(h.text);
    expect(h.nonce).toBe(h.root.slice(0, 32));
    expect(read("server/rust/dnsauth_core.rs")).toContain('"anexo-mail-key-log-head-v1\\n{size}\\n{root}\\n{last512}"');
  });

  test("check 1 REFUSES another mailbox, another key, a changed hash and a kernel without SHA-512", () => {
    expect(keyLineOk(kernel, w.address, l, w.world_fp)).toBe(true);
    expect(keyLineOk(kernel, "other@example.com", l, w.world_fp)).toBe(false);
    expect(keyLineOk(kernel, w.address, l, "0".repeat(64))).toBe(false);
    expect(keyLineOk(kernel, w.address, { ...l, h512: "0".repeat(128) }, w.world_fp)).toBe(false);
    expect(keyLineOk(kernel, w.address, { ...l, text: l.text.replace("key.active", "key.revoked") }, w.world_fp)).toBe(false);
    expect(keyLineOk({ sha256Bytes: (b) => kernel.sha256Bytes(b), answerVerify: kernel.answerVerify.bind(kernel) }, w.address, l, w.world_fp)).toBe(false);
    expect(keyProof(kernel, keys, "other@example.com", l, w.world_fp, ts, null, null).steps).toEqual(["fail", "skip", "skip", "skip", "skip"]);
  });

  test("check 2 REFUSES a changed proof; a line no head covers yet says so", () => {
    expect(keyProof(kernel, keys, w.address, { ...l, index: l.index + 1, seq: l.seq }, w.world_fp, ts, null, null).ok).toBe(false);
    const cut = v.watch_changed.line!;
    expect(keyProof(kernel, keys, w.address, { ...cut, path: [...(cut.path ?? []), "0".repeat(64)] }, v.watch_changed.world_fp, ts, null, null).steps[1]).toBe("fail");
    expect(keyProof(kernel, keys, w.address, { ...l, head: null, path: null }, w.world_fp, ts, null, null).reason).toBe("not_signed_yet");
  });

  test("checks 3 and 4: BOTH signatures are needed; each half fails its own step; never from the future", () => {
    expect(keyHeadCheck(kernel, keys, l, ts)).toBe(0);
    const parts = l.head!.sig.split(".");
    const edBad = { ...l, head: { ...l.head!, sig: [parts[0], parts[1], parts[2], flip(parts[3]!), parts[4]].join(".") } };
    const pqBad = { ...l, head: { ...l.head!, sig: [parts[0], parts[1], parts[2], parts[3], flip(parts[4]!)].join(".") } };
    expect(keyProof(kernel, keys, w.address, edBad, w.world_fp, ts, null, null).steps).toEqual(["ok", "ok", "fail", "skip", "skip"]);
    expect(keyProof(kernel, keys, w.address, pqBad, w.world_fp, ts, null, null).steps).toEqual(["ok", "ok", "ok", "fail", "skip"]);
    expect(keyHeadCheck(kernel, keys, l, ts - 301)).toBe(3);
    expect(keyHeadCheck(kernel, { ...keys, kid: "0".repeat(16) }, l, ts)).toBe(3);
    expect(keyHeadCheck(kernel, null, l, ts)).toBe(3);
    expect(keyHeadCheck(kernel, keys, { ...l, head: { ...l.head!, text: `${l.head!.text} ` } }, ts)).toBe(3);
    expect(keyHeadCheck(kernel, keys, { ...l, head: { ...l.head!, path: "/company-account-head" } }, ts)).toBe(3);
  });

  test("check 5: this device is a witness; a grown record needs the RFC 9162 proof, a shorter or rewritten one is REFUSED", () => {
    const h2 = v.watch_changed.line!.head!;
    const seen = { size: l.head!.tree_size, root: l.head!.root };
    expect(keyWitness(kernel, seen, l.head!, null)).toBe("same");
    expect(keyWitness(kernel, seen, h2, v.consistency)).toBe("grown");
    expect(keyWitness(kernel, seen, h2, null)).toBe(null);
    expect(keyWitness(kernel, { size: seen.size, root: "0".repeat(64) }, h2, v.consistency)).toBe(null);
    expect(keyWitness(kernel, { size: h2.tree_size + 3, root: h2.root }, h2, null)).toBe(null);
    expect(keyWitness(kernel, seen, h2, { ...v.consistency, proof: v.consistency.proof.slice(1) })).toBe(null);
    const p = keyProof(kernel, keys, v.watch_changed.address, v.watch_changed.line, v.watch_changed.world_fp, ts + 5, { size: 99, root: h2.root }, null);
    expect(p.steps).toEqual(["ok", "ok", "ok", "ok", "fail"]);
    expect(proofWords(p)).toContain("does not continue");
  });

  test("KEY WATCH: the same key matches; a key changed behind the owner's back is one alert", () => {
    expect(watchState(w.world_fp, w.world_fp)).toBe("matches");
    expect(w.matches).toBe(true);
    expect(v.watch_changed.matches).toBe(false);
    expect(v.watch_changed.alerts.length).toBe(1);
    expect(watchState(w.world_fp, v.watch_changed.world_fp)).toBe("changed");
    expect(watchState("", "none")).toBe("no_key");
    expect(watchState("", w.world_fp)).toBe("first_look");
    expect(watchState(w.world_fp, "none")).toBe("changed");
  });

  test("FRESH ANSWERS: two minutes at most (Premium 120 s, Max 30 s); an older answer is never used", () => {
    const a = v.fresh_premium;
    expect([a.max_age_s, v.fresh_max.max_age_s, ANSWER_LIFE_CAP_S]).toEqual([120, 30, 120]);
    expect(freshUsable(a, a.as_of + 119)).toBe(true);
    expect(freshUsable(a, a.as_of + 120)).toBe(false);
    expect(freshUsable(v.fresh_max, v.fresh_max.as_of + 29)).toBe(true);
    expect(freshUsable(v.fresh_max, v.fresh_max.as_of + 30)).toBe(false);
    expect(freshUsable({ ...a, max_age_s: 3600, expires: a.as_of + 3600 }, a.as_of + 121)).toBe(false);
    expect(freshUsable({ ...a, expires: a.expires + 1 }, a.as_of)).toBe(false);
    expect(freshUsable({ ...a, as_of: a.as_of + 9999, expires: a.expires + 9999 }, a.as_of)).toBe(false);
    expect(freshUsable({ ...a, ok: false }, a.as_of)).toBe(false);
    expect(freshAnswerOk(kernel, keys, w.address, a, a.as_of + 1)).toBe(true);
    expect(freshAnswerOk(kernel, keys, w.address, a, a.as_of + 121)).toBe(false);
    expect(freshAnswerOk(kernel, keys, w.address, { ...a, key: v.fresh_max.key }, a.as_of + 1)).toBe(false);
    expect(freshAnswerOk(kernel, keys, "other@example.com", a, a.as_of + 1)).toBe(false);
  });

  test("the contact code equals the database's, the same on both sides", () => {
    expect(contactCode(kernel, v.code.a, v.code.b)).toBe(v.code.text);
    expect(contactCode(kernel, v.code.b.toUpperCase(), v.code.a)).toBe(v.code.text);
    expect(contactCode(kernel, v.code.a, v.code.a)).toBe(null);
    expect(contactCode(kernel, "x", v.code.b)).toBe(null);
  });

  test("what the device keeps survives a broken store; a private key file is refused before it leaves the device", () => {
    const m = new Map<string, string>();
    const store = { getItem: (k: string) => m.get(k) ?? null, setItem: (k: string, x: string) => void m.set(k, x), removeItem: (k: string) => void m.delete(k) };
    writeSeenHead({ size: 4, root: "a".repeat(64) }, store);
    expect(readSeenHead(store)).toEqual({ size: 4, root: "a".repeat(64) });
    writeKeptFp("k", "b".repeat(64), store);
    expect(readKeptFp("k", store)).toBe("b".repeat(64));
    writeKeptFp("k", "none", store);
    expect(readKeptFp("k", store)).toBe("none");
    writeKeptFp("k", "junk", store);
    expect(readKeptFp("k", store)).toBe("");
    expect(readSeenHead({ getItem: () => "{bad" })).toBe(null);
    expect(readSeenHead({ getItem: () => { throw new Error("blocked"); } })).toBe(null);
    const priv = new TextEncoder().encode(`-----BEGIN PGP PRIVATE KEY BLOCK-----\n\n${"A".repeat(200)}\n-----END PGP PRIVATE KEY BLOCK-----`);
    expect(keyFileBase64(priv).key).toBe(null);
    expect(keyFileBase64(priv).reason).toContain("private key");
    const pub = new TextEncoder().encode(`-----BEGIN PGP PUBLIC KEY BLOCK-----\nComment: x\n\n${"QUJD".repeat(30)}\n=abcd\n-----END PGP PUBLIC KEY BLOCK-----`);
    expect(keyFileBase64(pub).key).toBe("QUJD".repeat(30));
    expect(keyFileBase64(new Uint8Array(100).fill(0xc6)).key).toBe(btoa(String.fromCharCode(...new Uint8Array(100).fill(0xc6))));
    expect(keyFileBase64(new Uint8Array(10)).key).toBe(null);
  });
});

describe("REVIEW FIXES of 22 Dec (before his pull)", () => {
  test("L2: a key this device saw revoked is remembered; a key that appears afterwards is a change, never a silent first look", () => {
    expect(watchState("none", "none")).toBe("no_key");
    expect(watchState("none", w.world_fp)).toBe("changed");
  });
  test("L3: when the world is given NO key, a stale active line never passes check 1", () => {
    expect(keyLineOk(kernel, w.address, l, "none")).toBe(false);
    const ended = v.watch_changed.line!;
    if (ended.kind !== "key.active") expect(keyLineOk(kernel, v.watch_changed.address, ended, "none")).toBe(true);
  });
  test("L1: the owner is told at sign-in for a change, an open alert or a failed record; never for a record still being signed", () => {
    const base = { watch: { ...w, mine: true, alerts: [] }, proof: { ok: true, steps: ["ok", "ok", "ok", "ok", "ok"], reason: null, witness: "same" }, kept: w.world_fp, state: "matches", addr256: "a" } as never;
    expect(watchNeedsOwner(base)).toBe(false);
    expect(watchNeedsOwner({ ...(base as object), state: "changed" } as never)).toBe(true);
    expect(watchNeedsOwner({ ...(base as object), watch: { ...w, mine: true, alerts: v.watch_changed.alerts } } as never)).toBe(true);
    expect(watchNeedsOwner({ ...(base as object), proof: { ok: false, steps: ["fail", "skip", "skip", "skip", "skip"], reason: "log", witness: null } } as never)).toBe(true);
    expect(watchNeedsOwner({ ...(base as object), proof: { ok: false, steps: ["ok", "fail", "skip", "skip", "skip"], reason: "not_signed_yet", witness: null } } as never)).toBe(false);
    expect(watchNeedsOwner({ ...(base as object), watch: { ...w, mine: false }, state: "changed" } as never)).toBe(false);
  });
  test("L1 wiring: the watcher is mounted for every signed-in page, asks only Premium and Max, and the log_agrees word is used", () => {
    expect(read("src/routes/app.tsx")).toContain("<MailKeyWatcher />");
    const wt = read("src/components/app/mailkey/MailKeyWatcher.tsx");
    expect(wt).toContain("isMaxPlan(billed) || isPremiumPlan(billed)");
    expect(wt).toContain("checkMailKey(");
    expect(read("src/lib/mail-key-watch.ts")).toContain("watch.log_agrees === false");
    expect(read("src/components/app/mailkey/MailKeyCards.tsx")).toContain("At every sign-in");
    expect(read("src/components/app/mailkey/MailKeyCards.tsx")).not.toContain("watch?.line?.addr256");
  });
  test("L6 and L7: the engine asks again after signing either way; the feed fills an old gap before a new key", () => {
    const rs = read("server/rust/dnsauth_glue.rs");
    expect(rs).not.toContain("pqc_line_unsigned(&v) && pqc_sign_log().await");
    expect(rs).not.toContain("pqc_line_unsigned(v)) && pqc_sign_log().await");
    expect(read("docs/cursor-work/sql/E261_key_transparency_watch_fresh.sql")).toContain("REVIEW FIX: the old gap is filled before the new key");
  });
});

describe("Business Premium and Business Max are separate (his word: codes ko mix nahi kerna)", () => {
  const prem = read("src/components/app/mailkey/PremiumMailKey.tsx");
  const max = read("src/components/app/mailkey/MaxMailKey.tsx");
  test("each screen is its own file with its own policy, and neither names the other package", () => {
    expect(prem).toContain("PREMIUM_MAIL_KEY");
    expect(max).toContain("MAX_MAIL_KEY");
    expect(prem).not.toMatch(/Business Max|business_max|MaxMailKey|MAX_MAIL_KEY/);
    expect(max).not.toMatch(/Business Premium|business_premium|PremiumMailKey|PREMIUM_MAIL_KEY/);
    expect(prem).not.toContain("@/components/app/mailkey/MaxMailKey");
    expect(max).not.toContain("@/components/app/mailkey/PremiumMailKey");
  });
  test("the policies equal the database's (SQL E261) and the vector", () => {
    const sql = read("docs/cursor-work/sql/E261_key_transparency_watch_fresh.sql");
    expect(sql).toContain("'plan', 'business_premium', 'answer_life_s', 120, 'advised_strength', 'standard'");
    expect(sql).toContain("'plan', 'business_max', 'answer_life_s', 30, 'advised_strength', 'highest'");
    expect(prem).toContain("answerLifeS: 120");
    expect(max).toContain("answerLifeS: 30");
    expect([v.watch_ok.plan, v.watch_ok.advised_strength, v.watch_max.plan, v.watch_max.advised_strength]).toEqual(["business_premium", "standard", "business_max", "highest"]);
  });
  test("no screen tells another package that it has no access, and no technology claim that is not built", () => {
    for (const f of [prem, max, read("src/components/app/mailkey/MailKeyCards.tsx")]) {
      expect(f).not.toMatch(/no access|not on your plan|Upgrade/i);
      expect(f).not.toMatch(/mail is encrypted|encrypts your mail/i);
    }
  });
});
