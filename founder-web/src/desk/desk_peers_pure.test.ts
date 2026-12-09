import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import * as P from "./desk_peers_pure";

const NOW = Date.UTC(2026, 11, 9, 12, 0, 0), BEGIN = Date.UTC(2026, 11, 9, 14, 1, 0) - 5 * 86400000;
const kind = (o: Record<string, unknown> = {}) => ({ kind: "glance", small: false, arrived: 24, accepted: 22, refused: 2, typical_ms: 900, ...o });
const prog = (o: Record<string, unknown> = {}) => ({ peer: "founder-bridge", small: false, arrived: 27, accepted: 25, refused: 2, typical_ms: 950, first_at: NOW - 86400000, last_at: NOW - 60000, kinds: [kind(), kind({ kind: "escalate", arrived: 3, accepted: 3, refused: 0, typical_ms: 1100 })], ...o });
const problem = (o: Record<string, unknown> = {}) => ({ peer: "founder-bridge", lines: 4, recorded: 4, first_at: NOW - 3600000, last_at: NOW - 60000, key: "live", key_at: NOW - 86400000 * 6, ...o });
const base = (o: Record<string, unknown> = {}) => ({
  why: "ok", v: 1, now: NOW, test: false, window: { name: "30d", from: NOW - 30 * 86400000, to: NOW }, min_n: 3,
  programs: [prog({ peer: "unrecorded", arrived: 9, accepted: 8, refused: 1, kinds: [kind({ arrived: 9, accepted: 8, refused: 1 })] }), prog()],
  problems: { "glance:founder-bridge-1": problem(), "glance:old-key": problem({ peer: "unrecorded", lines: 2, recorded: 0 }) },
  labels: { begin: BEGIN, lines: 14 }, ...o,
});

describe("parsePeers", () => {
  test("accepts a closed shape", () => { const v = P.parsePeers(base()); expect(v).not.toBeNull(); expect(v!.programs.length).toBe(2); expect(v!.labels.lines).toBe(14); expect(v!.problems["glance:founder-bridge-1"].peer).toBe("founder-bridge"); });
  test("refuses a wrong why, version, junk and missing parts", () => {
    expect(P.parsePeers(null)).toBeNull(); expect(P.parsePeers([])).toBeNull(); expect(P.parsePeers(base({ why: "not_staff" }))).toBeNull(); expect(P.parsePeers(base({ v: 2 }))).toBeNull(); expect(P.parsePeers(base({ test: "no" }))).toBeNull();
    expect(P.parsePeers(base({ window: { name: "9y", from: 1, to: 2 } }))).toBeNull(); expect(P.parsePeers(base({ labels: null }))).toBeNull(); expect(P.parsePeers(base({ min_n: -1 }))).toBeNull(); expect(P.parsePeers(base({ programs: "x" }))).toBeNull();
  });
  test("refuses a program word that is not on the closed list, and two rows of one program", () => {
    expect(P.parsePeers(base({ programs: [prog({ peer: "someone-else" })] }))).toBeNull();
    expect(P.parsePeers(base({ programs: [prog(), prog()] }))).toBeNull();
    expect(P.parsePeers(base({ problems: { "glance:x1": problem({ peer: "made-up" }) } }))).toBeNull();
    expect(P.parsePeers(base({ programs: [prog({ kinds: [kind({ kind: "invented" })] })] }))).toBeNull();
  });
  test("the small-cell rule is checked: a small cell must be null and a big cell must be a number", () => {
    expect(P.parsePeers(base({ programs: [prog({ small: true, arrived: null, accepted: null, refused: null, typical_ms: null, kinds: [] })] }))).not.toBeNull();
    expect(P.parsePeers(base({ programs: [prog({ small: true, arrived: 2, accepted: null, refused: null, typical_ms: null, kinds: [] })] }))).toBeNull();   // a small number slipped in
    expect(P.parsePeers(base({ programs: [prog({ small: true, arrived: null, accepted: null, refused: null, typical_ms: 500, kinds: [] })] }))).toBeNull();   // a delay built from too few rows
    expect(P.parsePeers(base({ programs: [prog({ arrived: null })] }))).toBeNull();                                                                            // a big cell with no number
    expect(P.parsePeers(base({ programs: [prog({ kinds: [kind({ small: true, arrived: 1 })] })] }))).toBeNull();
  });
  test("refuses a problem with more recorded lines than lines, or an unknown key state", () => {
    expect(P.parsePeers(base({ problems: { "glance:x1": problem({ recorded: 9, lines: 4 }) } }))).toBeNull();
    expect(P.parsePeers(base({ problems: { "glance:x1": problem({ key: "mine" }) } }))).toBeNull();
    expect(P.parsePeers(base({ problems: { ab: problem() } }))).toBeNull();
  });
  test("accepts an empty record: no program, no problem, no label yet", () => {
    const v = P.parsePeers(base({ programs: [], problems: {}, labels: { begin: null, lines: 0 } })); expect(v).not.toBeNull(); expect(P.mapIsEmpty(v!)).toBe(true);
  });
});

