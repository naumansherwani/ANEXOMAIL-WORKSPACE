import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";

import { answersFormError, answersSummary, changeNoteError, dayWords, daysBetween, initialAnswers, m3ErrorText, m3Usable, providerLabel, type MoveInM3 } from "./movein-m3";
import { MOVEIN_VERIFIED, isMoveinVerified } from "./answer-verify";

const root = join(import.meta.dir, "..", "..");
const read = (p: string) => readFileSync(join(root, p), "utf8");

const m: MoveInM3 = {
  can_answer: true, can_reply: false, can_ask_change: false, band: "6-15", mailboxes_max: 15,
  window_first_day: "2027-01-10", window_last_day: "2028-01-03", providers: ["gmail", "outlook", "zoho", "imap", "other"],
  answers: null, answers_left: 5, last_reply: null, change_pending: false,
};
const good = { provider: "gmail", mailboxes: "12", from: "2027-01-14", to: "2027-02-10", note: "" };

describe("M3: the customer's answers and the plan reply", () => {
  test("the shape check: a damaged block shows no form", () => {
    expect(m3Usable(m)).toBe(true);
    expect(m3Usable(null)).toBe(false);
    expect(m3Usable({ ...m, window_first_day: "soon" })).toBe(false);
    expect(m3Usable({ ...m, providers: "gmail" as unknown as string[] })).toBe(false);
  });

  test("a typing slip is told in the database's own sentences; good answers pass", () => {
    expect(answersFormError(good, m)).toBeNull();
    expect(answersFormError({ ...good, provider: "yahoo" }, m)).toContain("from the list");
    expect(answersFormError({ ...good, mailboxes: "" }, m)).toContain("how many mailboxes");
    expect(answersFormError({ ...good, mailboxes: "2.5" }, m)).toContain("how many mailboxes");
    expect(answersFormError({ ...good, mailboxes: "0" }, m)).toContain("at least 1");
    expect(answersFormError({ ...good, mailboxes: "16" }, m)).toContain("more mailboxes than your booked move covers");
    expect(answersFormError({ ...good, from: "2027-02-11" }, m)).toContain("on or after the first day");
    expect(answersFormError({ ...good, from: "2027-01-09" }, m)).toContain("at least 7 days");
    expect(answersFormError({ ...good, to: "2027-03-16" }, m)).toContain("60 days or less");
    expect(answersFormError({ ...good, from: "2027-12-20", to: "2028-01-04" }, m)).toContain("within one year");
    expect(answersFormError({ ...good, note: "x".repeat(1001) }, m)).toContain("too long");
  });

  test("the browser sentences equal the database sentences (SQL E252)", () => {
    const sql = read("docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql");
    for (const s of [
      answersFormError({ ...good, provider: "yahoo" }, m)!, answersFormError({ ...good, mailboxes: "" }, m)!, answersFormError({ ...good, mailboxes: "0" }, m)!,
      answersFormError({ ...good, mailboxes: "16" }, m)!, answersFormError({ ...good, from: "2027-02-11" }, m)!, answersFormError({ ...good, from: "2027-01-09" }, m)!,
      answersFormError({ ...good, to: "2027-03-16" }, m)!, answersFormError({ ...good, from: "2027-12-20", to: "2028-01-04" }, m)!, changeNoteError("short")!,
    ]) expect(sql).toContain(`'${s}'`);
  });

  test("days and words are read from the text, never the browser clock", () => {
    expect(daysBetween("2027-01-14", "2027-02-10")).toBe(27);
    expect(daysBetween("2027-03-01", "2027-02-28")).toBe(-1);
    expect(daysBetween("x", "2027-02-28")).toBeNull();
    expect(dayWords("2027-01-04")).toBe("4 January 2027");
    expect(dayWords("2027-13-04")).toBe("2027-13-04");
    expect(dayWords("soon")).toBe("soon");
  });

  test("summary, labels, first values, change note", () => {
    const a = { version: 2, provider: "zoho", mailboxes: 1, from: "2027-01-14", to: "2027-02-10", note: null, at: "", seq: 3, text256: "" };
    expect(answersSummary(a)).toBe("Zoho Mail · 1 mailbox · switch between 14 January 2027 and 10 February 2027");
    expect(providerLabel("gmail")).toBe("Google Workspace or Gmail");
    expect(providerLabel("new")).toBe("new");
    expect(initialAnswers(m)).toEqual({ provider: "", mailboxes: "", from: "", to: "", note: "" });
    expect(initialAnswers({ ...m, answers: a }).mailboxes).toBe("1");
    expect(changeNoteError("Please switch on a Saturday")).toBeNull();
    expect(changeNoteError("   short   ")).toContain("at least 10");
  });

  test("a refusal shows the database's plain words; anything technical becomes one safe sentence", () => {
    expect(m3ErrorText({ message: "Choose a window of 60 days or less." })).toBe("Choose a window of 60 days or less.");
    expect(m3ErrorText({ message: 'PGRST202 Could not find the function' })).toBe("This could not be saved. Please try again.");
    expect(m3ErrorText({ message: '{"code":"x"}' })).toBe("This could not be saved. Please try again.");
    expect(m3ErrorText({ code: "answer_unverified:bad_sig", message: "x" })).toContain("Refresh the page");
    expect(m3ErrorText(null)).toBe("This could not be saved. Please try again.");
  });

  test("the three customer doors travel the signed road: the browser list equals the server list", () => {
    const core = read("server/rust/ansign_core.rs");
    const line = core.split("\n").find((l) => l.startsWith("pub const SIGNED_EXACT_MOVEIN"))!;
    expect([...line.matchAll(/"\/rpc\/([^"]+)"/g)].map((x) => x[1])).toEqual([...MOVEIN_VERIFIED]);
    expect(core).toContain("SIGNED_EXACT_MOVEIN.contains(&path) ||");
    expect(read("server/rust/ansign_glue.rs")).toContain('\\"movein\\":1');
    for (const p of MOVEIN_VERIFIED) expect(isMoveinVerified(p)).toBe(true);
    for (const p of ["movein.capacity", "movein.request", "founder.movein.deal", "movein.dealx", "movein.answers"]) expect(isMoveinVerified(p)).toBe(false);
  });

  test("wiring: the doors, the hooks and the page", () => {
    const glue = read("server/rust/b5_glue.rs");
    expect(glue).toContain('"movein.answers.set" => m3_answers_set(&id, input).await');
    expect(glue).toContain('"movein.plan.reply" => m3_plan_reply(&id, input).await');
    expect(glue).toContain('crate::sb_rpc("movein_m3_view252"');
    const lib = read("src/lib/movein.ts");
    expect(lib).toContain('rpc<M3Saved>("movein.answers.set"');
    expect(lib).toContain('rpc<M3Saved>("movein.plan.reply"');
    expect(lib).not.toContain("/api/movein/answers");
    const page = read("src/routes/app.movein.tsx");
    expect(page).toContain("<MoveInM3Panel");
    const panel = read("src/components/app/movein/MoveInM3Panel.tsx");
    for (const w of ["Your details", "Save my details", "Accept the plan", "Ask for a change"]) expect(panel).toContain(w);
    expect(panel).not.toMatch(/SHA-|Ed25519|ML-DSA|Rust|kernel|PostgreSQL/);
  });
});
