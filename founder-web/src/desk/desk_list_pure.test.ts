import { describe, expect, test } from "bun:test";
import { showCase, stripMark, WHERE_NOTE, COLS, PAGING_NOTE, addView, allCols, cleanViews, cleanVis, dropView, dueWords, pageBody, parsePage, setCol, sortRows, type PageRow, type Query } from "./desk_list_pure";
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
  test("the case number shows with the company mark and a search with the mark finds it", () => { expect(showCase("ESC-261201-00768")).toBe("ANEXOM-ESC-261201-00768"); expect(stripMark(" ANEXOM-ESC-2612 ")).toBe("esc-2612"); expect(pageBody({ company: "", q: "ANEXOM-ESC-261201-00768", from: "", to: "", size: 25 }, "first", null).q).toBe("esc-261201-00768"); expect(WHERE_NOTE.length).toBe(2); });
  test("the screen says plainly that there is no page-number jump", () => { expect(PAGING_NOTE).toContain("cannot jump to page"); });
  test("no banned word on the list screen words", () => { for (const w of [PAGING_NOTE, ...COLS.map((c) => c[1])]) expect(/owner|founder|administrator|admin desk/i.test(w)).toBe(false); });
});