describe("the program map", () => {
  const v = P.parsePeers(base())!;
  test("a recorded program comes first, Not recorded last, kinds in words", () => {
    const g = P.mapGroups(v); expect(g.map((x) => x.head.label)).toEqual(["Founder Program", "Not recorded"]);
    expect(g[0].kinds.map((k) => k.label)).toEqual(["Daily glance", "Escalation"]);
    expect(g[0].head.arrived).toBe("27"); expect(g[0].head.through).toBe("25"); expect(g[0].head.refused).toBe("2"); expect(g[0].head.typical).toBe("950 ms"); expect(g[0].kinds[1].typical).toBe("1.10 s");
  });
  test("a small cell says Too few to show for every column and never a number", () => {
    const s = P.parsePeers(base({ programs: [prog({ small: true, arrived: null, accepted: null, refused: null, typical_ms: null, kinds: [kind({ small: true, arrived: null, accepted: null, refused: null, typical_ms: null })] })] }))!;
    const h = P.mapGroups(s)[0].head; for (const c of [h.arrived, h.through, h.refused, h.typical]) expect(c).toBe("Too few to show");
    expect(P.mapGroups(s)[0].kinds[0].typical).toBe("Too few to show");
  });
  test("zero is data: a big cell with zero refused shows 0", () => { const z = P.mapGroups(v)[0].kinds[1]; expect(z.refused).toBe("0"); expect(z.small).toBe(false); });
});

