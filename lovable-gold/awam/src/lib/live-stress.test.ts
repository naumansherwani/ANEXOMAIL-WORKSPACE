/** What the live stress test of 31 Dec 2026 found, kept so that it never comes back. */
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { TICKET_WAITS, ticketBusy } from "./kernel/boot";
import { handoffCompose } from "./handoff";
import { dayForServer } from "./tool-doors";

const read = (p: string) => readFileSync(p, "utf8");

describe("live stress test, 31 Dec 2026", () => {
  test("a refused session ticket is asked for again, a real no is not", () => {
    expect([429, 502, 503, 504].every(ticketBusy)).toBe(true);
    expect([200, 400, 401, 403, 404].some(ticketBusy)).toBe(false);
    expect(TICKET_WAITS.length).toBe(3);
  });
  test("the ticket has its own count in the engine, apart from analytics", () => {
    const g = read("server/rust/analytics_glue.rs");
    expect(g).toContain('("ticket", TICKET_LIMIT)');
    expect(g).toContain("e.into_inner()");
  });
  test("a payment that arrived today is accepted while the database is still in yesterday", () => {
    const early = new Date(2026, 11, 31, 4, 0);
    const utc = early.toISOString().slice(0, 10);
    expect(dayForServer("2026-12-31", early)).toBe(utc === "2026-12-31" ? "2026-12-31" : null);
    expect(dayForServer("2026-12-01", early)).toBe("2026-12-01");
    expect(dayForServer("2027-02-01", early)).toBe("2027-02-01"); // a real future day is still sent, and still refused
    expect(dayForServer("", early)).toBeNull();
    expect(read("src/components/app/tools/crm-money.tsx")).toContain("dayForServer(str(pay.paid_on))");
  });
  test("the Work page has no call record while company calls are closed", () => {
    expect(read("src/routes/app.work.tsx")).toContain('isParked("anexochat") ? null');
  });
  test("a text taken over from another device opens in compose, in its own conversation", () => {
    const d = { id: "1", device_id: "x", device_label: "Phone", thread_id: "t", to_address: "a@b.c", subject: null, body: "Hello", cursor_position: 5, updated_at: "" };
    expect(handoffCompose(d)).toEqual({ initialTo: "a@b.c", initialSubject: "", initialBody: "Hello", threadId: "t" });
    expect("threadId" in handoffCompose({ ...d, thread_id: null })).toBe(false);
    expect(read("src/components/app/CrossPlatformBar.tsx")).toContain("setTaken(draft)");
    expect(read("src/routes/app.devices.tsx")).toContain("setTaken(moved)");
  });
});
