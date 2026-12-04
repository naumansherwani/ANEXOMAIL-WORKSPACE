import { readFileSync } from "node:fs";
import { describe, expect, test } from "bun:test";
import * as P from "./command_center_pure";

const f = (o: Partial<P.Form> = {}): P.Form => ({ requestId: "a1b2c3d4e5f60718", company: "acme-trading", reason: "payment_not_active", priority: "urgent", note: "Customer asks for a call today.", ...o });
describe("send form (F4-3)", () => {
  test("a good form can go and the body has exactly the five keys the server wants", () => {
    expect(P.canSend(f())).toBe(true);
    expect(Object.keys(P.sendBody(f())).sort()).toEqual(["company", "note", "priority", "reason", "request_id"]);
  });
  test("only money reasons are offered, no refund word, every offered word is one the server knows", () => {
    expect(P.FORM_REASONS.map((r) => r.word)).toEqual(["payment_not_active", "grace_period", "suspended", "limit_reached", "payment_dispute", "billing_error", "suspected_payment_fraud", "other"]);
    expect(P.REASONS.some((r) => /refund/i.test(r.label + r.word))).toBe(false);
    expect(P.REASONS.map((r) => r.word).sort()).toEqual(["attachment_blocked", "billing_error", "cannot_sign_in", "features_missing", "grace_period", "limit_reached", "mail_not_delivered", "many_customers", "other", "payment_dispute", "payment_not_active", "suspected_payment_fraud", "suspended"]);
  });
  test("F4-80 the page word list equals the SQL registry (word, label, money), no refund or credit word, new words are money words", () => {
    const sql = readFileSync("../docs/cursor-work/sql/E217_founder_money_reasons.sql", "utf8");
    const rows = [...sql.matchAll(/^\s*\('([a-z_]+)', '([^']+)', (true|false), 'E2\d\d'\)/gm)].map((m) => ({ word: m[1], label: m[2], money: m[3] === "true" }));
    expect(rows.length).toBe(13);
    expect([...P.REASONS].map((r) => ({ word: r.word, label: r.label, money: r.money }))).toEqual(rows.map((r) => ({ word: r.word, label: r.label, money: r.money })).sort((a, b) => P.REASONS.findIndex((x) => x.word === a.word) - P.REASONS.findIndex((x) => x.word === b.word)));
    expect(P.REASONS.some((r) => /(refund|credit|compensat|discount)/i.test(r.word + r.label))).toBe(false);
    for (const w of ["payment_dispute", "billing_error", "suspected_payment_fraud"]) expect(P.FORM_REASONS.some((r) => r.word === w)).toBe(true);
    expect(P.problems(f({ reason: "payment_dispute" }))).toEqual([]);
  });
  test("a non-money reason is refused before sending", () => { expect(P.problems(f({ reason: "mail_not_delivered" })).map((x) => x.field)).toEqual(["reason"]); });
  test("company id with a space or too short is refused", () => {
    expect(P.problems(f({ company: "Acme Trading" })).map((x) => x.field)).toEqual(["company"]);
    expect(P.problems(f({ company: "ab" })).length).toBe(1);
  });
  test("note: 280 is the top, 281 is refused; promise and money words are refused like the server does", () => {
    expect(P.problems(f({ note: "x".repeat(280) })).length).toBe(0);
    expect(P.problems(f({ note: "x".repeat(281) })).length).toBe(1);
    for (const w of ["We promise a fix", "give a Discount", "check the invoice", "about £50", "a refund", "credit him", "the price"]) expect(P.problems(f({ note: w })).map((x) => x.field)).toEqual(["note"]);
  });
  test("request id: 32 hex characters from 16 bytes, and it passes the server rule", () => {
    const id = P.newRequestId(); expect(id.length).toBe(32); expect(P.REQUEST_ID_OK.test(id)).toBe(true);
    expect(P.newRequestId()).not.toBe(id);
  });
  test("answers of the escalate door in plain words", () => {
    expect(P.sendResult(200, { queued: true, duplicate: false }).ok).toBe(true);
    expect(P.sendResult(200, { queued: true, duplicate: true }).text).toContain("twice");
    expect(P.sendResult(200, { why: "bad_input", queued: false }).ok).toBe(false);
    expect(P.sendResult(503, null).text).toContain("Nothing was sent");
  });
});
describe("sent list (F4-4, F4-6)", () => {
  test("every state has plain words and a tone", () => {
    expect(P.statusOf({ state: "sent", word: null, attempts: 1 })).toEqual({ text: "Delivered, a case is open", tone: "ok" });
    expect(P.statusOf({ state: "failed", word: "timeout", attempts: 2 }).text).toBe("Will try again, tried 2 of 8");
    expect(P.statusOf({ state: "quarantined", word: null, attempts: 8 }).tone).toBe("bad");
    expect(P.statusOf({ state: "refused", word: "purpose", attempts: 1 }).text).toBe("Refused: Not allowed");
    expect(P.statusOf({ state: "waiting", word: "off", attempts: 0 }).text).toBe("The connection is off");
  });
  test("answer time counts down and goes overdue", () => {
    expect(P.dueText(1000 + 38 * 60, 1000)).toBe("Due in 38 min");
    expect(P.dueText(1000 + 3 * 3600, 1000)).toBe("Due in 3 h");
    expect(P.dueText(1000 - 20 * 60, 1000)).toBe("Overdue 20 min");
    expect(P.dueText(null, 1)).toBe("No answer time yet");
  });
  test("case text and activity never show the note", () => {
    expect(P.caseText(null)).toBe("No case yet"); expect(P.caseText(20417)).toBe("Case 20417");
    const it = { id: 1, request_id: "r", company: "acme-trading", reason: "other", priority: "urgent", state: "sent", word: null, attempts: 1, case_no: 20417, duplicate: false, target_minutes: 60, due_at: 5, at: 1, note: "SECRET" } as any;
    expect(JSON.stringify(P.activity([it]))).not.toContain("SECRET");
    expect(P.activity([it])[0].sub).toContain("Case 20417");
  });
});
describe("connection and counts (F4-2, F4-5)", () => {
  test("honest lines: paused, not set up, waiting for the check, off, connected, not answering, checking", () => {
    expect(P.connection({ why: "ok", paused: true }, null).text).toBe("Paused");
    expect(P.connection({ why: "ok", key_registered: false }, null).text).toBe("Not set up");
    expect(P.connection({ why: "ok", key_registered: true, ceremony_done: false }, null).text).toBe("Waiting for the key check");
    expect(P.connection({ why: "ok", key_registered: true, ceremony_done: true }, { why: "off" }).text).toBe("Off");
    expect(P.connection({ why: "ok", key_registered: true, ceremony_done: true }, { why: "ok", counts: {} }).tone).toBe("ok");
    expect(P.connection(null, { why: "sig" }).text).toBe("Not answering");
    expect(P.connection(null, null).text).toBe("Checking");
  });
  test("Connected is never claimed without a real answer", () => { expect(P.connection({ why: "ok", key_registered: true, ceremony_done: true }, null).text).not.toBe("Connected"); });
  test("tiles: counts only, hidden small cells never guessed, no answer = no tiles", () => {
    expect(P.tiles(null)).toEqual([]); expect(P.tiles({ why: "off" })).toEqual([]);
    const t = P.tiles({ why: "ok", counts: { alerts_open_high: 1, alerts_open_low: 2, cases_open_billing: "<3", cases_open_support: 9, escalations_24h_urgent: 0 } });
    expect(t.find((x) => x.label === "Alerts")!.value).toBe("3");
    expect(t.find((x) => x.label === "Waiting cases")!.value).toBe("9+");
    expect(t.find((x) => x.label === "Escalations")!.value).toBe("0");
  });
  test("key age words", () => { expect(P.keyNote("red")).toContain("too old"); expect(P.keyNote("green")).toBeNull(); });
});
describe("his laws on the words of this screen", () => {
  test("receipt: only a delivered matter with a real request id has the button", () => {
    expect(P.receiptAvailable({ state: "sent", request_id: "req_0123456789abcdef" })).toBe(true);
    expect(P.receiptAvailable({ state: "queued", request_id: "req_0123456789abcdef" })).toBe(false);
    expect(P.receiptAvailable({ state: "sent", request_id: "short" })).toBe(false);
    expect(P.receiptBody("req_0123456789abcdef")).toEqual({ request_id: "req_0123456789abcdef" });
  });
  test("receipt: a good answer becomes a file, anything else says so in plain words and fakes nothing", () => {
    const good = { why: "ok", case_no: "CASE-42", file_name: "receipt-CASE-42.json", receipt: { v: 1, note: "n", ed: "e", pq: "p", proof: [] } };
    const r = P.receiptResult(200, good); expect(r.ok).toBe(true); if (r.ok) { expect(r.fileName).toBe("receipt-CASE-42.json"); expect(JSON.parse(r.json).v).toBe(1); expect(r.text).toContain("CASE-42"); }
    expect(P.receiptResult(200, { ...good, file_name: "../evil.json" }).ok).toBe(false);
    expect(P.receiptResult(200, { ...good, receipt: { v: 2 } }).ok).toBe(false);
    expect(P.receiptResult(200, { why: "not_delivered" }).ok).toBe(false);
    expect(P.receiptResult(200, { why: "off" }).text).toContain("switched off");
    expect(P.receiptResult(503, null).text).toContain("not available");
    expect(P.receiptResult(401, null).text).toContain("sign in");
  });
  test("no banned word and no outside product name in any word the screen can show", () => {
    const all = JSON.stringify([P.REASONS, P.PRIORITIES, P.unavailableText]).toLowerCase() + Object.values((P as any)).filter((x) => typeof x === "function").length;
    for (const w of P.BANNED_ON_SCREEN) expect(all.includes(w)).toBe(false);
  });
});

// F4-45: the receipt is saved only when the kernel has proved it and named the same case
test("F4-45 receiptKernelGate saves only a kernel-proved receipt of the named case", () => {
  const ok = { ok: true as const, text: "", fileName: "receipt-CASE-1.json", json: "{}", keys: { ed_pk: "a", pq_pk: "b" }, caseNo: "CASE-1" };
  expect(P.receiptKernelGate(ok, { ok: true, case_no: "CASE-1" }).save).toBe(true);
  expect(P.receiptKernelGate(ok, { ok: true, case_no: "CASE-2" }).save).toBe(false);
  expect(P.receiptKernelGate(ok, { ok: false }).save).toBe(false);
  expect(P.receiptKernelGate(ok, null).save).toBe(false);
  expect(P.receiptKernelGate({ ...ok, keys: null }, { ok: true, case_no: "CASE-1" }).save).toBe(false);
  expect(P.receiptKernelGate(ok, { ok: false }).text).toContain("could not prove");
});
test("F4-45 receiptResult carries the two public keys only when they are plain short strings", () => {
  const r = { v: 1, note: "n", ed: "e", pq: "p", proof: [] };
  const o = P.receiptResult(200, { why: "ok", case_no: "CASE-1", file_name: "receipt-CASE-1.json", receipt: r, keys: { ed_pk: "AAAA", pq_pk: "BBBB", fingerprint: "ff" } });
  expect(o.ok && o.keys).toEqual({ ed_pk: "AAAA", pq_pk: "BBBB" });
  const bad = P.receiptResult(200, { why: "ok", case_no: "CASE-1", file_name: "receipt-CASE-1.json", receipt: r, keys: { ed_pk: 5, pq_pk: "B" } });
  expect(bad.ok && bad.keys).toBe(null);
});

test("F4-59 placesLine says Saved in N of 2 places in plain words and never invents a number", () => {
  expect(P.placesLine({ why: "ok", of: 2, latest_kept: 2, heads: 5, in_two_places: 5, waiting_for_witness: 0 })).toEqual({ chip: "Saved in 2 of 2 places", sub: "5 of 5 records are in both places.", tone: "ok" });
  const one = P.placesLine({ why: "ok", latest_kept: 1, heads: 4, in_two_places: 2, waiting_for_witness: 2 });
  expect(one?.chip).toBe("Saved in 1 of 2 places"); expect(one?.tone).toBe("warn"); expect(one?.sub).toContain("2 waiting for the second place");
  expect(P.placesLine({ why: "ok", heads: 0, latest_kept: 0 })?.tone).toBe("none");
  expect(P.placesLine({ why: "unavailable" })?.chip).toContain("data unavailable");
  expect(P.placesLine(undefined)).toBeNull(); expect(P.placesLine(null)).toBeNull(); expect(P.placesLine({ why: "other" })).toBeNull();
  expect(P.placesLine({ why: "ok", latest_kept: 9, heads: 3, in_two_places: -2 })?.chip).toBe("Saved in 2 of 2 places");
});

test("connection orb: no part-filled arc anywhere, only the glass orb and the aurora ring", async () => {
  const fs = await import("node:fs");
  const s = fs.readFileSync(new URL("./CommandCenter.tsx", import.meta.url), "utf8");
  expect(s.includes("strokeDashoffset")).toBe(false);
  expect(s.includes("cc-aurora")).toBe(true);
  const c = fs.readFileSync(new URL("./command_center.css", import.meta.url), "utf8");
  expect(c.includes('html[data-connorb="off"]')).toBe(true);
});

test("connection orb keeps its own switch: Animations None cannot stop it, h2 is left aligned", () => {
  const c = readFileSync(new URL("./command_center.css", import.meta.url), "utf8");
  expect(c.includes('html:not([data-connorb="off"]) .cc-ring .cc-aurora{animation:ccaurora 6s linear infinite!important}')).toBe(true);
  expect(c.includes("align-self:flex-start")).toBe(true);
});

test("connection ring has no filled bowl: only the ring and the word", () => {
  const c = readFileSync(new URL("./command_center.css", import.meta.url), "utf8");
  expect(c.includes("radial-gradient(circle at 40% 35%")).toBe(false);
  expect(c.includes(".cc-orb{position:absolute;inset:14%;border-radius:50%;display:grid;place-items:center;background:none;box-shadow:none}")).toBe(true);
});

test("aurora ring colours are preserved (his word, navy blue violet)", () => {
  const c = readFileSync(new URL("./command_center.css", import.meta.url), "utf8");
  expect(c.includes("conic-gradient(from 0deg,#1b2f66,#2c4f93,#4a76c4,#6d5bd0,#4a3a9a,#1b2f66)")).toBe(true);
});

test("connection panel: headline, toggle on the right, small heading under the sentence, no big Off word", () => {
  const s = readFileSync(new URL("./CommandCenter.tsx", import.meta.url), "utf8");
  expect(s.includes("Your link to the Command Center")).toBe(false);
  expect(s.indexOf("{conn.sub}")).toBeLessThan(s.indexOf("Command Center connection"));
  expect(s.includes("cc-sw")).toBe(true);
  expect(s.includes("Connection closed")).toBe(false);
});

test("connection headline margin cannot be auto (left edge with the other lines)", () => {
  const css = require("fs").readFileSync(require("path").join(__dirname, "command_center.css"), "utf8");
  expect(css).toContain(".cc .cc-top{justify-content:flex-end}");
});

test("connection pop-up only on a real change", () => {
  const off = { text: "Off", sub: "", tone: "wait" } as P.Conn, on = { text: "Connected", sub: "", tone: "ok" } as P.Conn, load = { text: "Connecting", sub: "", tone: "wait" } as P.Conn;
  expect(P.connToast(null, off).text).toBeNull();
  expect(P.connToast(null, on).text).toBeNull();
  expect(P.connToast(false, load).text).toBeNull();
  expect(P.connToast(false, off).text).toBeNull();
  expect(P.connToast(false, on).text).toBe("Command Center connection is on");
  expect(P.connToast(true, off).text).toBe("Command Center connection is now off");
  const src = readFileSync(new URL("./CommandCenter.tsx", import.meta.url), "utf8");
  expect(src).not.toContain("connHeadline(conn)");
});

test("pop-up tick is green on and red off", () => {
  const css = readFileSync(new URL("./command_center.css", import.meta.url), "utf8");
  expect(css).toContain(".cc-toast.off b{background:#d0434d}");
  expect(readFileSync(new URL("./CommandCenter.tsx", import.meta.url), "utf8")).toContain('toastOn ? "" : " off"');
});

test("hand law: toggles and switches show the hand cursor (founder and Hub share styles.css)", () => {
  const css = readFileSync(new URL("./styles.css", import.meta.url), "utf8");
  expect(css).toContain('[role="switch"],.cc-sw,.s2sw');
  expect(css).toContain("cursor:pointer");
  expect(css).toContain("cursor:not-allowed");
  expect(readFileSync(new URL("./desk/main.tsx", import.meta.url), "utf8")).toContain('"../styles.css"');
});
