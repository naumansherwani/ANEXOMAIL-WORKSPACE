// G11 (21 Dec 2026, row 11 P8 AW-BILL): the customer line for a payment that is still being confirmed after 15 minutes.
// The Rust door billing.settle (billx_glue.rs) sends waiting_minutes and late; this file only reads that answer and holds the words.
// A bad or missing field is never "late": the plain waiting line stays. Numbers and words only, no address of the customer, no Polar word.

export const LATE_MINUTES = 15; // equal to VERIFYING_LATE_MINUTES in server/rust/billx_core.rs and to billing_paid_verifying250(15)
export const SUPPORT_ADDRESS = "resolved@anexomail.com";

export type SettleAnswer = {
  settled?: unknown;
  waiting_minutes?: unknown;
  late?: unknown;
};

/** True only when the engine says late AND the minutes are a whole number of at least 15 (the page does not trust one field alone). */
export function isLate(a: SettleAnswer | null | undefined): boolean {
  if (!a || a.settled === true || a.late !== true) return false;
  const m = a.waiting_minutes;
  return typeof m === "number" && Number.isInteger(m) && m >= LATE_MINUTES && m <= 10_000_000;
}

/** The words under the heading, plain English, no jargon. */
export const LATE_HEADING = "Your payment is taking longer than usual to confirm.";
export const LATE_BODY =
  "Your payment has been received and your money is safe. It is taking us longer than usual to switch on your plan. " +
  "Please write to " + SUPPORT_ADDRESS + " from the email address you signed up with, say when you paid, and a person will reply.";

/** The mail link of the line: opens a new mail to support with a fixed subject, nothing about the customer in the link. */
export const LATE_MAILTO = "mailto:" + SUPPORT_ADDRESS + "?subject=" + encodeURIComponent("My payment is not confirmed yet");