describe("the window of the program answer follows the Refused Crossings range", () => {
  test("it always reaches back at least as far as the problem list", () => { expect(P.windowForRange("1h")).toBe("24h"); expect(P.windowForRange("24h")).toBe("24h"); expect(P.windowForRange("7d")).toBe("30d"); expect(P.windowForRange("30d")).toBe("30d"); expect(P.windowForRange("custom")).toBe("90d"); expect(P.windowForRange("anything else")).toBe("90d"); });
});
describe("the program of each problem", () => {
  const v = P.parsePeers(base())!;
  test("a problem the Hub listed says its program; one it did not list yet is null (not known), never Not recorded, never a guess", () => { expect(P.peerOf(v, "glance:founder-bridge-1")).toBe("founder-bridge"); expect(P.peerOf(v, "glance:old-key")).toBe("unrecorded"); expect(P.peerOf(v, "ANEXO-M-REQ-XXXX")).toBeNull(); expect(P.peerOf(null, "x")).toBeNull(); expect(P.peerOf(v, "constructor")).toBeNull(); expect(P.peerOf(v, "__proto__")).toBeNull(); });
  test("the problems this answer does not know yet are named so the screen can ask once more", () => { expect(P.missingPks(v, ["glance:founder-bridge-1", "ANEXO-M-REQ-XXXX"])).toEqual(["ANEXO-M-REQ-XXXX"]); expect(P.missingPks(null, ["a"])).toEqual([]); });
  test("the chips count and the filter keeps exactly those rows", () => {
    const rows = [{ pk: "glance:founder-bridge-1" }, { pk: "glance:old-key" }, { pk: "ANEXO-M-REQ-XXXX" }];
    expect(P.chips(v, rows.map((r) => r.pk)).map((c) => [c.label, c.n])).toEqual([["All programs", 3], ["Founder Program", 1], ["Not recorded", 1]]);
    expect(P.filterByProgram(rows, v, "all").length).toBe(3); expect(P.filterByProgram(rows, v, "founder-bridge").map((r) => r.pk)).toEqual(["glance:founder-bridge-1"]); expect(P.filterByProgram(rows, v, "unrecorded").map((r) => r.pk)).toEqual(["glance:old-key"]);
  });
  test("the map node writes Program and Bridge with capital letters, the stored id keeps its small letters", () => {
    expect(P.peerLabel("founder-bridge")).toBe("Founder Program"); expect(P.nodeIdLine("founder-bridge")).toBe("Program id founder-Bridge"); expect(P.PEERS["founder-bridge"].id).toBe("founder-bridge");
  });
  test("the card says Sent by, the program id, the key and when it was seen", () => {
    const c = P.card(v, "glance:founder-bridge-1", true, "founder-bridge-1")!; expect(c.sentBy).toBe("Founder Program"); expect(c.recorded).toBe(true); expect(c.programId).toBe("founder-bridge"); expect(c.keyId).toBe("founder-bridge-1"); expect(c.key).toContain("Registered"); expect(c.key).toContain("live"); expect(c.seen).toContain(" to "); expect(c.note).toBe("");
  });
  test("a problem before the labels says Not recorded and does not name a program id", () => {
    const c = P.card(v, "glance:old-key", true, "founder-bridge-1")!; expect(c.sentBy).toBe("Not recorded"); expect(c.recorded).toBe(false); expect(c.programId).toBe("Not recorded"); expect(c.keyId).toBe("founder-bridge-1"); expect(c.key.startsWith("founder-bridge-1 · ")).toBe(true); expect(c.note).toBe("");
  });
  test("a problem this answer does not know has no card at all", () => { expect(P.card(v, "ANEXO-M-REQ-XXXX", true, "k")).toBeNull(); expect(P.card(null, "glance:x", true, "k")).toBeNull(); });
  test("a problem with only some labelled lines says so", () => {
    const x = P.parsePeers(base({ problems: { "glance:mix-key": problem({ lines: 6, recorded: 2 }) } }))!; expect(P.card(x, "glance:mix-key", true, "founder-bridge-1")!.note).toContain("2 of its 6 lines");
  });
  test("key words: retired and not on the list", () => {
    const x = P.parsePeers(base({ problems: { "glance:a1b": problem({ key: "retired" }), "glance:c1d": problem({ key: "unlisted", key_at: null }) } }))!;
    expect(P.card(x, "glance:a1b", true, "k1")!.key).toContain("retired"); expect(P.card(x, "glance:c1d", true, "k2")!.key).toBe("Key not on the Hub's list");
  });
});

