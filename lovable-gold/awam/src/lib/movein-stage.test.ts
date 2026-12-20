import { describe, expect, it } from "bun:test";

import { paymentLines, slotLine, stageHeading, stageSegments, stageUsable, type MoveInStage } from "./movein-stage";

const base: MoveInStage = {
  reference: "MI-1", state: "PLAN_ACCEPTED", step: 4, of: 11, title: "Plan accepted",
  next: "We prepare your new mailboxes. Nothing changes for your team yet.", waiting_on: "anexomail",
  waiting_text: "We are working on this", steps_done: 3, paid_in_full: true, price_gbp: 1670, band: "B2",
  slot: "booked", slot_month: "2027-02-01", waitlist_position: null, mailboxes_verified: 0, mailboxes_total: 12,
};

describe("move-in stage (M2)", () => {
  it("draws only the real shape", () => {
    expect(stageUsable(base)).toBe(true);
    expect(stageUsable(null)).toBe(false);
    expect(stageUsable({ ...base, of: 10 })).toBe(false);
    expect(stageUsable({ ...base, step: 12 })).toBe(false);
    expect(stageUsable({ ...base, step: -1 })).toBe(false);
    expect(stageUsable({ ...base, title: "" })).toBe(false);
  });
  it("says Step N of 11, or the plain word when on hold", () => {
    expect(stageHeading(base)).toBe("Step 4 of 11");
    expect(stageHeading({ ...base, step: 0, title: "On hold" })).toBe("On hold");
  });
  it("has eleven segments: done, one current, rest to come", () => {
    const seg = stageSegments(base);
    expect(seg.length).toBe(11);
    expect(seg.slice(0, 3)).toEqual(["done", "done", "done"]);
    expect(seg[3]).toBe("current");
    expect(seg.slice(4).every((x) => x === "todo")).toBe(true);
    expect(stageSegments({ ...base, step: 11, steps_done: 11, waiting_on: "nobody" }).every((x) => x === "done")).toBe(true);
    expect(stageSegments({ ...base, step: 0, steps_done: 0 }).every((x) => x === "todo")).toBe(true);
  });
  it("says the booked month or the queue place, never a guess", () => {
    expect(slotLine(base)).toBe("Your move is booked for February 2027.");
    expect(slotLine({ ...base, slot: "waitlisted", slot_month: null, waitlist_position: 3 })).toBe(
      "You are number 3 in the queue for the next free month.",
    );
    expect(slotLine({ ...base, slot: "none", slot_month: null })).toBe("");
    expect(slotLine({ ...base, slot_month: "2027-12-01T00:00:00+00:00" })).toBe("Your move is booked for December 2027.");
    expect(slotLine({ ...base, slot_month: "garbage" })).toBe("Your move is booked.");
  });
  it("a move paid in full is one line, never two 50 percent legs", () => {
    const legs = [
      { leg: "deposit", amount_gbp: 835, state: "paid" },
      { leg: "final", amount_gbp: 835, state: "paid" },
    ];
    expect(paymentLines(base, legs)).toEqual([{ label: "Paid in full", amount_gbp: 1670, paid: true }]);
    expect(paymentLines({ ...base, paid_in_full: false }, legs).map((l) => l.label)).toEqual(["First payment", "Second payment"]);
    expect(paymentLines(null, legs).some((l) => /50/.test(l.label))).toBe(false);
  });
});
