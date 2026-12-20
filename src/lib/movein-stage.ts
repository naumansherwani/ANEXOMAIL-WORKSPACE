/**
 * Move-In "Step N of 11" for the customer page (M2). AWAM only, nothing of the Hub.
 * The steps themselves live as DATA in the database (E251 movein_stage_map251) and arrive in the answer of the Rust door
 * movein.deal as `stage`. This file only checks the shape and draws the progress, it never invents a step.
 */

export type MoveInStage = {
  reference: string;
  state: string;
  step: number;
  of: number;
  title: string;
  next: string;
  waiting_on: "customer" | "anexomail" | "nobody";
  waiting_text: string;
  steps_done: number;
  paid_in_full: boolean;
  price_gbp: number | null;
  band: string | null;
  slot: "booked" | "waitlisted" | "none";
  slot_month: string | null;
  waitlist_position: number | null;
  mailboxes_verified: number;
  mailboxes_total: number;
};

export const MOVEIN_TOTAL_STEPS = 11;

const MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];

/** A stage is drawn only when it is the real shape: 11 steps in all, this one between 0 (on hold or cancelled) and 11. */
export function stageUsable(s: Partial<MoveInStage> | null | undefined): s is MoveInStage {
  return (
    !!s &&
    s.of === MOVEIN_TOTAL_STEPS &&
    typeof s.step === "number" &&
    Number.isInteger(s.step) &&
    s.step >= 0 &&
    s.step <= MOVEIN_TOTAL_STEPS &&
    typeof s.title === "string" &&
    s.title.length > 0 &&
    typeof s.next === "string"
  );
}

/** "Step 4 of 11", or the plain state word when the move is on hold or cancelled (step 0). */
export function stageHeading(s: MoveInStage): string {
  return s.step === 0 ? s.title : `Step ${s.step} of ${MOVEIN_TOTAL_STEPS}`;
}

/** The eleven segments of the progress bar: done, current, or still to come. */
export function stageSegments(s: MoveInStage): ("done" | "current" | "todo")[] {
  const done = Math.max(0, Math.min(MOVEIN_TOTAL_STEPS, s.steps_done));
  return Array.from({ length: MOVEIN_TOTAL_STEPS }, (_, i) =>
    i < done ? "done" : i === s.step - 1 && s.step >= 1 && done < MOVEIN_TOTAL_STEPS ? "current" : "todo",
  );
}

/** One plain line about the booking: the month, or the place in the queue, or nothing. */
export function slotLine(s: MoveInStage): string {
  if (s.slot === "booked" && s.slot_month) {
    // read the year and month from the text itself, so a browser west of London never shows the month before
    const m = /^(\d{4})-(\d{2})/.exec(s.slot_month);
    const mi = m ? Number(m[2]) - 1 : -1;
    const month = m && mi >= 0 && mi < 12 ? `${MONTHS[mi]} ${m[1]}` : "";
    return month ? `Your move is booked for ${month}.` : "Your move is booked.";
  }
  if (s.slot === "waitlisted") {
    return s.waitlist_position
      ? `You are number ${s.waitlist_position} in the queue for the next free month.`
      : "You are in the queue for the next free month.";
  }
  return "";
}

/**
 * The payment lines the customer sees. A move paid in full (his 21 Dec 02:06 decision) is ONE line, never two 50 percent legs;
 * only an older deal that really has two legs shows them, with plain names.
 */
export function paymentLines(
  stage: MoveInStage | null | undefined,
  legs: { leg: string; amount_gbp: number; state: string }[],
): { label: string; amount_gbp: number | null; paid: boolean }[] {
  if (stage && stageUsable(stage) && stage.paid_in_full) {
    return [{ label: "Paid in full", amount_gbp: stage.price_gbp, paid: true }];
  }
  return legs.map((p) => ({
    label: p.leg === "deposit" ? "First payment" : "Second payment",
    amount_gbp: p.amount_gbp,
    paid: p.state === "paid",
  }));
}