describe("the ruler and the seal", () => {
  const v = P.parsePeers(base())!;
  test("the labels begin point sits inside the 30 day bar", () => { const r = P.ruler(v, true); expect(r.beginPct).not.toBeNull(); expect(r.beginPct!).toBeGreaterThan(0); expect(r.beginPct!).toBeLessThanOrEqual(100); expect(r.begin).toContain("Labels begin"); expect(r.lines).toBe("14 lines carry a label"); });
  test("no label yet = no blue part", () => { const e = P.parsePeers(base({ labels: { begin: null, lines: 0 } }))!; const r = P.ruler(e, true); expect(r.beginPct).toBeNull(); expect(r.begin).toBe("No program label yet"); });
  test("a label older than 30 days sits at the left edge", () => { const o = P.parsePeers(base({ labels: { begin: NOW - 90 * 86400000, lines: 3 } }))!; expect(P.ruler(o, true).beginPct).toBe(0); });
  test("the seal words for ok, broken, empty and not yet checked", () => {
    expect(P.sealLine({ result: "ok", rows: 14, checkedAt: NOW }, 14)).toBe("Program record checks out: 14 lines, nothing changed after it was written.");
    expect(P.sealLine({ result: "broken", rows: 14, checkedAt: NOW }, 14)).toContain("does NOT check out");
    expect(P.sealLine({ result: "ok", rows: 0, checkedAt: NOW }, 0)).toContain("no lines yet"); expect(P.sealLine(null, 0)).toContain("no lines yet"); expect(P.sealLine(null, 5)).toContain("press Check record");
  });
  test("parseCheck is strict", () => {
    expect(P.parseCheck({ why: "ok", result: "ok", rows: 3, checked_at: NOW })).not.toBeNull(); expect(P.parseCheck({ why: "ok", result: "maybe", rows: 3, checked_at: NOW })).toBeNull(); expect(P.parseCheck({ why: "slow_down" })).toBeNull(); expect(P.parseCheck({ why: "ok", result: "ok", rows: -1, checked_at: NOW })).toBeNull();
  });
});

describe("the request and the words", () => {
  test("the request is a window word and the test switch only", () => { expect(P.requestBody("24h", false)).toEqual({ window: "24h", test: false }); expect(P.requestBody("90d", true)).toEqual({ window: "90d", test: true }); expect(P.requestBody("7d" as never, false)).toBeNull(); });
  test("error words never promise a retry by the Hub", () => { expect(P.errorWords(403)).toContain("do not have access"); expect(P.errorWords(429)).toContain("Wait"); expect(P.errorWords(503)).toContain("nothing is shown"); });
  test("the label note says the label is chosen by the sender and the signatures are the proof", () => { expect(P.LABEL_NOTE).toContain("label the sender put on its own request"); expect(P.LABEL_NOTE).toContain("proof, not the label"); expect(P.LABEL_NOTE).toContain("never guessed"); });
  test("no chart: the pure file draws nothing and holds no random or sample data", () => {
    const t = readFileSync(new URL("./desk_peers_pure.ts", import.meta.url), "utf8").split("\n").filter((l) => !l.trim().startsWith("//")).join("\n");
    for (const bad of ["Math.random", "sample", "mock", "svg", "canvas", "fetch(", "localStorage"]) expect(t.toLowerCase().includes(bad.toLowerCase())).toBe(false);
  });
});

describe("the words of demo V2 are the words of the screen", () => {
  const d = readFileSync(new URL("../../../docs/claude/anexomail-command-center/admin-desk/demo/PEER-SCREEN-DEMO-V2-09DEC.html", import.meta.url), "utf8").replace(/&#39;/g, "'");
  test("every sentence the screen shows to the Hub's people is in the demo, word for word", () => {
    for (const w of [P.MAP_TITLE, P.LABEL_NOTE, P.MAP_EMPTY, P.FILTER_EMPTY, P.RULER_NOTE, P.FILTER_EMPTY_TAIL]) expect(d).toContain(w);
    expect(d).toContain(P.MAP_NOTE.split(" Typical delay")[0]);
    for (const w of ["Program / request", "Got through", "All programs", "Founder program", "Not recorded", "Too few to show", "Hub door", "closed requests only, HTTP/3", "Sent by", "Program id", "First and last seen", "Program record checks out", "Check again", "Labels begin"]) expect(d).toContain(w);
  });
  test("the only words that differ from the demo are named: Typical delay (the real number is the middle value, not an average) and the capital letters of Founder Program and founder-Bridge (his word)", () => { expect(d).toContain("Average delay"); expect(d).toContain("Founder program"); expect(d).toContain("program id founder-bridge"); expect(P.MAP_NOTE).toContain("Typical delay is the middle value of the real rows, never an average."); });
});
