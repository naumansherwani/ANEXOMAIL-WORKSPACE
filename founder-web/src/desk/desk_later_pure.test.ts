import { beforeEach, describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
const store: Record<string, string> = {};
const events: string[] = [];
(globalThis as any).window = { localStorage: { getItem: (k: string) => (k in store ? store[k] : null), setItem: (k: string, v: string) => { store[k] = v; }, removeItem: (k: string) => { delete store[k]; } }, dispatchEvent: (e: { type: string }) => { events.push(e.type); return true; } };
(globalThis as any).Event = class { type: string; constructor(t: string) { this.type = t; } };
(globalThis as any).document = { documentElement: { setAttribute: () => undefined } };
const m = await import("./desk_later_pure");
const sync = await import("./desk_settings_sync");
const sp = await import("./desk_settings_pure");
beforeEach(() => { for (const k of Object.keys(store)) delete store[k]; events.length = 0; });
const NOW = Date.parse("2026-12-08T12:00:00Z");
const f = (o: Partial<ReturnType<() => import("./desk_later_pure").LaterForm>> = {}) => ({ key: "appearance.density", to: "compact", whenMs: NOW + 3_600_000, safetyS: 3600 as number | null, reason: "Try the compact list this evening", ...o });

describe("Apply later: the form is checked in plain words before the door is asked", () => {
  test("a good form has no problem", () => { expect(m.laterProblem(f(), NOW)).toBeNull(); });
  test("every limit of the SQL is a plain sentence here", () => {
    expect(m.laterProblem(f({ key: "nope.key" }), NOW)).toContain("Choose a setting");
    expect(m.laterProblem(f({ to: "huge" }), NOW)).toContain("not one this setting accepts");
    expect(m.laterProblem(f({ to: "comfortable" }), NOW)).toContain("already has that value");
    expect(m.laterProblem(f({ whenMs: NaN }), NOW)).toContain("Choose the time");
    expect(m.laterProblem(f({ whenMs: NOW + 30_000 }), NOW)).toContain("at least 1 minute");
    expect(m.laterProblem(f({ whenMs: NOW + 61_000 }), NOW)).toBeNull();
    expect(m.laterProblem(f({ whenMs: NOW + 91 * 86_400_000 }), NOW)).toContain("within the next 90 days");
    expect(m.laterProblem(f({ whenMs: NOW + 90 * 86_400_000 }), NOW)).toBeNull();
    expect(m.laterProblem(f({ safetyS: 77 }), NOW)).toContain("safety timer");
    expect(m.laterProblem(f({ safetyS: null }), NOW)).toBeNull();
    expect(m.laterProblem(f({ reason: "short" }), NOW)).toContain("at least 8");
    expect(m.laterProblem(f({ reason: "x".repeat(301) }), NOW)).toContain("within 300");
  });
  test("a text row refuses control characters and a too long value", () => {
    expect(m.laterProblem(f({ key: "personal.display_name", to: "Ana\u0007" }), NOW)).toContain("not allowed");
    expect(m.laterProblem(f({ key: "personal.display_name", to: "x".repeat(61) }), NOW)).toContain("too long");
    expect(m.laterProblem(f({ key: "personal.display_name", to: "Ana" }), NOW)).toBeNull();
  });
  test("the value a row already has now is the same value, even from the stored cache", () => { store["hub.set.appearance.density"] = "compact"; expect(m.laterProblem(f(), NOW)).toContain("already has that value"); });
});

describe("Apply later: the bodies of the signed doors are closed and exact", () => {
  test("schedule body: request id, key, to, UTC instant, safety only when there is one, trimmed reason", () => {
    const b = m.scheduleBody(f({ reason: "  Try the compact list this evening  " }), "r" + "a".repeat(32));
    expect(Object.keys(b).sort()).toEqual(["apply_at", "key", "reason", "request_id", "safety_s", "to"]);
    expect(b.apply_at).toBe(new Date(NOW + 3_600_000).toISOString()); expect(b.reason).toBe("Try the compact list this evening"); expect(b.safety_s).toBe(3600);
    expect("safety_s" in m.scheduleBody(f({ safetyS: null }), "r" + "b".repeat(32))).toBe(false);
  });
  test("act body: extend carries its length, keep and cancel carry none", () => {
    expect(m.actBody("id1", "keep")).toEqual({ id: "id1", action: "keep" }); expect(m.actBody("id1", "cancel")).toEqual({ id: "id1", action: "cancel" });
    expect(m.actBody("id1", "extend", 300)).toEqual({ id: "id1", action: "extend", extend_s: 300 }); expect(m.actBody("id1", "extend")).toEqual({ id: "id1", action: "extend", extend_s: 3600 });
  });
  test("a request id has the shape the database accepts and two ids differ", () => {
    const a = m.newRequestId(), b = m.newRequestId();
    expect(a).toMatch(/^[A-Za-z0-9_-]{16,64}$/); expect(a).not.toBe(b); expect(m.newRequestId(new Uint8Array(16).fill(255))).toBe("r" + "ff".repeat(16));
  });
  test("the instant round trips through the date-time input of the device", () => { const ms = new Date(2026, 11, 9, 9, 30).getTime(); expect(m.fromLocalInput(m.toLocalInput(ms))).toBe(ms); expect(Number.isNaN(m.fromLocalInput("garbage"))).toBe(true); });
  test("presets: five minutes, one hour, tomorrow nine o'clock on the device", () => {
    expect(m.presetAt("m5", NOW)).toBe(NOW + 300_000); expect(m.presetAt("h1", NOW)).toBe(NOW + 3_600_000);
    const t = new Date(m.presetAt("tomorrow", NOW)); expect(t.getHours()).toBe(9); expect(t.getMinutes()).toBe(0); expect(t.getTime()).toBeGreaterThan(NOW);
  });
});

describe("Apply later: the list is read strictly and the buttons follow the state", () => {
  const item = (o: Record<string, unknown> = {}) => ({ id: "11111111-1111-1111-1111-111111111111", key: "appearance.density", from: "comfortable", to: "compact", apply_at: "2026-12-08T13:00:00.123456+00:00", safety_s: 3600, reason: "Try the compact list", created_at: "2026-12-08T12:00:00+00:00", state: "scheduled", rollback_due: null, at: "2026-12-08T12:00:00+00:00", ...o });
  test("a good answer parses, the skew is the server clock minus this device clock", () => {
    const l = m.parseList({ now: "2026-12-08T12:00:05+00:00", items: [item()] }, NOW)!;
    expect(l.items.length).toBe(1); expect(l.skew).toBe(5000); expect(l.items[0].applyAt).toBe(Date.parse("2026-12-08T13:00:00.123Z")); expect(m.countWord(l)).toBe("1 waiting for its time"); expect(m.countWord({ items: [], skew: 0 })).toBe("No change is waiting");
  });
  test("one bad item drops the whole list; so does an unknown state, a missing field or too many items", () => {
    expect(m.parseList({ now: "2026-12-08T12:00:05+00:00", items: [item(), item({ state: "weird" })] }, NOW)).toBeNull();
    expect(m.parseList({ now: "2026-12-08T12:00:05+00:00", items: [item({ reason: undefined })] }, NOW)).toBeNull();
    expect(m.parseList({ now: "nope", items: [] }, NOW)).toBeNull(); expect(m.parseList(null, NOW)).toBeNull();
    expect(m.parseList({ now: "2026-12-08T12:00:05+00:00", items: Array.from({ length: 51 }, () => item()) }, NOW)).toBeNull();
  });
  test("waiting: Cancel only; applied with a timer: Keep it, Extend and Put it back now; kept or returned: no button", () => {
    const L = (o: Record<string, unknown>) => m.parseList({ now: "2026-12-08T12:00:05+00:00", items: [item(o)] }, NOW)!.items[0];
    const w = L({}), a = L({ state: "applied", rollback_due: "2026-12-08T13:05:00+00:00" }), x = L({ state: "extended", rollback_due: "2026-12-08T14:05:00+00:00" }), k = L({ state: "kept" }), r = L({ state: "rolled_back" }), c = L({ state: "cancelled" }), p = L({ state: "applied", safety_s: null, rollback_due: null });
    expect([m.canKeep(w), m.canExtend(w), m.canCancel(w), m.cancelWord(w)]).toEqual([false, false, true, "Cancel"]);
    expect([m.canKeep(a), m.canExtend(a), m.canCancel(a), m.cancelWord(a)]).toEqual([true, true, true, "Put it back now"]); expect(m.canKeep(x)).toBe(true);
    for (const z of [k, r, c, p]) expect([m.canKeep(z), m.canExtend(z), m.canCancel(z)]).toEqual([false, false, false]);
    expect([m.stateWord(w), m.stateWord(a), m.stateWord(x), m.stateWord(k), m.stateWord(r), m.stateWord(c), m.stateWord(p)]).toEqual(["Waiting", "Applied", "Applied, timer extended", "Kept", "Returned", "Cancelled", "Applied"]);
    expect([m.toneOf(w), m.toneOf(a), m.toneOf(k), m.toneOf(r), m.toneOf(p)]).toEqual(["wait", "live", "done", "stop", "done"]);
    expect(m.changeLine(w)).toBe("Density: Comfortable to Compact");
    const at = (ms: number) => "T" + (ms - NOW);
    expect(m.whenLine(w, NOW, 0, at)).toContain("Changes at T3600123 · in "); expect(m.whenLine(a, NOW, 0, at)).toContain("returns in "); expect(m.whenLine(k, NOW, 0, at)).toStartWith("Kept at T"); expect(m.whenLine(r, NOW, 0, at)).toContain("planned for T");
    expect(m.countWord(m.parseList({ now: "2026-12-08T12:00:05+00:00", items: [item(), item({ state: "applied", rollback_due: "2026-12-08T13:05:00+00:00" })] }, NOW)!)).toBe("1 waiting for its time · 1 on a safety timer");
  });
  test("the countdown reads the server clock (skew) and says due now at zero", () => {
    expect(m.leftWords(NOW + 90_000, NOW, 0)).toBe("1 min 30 s"); expect(m.leftWords(NOW + 90_000, NOW, 60_000)).toBe("30 s"); expect(m.leftWords(NOW + 5_000, NOW, 10_000)).toBe("due now");
    expect(m.leftWords(NOW + 3_700_000, NOW, 0)).toBe("1 h 1 min"); expect(m.leftWords(NOW + 90_000_000, NOW, 0)).toBe("1 d 1 h");
  });
  test("the database's no is shown in plain words, never a code", () => {
    for (const w of Object.keys(m.WHY_WORDS)) expect(m.whyWords(409, { why: w })).toBe(m.WHY_WORDS[w]);
    expect(m.whyWords(409, { why: "mystery" })).toContain("Nothing was changed"); expect(m.whyWords(503, {})).toContain("Data unavailable"); expect(m.whyWords(403, {})).toContain("may not");
    for (const w of Object.values(m.WHY_WORDS)) expect(w).not.toMatch(/[a-z]+_[a-z]+/);
  });
});

describe("server copy: the browser writes what it changed and applies what the server did, once", () => {
  test("diffRows names only the changed rows; parsePull keeps only applied and rolled_back events a row knows", () => {
    expect(m.diffRows({ a: "1", b: "2" }, { a: "1", b: "3" })).toEqual([["b", "3"]]);
    const p = m.parsePull({ events: [{ id: 5, key: "appearance.density", event: "applied", value: "compact" }, { id: 6, key: "appearance.density", event: "rolled_back", value: "comfortable" }], last_id: 6 })!;
    expect(p.events.length).toBe(2); expect(p.lastId).toBe(6);
    expect(m.parsePull({ events: [{ id: 5, key: "appearance.density", event: "kept", value: "compact" }], last_id: 5 })).toBeNull();
    expect(m.parsePull({ events: [{ id: 5, key: "nope.row", event: "applied", value: "x" }], last_id: 5 })).toBeNull();
    expect(m.parsePull({ events: [{ id: 5, key: "appearance.density", event: "applied", value: "huge" }], last_id: 5 })!.events.length).toBe(0);
    expect(m.parsePull({ events: [], last_id: -1 })).toBeNull(); expect(m.parsePull({ events: "x", last_id: 1 })).toBeNull();
  });
  test("first round: takes the server position WITHOUT applying old events and writes every row once", async () => {
    const calls: string[] = [];
    const call = async (_m: string, path: string, body?: unknown) => { calls.push(path + " " + JSON.stringify(body)); return path.endsWith("pull") ? { status: 200, json: { events: [{ id: 3, key: "appearance.density", event: "applied", value: "compact" }], last_id: 3, at: "x" } } : { status: 200, json: { ok: true } }; };
    const snap = { v: m.snapshotRows() };
    expect(await sync.syncOnce(call as never, snap)).toBe(0);
    expect(sp.readRow("appearance.density")).toBe("comfortable"); expect(store[sync.CURSOR_KEY]).toBe("3");
    expect(calls.filter((c) => c.includes("/put")).length).toBe(sp.ROWS.length); expect(calls[0]).toContain('"after":0');
  });
  test("later rounds apply a landed change and a returned change to the local cache, and never echo them back", async () => {
    store[sync.CURSOR_KEY] = "3";
    let n = 0; const sent: string[] = [];
    const call = async (_m: string, path: string, body?: unknown) => { sent.push(path + JSON.stringify(body)); n++; return path.endsWith("pull") ? { status: 200, json: { events: [{ id: 4, key: "appearance.density", event: "applied", value: "compact" }], last_id: 4, at: "x" } } : { status: 200, json: { ok: true } }; };
    const snap = { v: m.snapshotRows() };
    expect(await sync.syncOnce(call as never, snap)).toBe(1);
    expect(sp.readRow("appearance.density")).toBe("compact"); expect(store[sync.CURSOR_KEY]).toBe("4"); expect(events).toContain("hub-later-change");
    expect(await sync.pushChanged(call as never, snap)).toBe(0); expect(sent.filter((s) => s.includes("/put")).length).toBe(0);
    sp.setRow("appearance.text", "125"); expect(await sync.pushChanged(call as never, snap)).toBe(1); expect(sent.some((s) => s.includes("/put") && s.includes("appearance.text") && s.includes("125"))).toBe(true);
  });
  test("a bad or refused answer applies nothing and keeps the cursor", async () => {
    store[sync.CURSOR_KEY] = "7";
    const bad = async () => ({ status: 200, json: { events: [{ id: 8, key: "appearance.density", event: "applied" }], last_id: 8 } });
    expect(await sync.syncOnce(bad as never, { v: m.snapshotRows() })).toBe(0); expect(store[sync.CURSOR_KEY]).toBe("7"); expect(sp.readRow("appearance.density")).toBe("comfortable");
    const down = async () => ({ status: 503, json: { error: "data_unavailable" } });
    expect(await sync.syncOnce(down as never, { v: m.snapshotRows() })).toBe(0); expect(store[sync.CURSOR_KEY]).toBe("7");
  });
});

describe("Apply later: source rules", () => {
  const src = (f: string) => readFileSync(new URL(f, import.meta.url), "utf8");
  test("the screen and the sync ask only through deskCall: no raw fetch, no old protocol words, no banned word", () => {
    for (const f of ["./DeskLater.tsx", "./desk_settings_sync.ts", "./desk_later_pure.ts"]) { const t = src(f); expect(t).not.toMatch(/\bfetch\(|WebSocket|XMLHttpRequest/); expect(t).not.toMatch(/HTTP\/1|HTTP\/2|\bh2\b/); }
    expect(src("./DeskLater.tsx")).toContain("deskCall"); expect(src("./desk_settings_sync.ts")).toContain("deskCall");
  });
  test("the shell starts the sync only while signed in and the Personal page mounts the section in place of the placeholder", () => {
    expect(src("./DeskShell.tsx")).toContain("startSettingsSync"); expect(src("./DeskShell.tsx")).toContain("if (!me) return; return startSettingsSync()");
    const s = src("./DeskSettings.tsx"); expect(s).toContain("<DeskLater />"); expect(s).not.toContain('"Apply later", "Schedule a change');
  });
  test("every refusal the database can give has a plain sentence here, and no sentence is for a code the database never gives (AD73 parity)", () => {
    const sql = readFileSync(new URL("../../../docs/claude/anexomail-command-center/admin-desk/sql/AD73.sql", import.meta.url), "utf8");
    const codes = [...new Set([...sql.matchAll(/jsonb_build_object\('why', '([a-z_]+)'\)/g)].map((x) => x[1]))].sort();
    expect(codes.length).toBeGreaterThan(8); expect(Object.keys(m.WHY_WORDS).sort()).toEqual(codes);
  });
  test("Hub words: no phase name and no money word on the screen text", () => { const t = src("./DeskLater.tsx"); expect(t).not.toMatch(/\bP[0-9]\b|part 3e|AD73/); });
});
