import { describe, expect, test } from "bun:test";
import { parsePage2, page2Body, facetsBody, parseFacets, facetWords, parseDetail, showCase, stripMark, WHERE_NOTE, COLS, PAGING_NOTE, addView, allCols, cleanViews, cleanVis, dropView, dueWords, pageBody, parsePage, setCol, sortRows, type PageRow, type Query } from "./desk_list_pure";
const row = (n: number, p: string, due: string, st = "queued"): Record<string, unknown> => ({ case_no: "ESC-261208-" + String(n).padStart(5, "0"), company_ref: "co-" + n, reason: "suspended", priority: p, status: st, created_at: "2026-12-08T09:00:00Z", due_at: due, target_minutes: 60, route: "executive_command", by: "x" });
const good = { why: "ok", rows: [row(2, "high", "2026-12-08T10:00:00Z"), row(1, "urgent", "2026-12-08T09:15:00Z")], has_next: true, has_prev: false, next_cursor: 5, prev_cursor: null };
describe("D5C U8 list logic", () => {
  test("a good page parses and a wrong shape is refused", () => {
    expect(parsePage(good)?.rows.length).toBe(2); expect(parsePage({ ...good, why: "no" })).toBeNull(); expect(parsePage({ ...good, rows: [{ ...row(1, "urgent", "2026-12-08T09:15:00Z"), route: "x" }] })).toBeNull();
    expect(parsePage({ ...good, next_cursor: 0 })).toBeNull(); expect(parsePage({ ...good, rows: [{ ...row(1, "bogus", "2026-12-08T09:15:00Z") }] })).toBeNull(); expect(parsePage(null)).toBeNull();
  });
  test("a note or an audit reference never rides along in a row we accept (closed shape keeps only the columns)", () => { const p = parsePage({ ...good, rows: [{ ...row(1, "urgent", "2026-12-08T09:15:00Z"), note: "x" }] }); expect(p && "note" in p.rows[0]).toBeFalsy(); });
  test("the request body is closed and drops bad input", () => {
    const q: Query = { company: "co-1", q: " ESC-26 ", from: "2026-12-01", to: "bad", size: 50 };
    expect(pageBody(q, "next", 7)).toEqual({ dir: "next", size: 50, company_ref: "co-1", q: "esc-26", from: "2026-12-01T00:00:00Z", cursor: 7 });
    expect(pageBody({ ...q, q: "a b;" }, "first", 9)).toEqual({ dir: "first", size: 50, company_ref: "co-1", from: "2026-12-01T00:00:00Z" });
  });
  test("sorting breaks ties by the case number so the order never shuffles", () => {
    const rows = parsePage({ ...good, rows: [row(3, "high", "2026-12-08T10:00:00Z"), row(1, "high", "2026-12-08T10:00:00Z"), row(2, "urgent", "2026-12-08T09:00:00Z")] })!.rows;
    expect(sortRows(rows, "due", true).map((r) => r.caseNo.slice(-1))).toEqual(["2", "1", "3"]); expect(sortRows(rows, "urgency", true).map((r) => r.caseNo.slice(-1))).toEqual(["2", "1", "3"]); expect(sortRows(rows, "due", false)[2].caseNo.endsWith("2")).toBe(true);
  });
  test("one column always stays on", () => { let v = allCols(); for (const c of COLS.slice(1)) v = setCol(v, c[0], false); expect(setCol(v, "case", false).case).toBe(true); expect(cleanVis("x").case).toBe(true); });
  test("saved views keep the question only, are cleaned and capped", () => {
    expect(cleanViews([{ name: "a", q: "", from: "2026-12-01", to: "x", size: 25, sort: "due", asc: true, vis: allCols() }, { name: "", q: "", from: "", to: "", size: 25, sort: "due", asc: true }, { name: "z", q: "", from: "", to: "", size: 30, sort: "due", asc: true }]).length).toBe(1);
    let vs = cleanViews([]); const v = cleanViews([{ name: "a", q: "", from: "", to: "", size: 25, sort: "due", asc: true, vis: allCols() }])[0]; for (let i = 0; i < 30; i++) vs = addView(vs, { ...v, name: "v" + i }); expect(vs.length).toBe(20); expect(dropView(vs, "v29").length).toBe(19);
  });
  test("due words: late, in time, and a closed case is never late", () => {
    const r = parsePage(good)!.rows[1] as PageRow; const t = Date.parse("2026-12-08T09:30:00Z");
    expect(dueWords(r, t)).toContain("late"); expect(dueWords(r, Date.parse("2026-12-08T09:00:00Z"))).toContain("in 15 min"); expect(dueWords({ ...r, status: "closed" }, t)).not.toContain("late");
  });
  test("the case number shows with the company mark and a search with the mark finds it", () => { expect(showCase("ESC-261201-00768")).toBe("ANEXO-M-ESC-261201-00768"); expect(stripMark(" ANEXOM-ESC-2612 ")).toBe("esc-2612"); expect(pageBody({ company: "", q: "ANEXO-M-ESC-261201-00768", from: "", to: "", size: 25 }, "first", null).q).toBe("esc-261201-00768"); expect(WHERE_NOTE.length).toBe(2); });
  test("the screen says plainly that there is no page-number jump", () => { expect(PAGING_NOTE).toContain("cannot jump to page"); });
  test("no banned word on the list screen words", () => { for (const w of [PAGING_NOTE, ...COLS.map((c) => c[1])]) expect(/owner|founder|administrator|admin desk/i.test(w)).toBe(false); });
  test("second door: a page with public numbers parses, a wrong public number or cursor is refused, slow_down is an answer", () => {
    const rows = good.rows.map((r) => ({ ...r, public_no: "ANEXO-M-ESC-" + String(r.case_no.slice(-5)).padStart(6, "0") }));
    const p = parsePage2({ why: "ok", rows, has_next: true, has_prev: false, next_cursor: "00000000000000000002|2", prev_cursor: null });
    expect(p?.rows[0].publicNo).toBe("ANEXO-M-ESC-000002"); expect(p?.nextCursor).toBe("00000000000000000002|2");
    expect(parsePage2({ why: "ok", rows: [{ ...rows[0], public_no: "ANEXOM-ESC-000000-00009" }], has_next: false, has_prev: false })).toBeNull();
    expect(parsePage2({ why: "ok", rows, has_next: true, has_prev: false, next_cursor: "x; drop|1" })).toBeNull();
    expect(parsePage2({ why: "slow_down" })?.slow).toBe(true); expect(parsePage2({ why: "not_allowed" })).toBeNull();
  });
  test("second door: the body carries the server sort, all only without a company, and the facets ask the same question", () => {
    const q = { company: "", q: "ANEXOM-ESC-26", from: "", to: "", size: 25 as const, all: true, sort: "due" as const, asc: false };
    expect(page2Body(q, "next", "queued|9")).toEqual({ dir: "next", size: 25, q: "esc-26", sort: "due", asc: false, all: true, cursor: "queued|9" });
    expect(page2Body({ ...q, company: "co-1", sort: "case" }, "first", null)).toEqual({ dir: "first", size: 25, company_ref: "co-1", q: "esc-26", sort: "created", asc: false });
    expect(facetsBody(q)).toEqual({ q: "esc-26", all: true });
  });
  test("facets and detail are closed shapes", () => {
    const f = parseFacets({ why: "ok", total: 60, capped: false, late: 3, by_urgency: { urgent: 20, high: 20, normal: 20 }, by_route: { executive_command: 45, staff: 15 }, by_state: {} });
    expect(f?.executive).toBe(45); expect(facetWords(f!)[0]).toBe("60 cases"); expect(parseFacets({ why: "ok", total: -1, capped: false })).toBeNull(); expect(parseFacets({ why: "not_allowed" })).toBeNull();
    const d = parseDetail({ ...good.rows[0], public_no: "ANEXO-M-ESC-000001", why: "ok", by: "x", events: [{ kind: "created", at: "2026-12-08T09:00:00Z" }, { kind: "queued", at: "2026-12-08T09:00:01Z" }] });
    expect(d?.events.length).toBe(2); expect(parseDetail({ ...good.rows[0], public_no: "ANEXO-M-ESC-000001", why: "ok", by: "x", events: [{ kind: "hacked", at: "2026-12-08T09:00:00Z" }] })).toBeNull();
  });
});
