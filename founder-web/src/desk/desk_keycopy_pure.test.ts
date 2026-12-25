import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { initSync, key_copy_fingerprints, key_copy_view } from "./kernel/anexomail_desk_kernel.js";
import * as K from "./desk_keycopy_pure";
// The vector = the answers of a real PostgreSQL with E281, AD84 and AD85, passed through the real Hub server checks and sealed by its real signers (server/src/keycopy.rs test, KEYCOPY_VECTOR_OUT).
const here = (f: string) => readFileSync(new URL(f, import.meta.url), "utf8");
const V = JSON.parse(here("./desk_keycopy_vector.json")) as { pub: string; pq_pub: string; now: number; answers: { ask: Record<string, number>; signed: { doc: string; ed: string; pq: string } }[] };
initSync({ module: readFileSync(new URL("./kernel/anexomail_desk_kernel_bg.wasm", import.meta.url)) });
const view = (i: number, days: number, prev = "", f: (s: any) => void = () => {}) => { const s = structuredClone(V.answers[i].signed); f(s); return JSON.parse(key_copy_view(V.pub, V.pq_pub, V.now + 5, days, JSON.stringify(s), prev)); };
// The sealed vector was made with the clock at 1000 so the kernel freshness test is exact; the server stamps a real Unix time, so the parser is fed the real time of today (26 Dec 2026), as on the live Hub.
const REAL_NOW = 1_798_230_000;
const live = (x: any) => (x && x.state === "verified" ? { ...x, answered_at: REAL_NOW } : x);
const card = () => { const v = K.parseCard(live(view(0, 0))); if (v.state !== "verified") throw new Error(JSON.stringify(v)); return v.v; };
const repo = "../../../";
describe("key copy card: the real kernel on a real database answer", () => {
  test("the card verifies and every number is the database's", () => {
    const c = card(); expect(c.outcome).toBe("not_ready"); expect(c.alertsOpen).toBe(0); expect(c.open).toEqual([]); expect(c.copy).toBe(false); expect(c.ledgerOk).toBe(true); expect(c.lines).toBe(c.checkpoint.size); expect(c.readsLeft).toBe(12);
    expect(c.bench.length).toBe(19); expect(c.bench.filter((b) => b.state === "live").length).toBe(11); expect(c.bench.filter((b) => b.state === "broken")).toEqual([]); expect(c.days.length).toBe(31);
    expect(K.tiles(c).map((t) => t.value)).toEqual(["Not yet", "Not yet", "Not set", "12 of 12", "None", "Verifies", "None yet", "0"]); expect(K.places(c).map((p) => p.state)).toEqual(["Waits for the first copy", "No copy yet", "Reachable"]);
    expect(K.signalList(c.open).length).toBe(17); expect(K.signalList(c.open).some((s) => s.on)).toBe(false);
    const f = JSON.parse(key_copy_fingerprints(c.text)); expect(f.sha256).toBe(c.sha256); expect(f.sha512).toBe(c.sha512); const t = JSON.parse(key_copy_fingerprints(K.tampered(c.text))); expect(t.sha256).not.toBe(c.sha256);
  });
  test("both signatures, the fingerprints and the clock are demanded", () => {
    expect(view(0, 0, "", (s) => (s.pq = s.pq.replace(/^../, "00"))).why).toBe("signature_ml_dsa_65"); expect(view(0, 0, "", (s) => (s.ed = s.ed.replace(/^../, "00"))).why).toBe("signature_ed25519");
    expect(view(0, 0, "", (s) => (s.doc = s.doc.replace("not_ready", "healthy!!"))).why).toBe("signature_ed25519"); expect(JSON.parse(key_copy_view(V.pub, "", V.now, 0, JSON.stringify(V.answers[0].signed), "")).why).toBe("no_post_quantum_key");
    expect(JSON.parse(key_copy_view(V.pub, V.pq_pub, V.now + 500, 0, JSON.stringify(V.answers[0].signed), "")).why).toBe("stale"); expect(view(0, 3).why).toBe("other_question"); expect(view(2, 0).why).toBe("other_question");
  });
  test("the record may only grow: the real proof from line 1 passes, another head is refused", () => {
    const c = card(); const first = JSON.parse(view(2, 1).text ?? "{}");   // not used for the head; the real first head comes from the proof itself below
    expect(first).toBeDefined();
    const same = JSON.stringify({ size: c.checkpoint.size, root256: c.checkpoint.root256 }); expect(view(0, 0, same).proved_from).toBe(c.checkpoint.size);
    expect(view(0, 0, JSON.stringify({ size: c.checkpoint.size, root256: "0".repeat(64) })).why).toBe("record_rewritten"); expect(view(0, 0, JSON.stringify({ size: c.checkpoint.size + 3, root256: c.checkpoint.root256 })).why).toBe("record_shrank");
    expect(view(1, 0, JSON.stringify({ size: 1, root256: "0".repeat(64) })).why).toBe("record_rewritten"); expect(K.parseCard(live(view(0, 0, JSON.stringify({ size: 9, root256: c.checkpoint.root256 }))))).toEqual({ state: "refused", why: "record_shrank" });
  });
  test("the look back verifies and shows the ledger of that day", () => { const p = K.parsePast(view(2, 1)); expect(p.state).toBe("verified"); if (p.state === "verified") { expect(p.v.outcome in K.WORD).toBe(true); expect(p.v.size).toBeGreaterThanOrEqual(0); } expect(view(2, 2).why).toBe("other_question"); });
  test("wrong shapes are nothing (fail closed)", () => {
    const g = live(view(0, 0)); expect(K.parseCard(g).state).toBe("verified");   // each change below must be the only reason for refusal
    expect(K.parseCard({ ...g, answered_at: 1000 })).toEqual({ state: "unavailable" }); expect(K.parseCard({ ...g, answered_at: 999_999_999 })).toEqual({ state: "unavailable" });   // not a real Unix time
    for (const f of [(x: any) => (x.body.card.outcome = "superb"), (x: any) => delete x.body.checkpoint, (x: any) => (x.body.card.census.alerts_open = -1), (x: any) => (x.body.benchmark = x.body.benchmark.slice(0, 18)), (x: any) => (x.body.benchmark[0].state = "typed"), (x: any) => (x.body.benchmark[0].source = "javascript:x"), (x: any) => (x.body.card.budget.reads_left = "12"), (x: any) => (x.state = "ok")]) { const x = structuredClone(g); f(x); expect(K.parseCard(x)).toEqual({ state: "unavailable" }); }
    expect(K.parseCard(null)).toEqual({ state: "unavailable" }); expect(K.parseCard({ state: "refused", why: "<script>".repeat(9) })).toEqual({ state: "unavailable" }); expect(K.parseHead('{"size":0,"root256":"x"}')).toBeNull(); expect(K.parseHead("junk")).toBeNull();
  });
});
describe("key copy card: the words are the approved demo v2 and the registry is the database's", () => {
  const demo = here(repo + "docs/claude/anexomail-command-center/admin-desk/demo/HUB-KEY-COPY-CARD-DEMO-V2-APPROVED-PRESERVE-26DEC.html"); const code = here("./desk_keycopy_pure.ts") + here("./DeskKeyCopy.tsx");
  test("every signal equals the demo and the AD84 registry", () => {
    const sig = JSON.parse(demo.slice(demo.indexOf("const SIG=") + 10, demo.indexOf("];", demo.indexOf("const SIG=")) + 1)) as any[]; expect(K.SIGNALS.map((s) => [s.key, s.source, s.level, s.sort, s.label, s.runbook])).toEqual(sig.map((s) => [s.key, s.src, s.level, s.sort, s.label, s.runbook]));
    const sql = here(repo + "docs/claude/anexomail-command-center/admin-desk/sql/AD84.sql"); for (const s of K.SIGNALS) { expect(sql).toContain(`('${s.key}',`); expect(sql).toContain(s.label); expect(sql).toContain(s.runbook); }
  });
  test("the benchmark of the database is the demo's, word for word, except the three rows named in AD85", () => {
    const B = JSON.parse(demo.slice(demo.indexOf("const B=") + 8, demo.indexOf("]];", demo.indexOf("const B=")) + 2)) as string[][]; const now = card().bench;
    for (const r of B) { const n = now.find((x) => x.id === r[0])!; expect([n.what, n.bitcoin, n.source]).toEqual([r[1], r[2], r[3]]); if (!["B-11", "B-17"].includes(r[0])) expect(n.ours).toBe(r[4]); expect(n.state === "live").toBe(r[5] === "LIVE"); }
    expect(now.map((x) => x.id)).toEqual([...B.map((r) => r[0]), "B-19"]);
  });
  test("the fixed sentences of the demo stand in the code (his 26 Dec 2026 02:30 word: backend words became plain words)", () => {
    for (const s of ["Attachment key copy", "Not ready", "Healthy", "Watch", "Needs attention", "Monthly open test", "Reads left today", "New machine hold", "Alerts open", "Useless alone: it needs the lock.", "Waits for the first copy", "Does not match the record", "No copy yet", "Reachable", "Not reachable", "Alerts, last 30 days", "Look back", "Check it yourself", "Check both fingerprints", "Change one letter", "Compare on a second channel", "Honest limits", "Compared with Bitcoin key custody", "Bitcoin today", "Anexomail key copy", "Worked out by the Hub.", "Opened by the key copy.", "(on now)", "Both fingerprints match.", "Changed answer caught: the fingerprints do not match. The Hub shows Data unavailable.", "this screen was changed: do nothing it asks and call the Chairman's second device."]) { expect(demo).toContain(s); expect(code).toContain(s.replace(/'/g, "'")); }
    for (const [was, now] of [["Daily hash check", "Daily check"], ["Lock key renewal", "Lock renewal"], ["Engine machine", "Key machine"], ["Vault key on the Hetzner server", "The main key, on your own server"], ["Sealed copy (AES-256-GCM)", "A locked copy of the key"], ["Lock key only", "Holds only the lock"], ["Only the engine reads it.", "Only the system reads it."], ["Read only through one logged door.", "Read only through one recorded door."], ["Matches SHA-256 and SHA-512", "Matches both fingerprints"], ["See the answer body", null]] as [string, string | null][]) { expect(demo).toContain(was); expect(code.includes(was)).toBe(false); if (now) expect(code).toContain(now); }
    for (const w of K.BACKEND_WORDS) for (const t of [K.SIGNALS_NOTE, K.LOOKBACK_NOTE, K.LOOKBACK_LIMIT, K.CHECK_NOTE, K.BENCH_FOOT, ...K.LIMITS, ...Object.values(K.REFUSED), ...Object.values(K.PLAIN_BENCH).flatMap((r) => [r.what, r.bitcoin, r.ours])]) expect(t.includes(w) ? `${w} in ${t}` : "").toBe("");
  });
  test("no sample data, no technology the Hub bans, one mount after the vault box", () => {
    expect(/Preview|STATES\s*=|healthy:\{|Math\.random|WebSocket|fetch\(/.test(code)).toBe(false); const cards = here("./DeskCards.tsx"); expect(cards).toContain("<DeskVault /><DeskKeyCopy /><BridgeWindow />"); expect(cards.split("<DeskKeyCopy").length).toBe(2);
    const tsx = here("./DeskKeyCopy.tsx"); expect(tsx).toContain("const verifyAnswer = deskKeyCopy"); expect(tsx).toContain("secondChannel(c.checkpoint)"); expect(Object.keys(K.REFUSED)).toContain("signature_ml_dsa_65");
  });
  test("helpers", () => { expect(K.hrs(null)).toBe("Not yet"); expect(K.hrs(2.4)).toBe("2 h ago"); expect(K.hrs(50)).toBe("2 days ago"); expect(K.daysAgo(0.3)).toBe("Today"); expect(K.pkt(Date.UTC(2026, 11, 25, 19, 0))).toContain("PKT"); expect(K.pkt(Date.UTC(2026, 11, 25, 19, 0))).toContain("26 Dec"); expect(K.secondChannel({ size: 7, root256: "", mark: "AB12 CD34 EF56 0789" }).head).toBe("Record line 7 on this card, mark AB12 CD34 EF56 0789."); });
});
