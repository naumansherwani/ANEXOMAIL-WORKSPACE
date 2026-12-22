import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import {
  CREATE_BUTTON, HELP_LINE, VERIFY_FIRST, displayProblem, doorErrorWords, keepAsking, localProblem, newRequestKey, payloadSignature,
  showSigninSwitch, signinUsable, suggestLocal, teamProblem, tickRows,
  GRACE_MS, busyRetryDelayMs, mixedScriptWord, nfcName, pollDelayMs, settledAfter, showRetry,
} from "./company-account-pure";

const root = join(import.meta.dir, "..", "..");
const read = (p: string) => readFileSync(join(root, p), "utf8");

describe("company account form (SQL E257)", () => {
  test("the name before the @ follows the database rule, with refusals", () => {
    expect(localProblem("nauman")).toBeNull();
    expect(localProblem(" N.Sherwani ")).toBeNull();
    expect(localProblem("")).not.toBeNull();
    expect(localProblem(".x")).not.toBeNull();
    expect(localProblem("a..b")).not.toBeNull();
    expect(localProblem("a b")).not.toBeNull();
    expect(localProblem("postmaster")).toContain("shared mailbox");
    expect(localProblem("NoReply")).toContain("shared mailbox");
  });

  test("the role names are the same list as in SQL E257", () => {
    const sql = read("docs/cursor-work/sql/E257_company_account_one_transaction.sql");
    const m = sql.match(/in \('postmaster'[^)]*\) then 'role_name'/);
    expect(m).not.toBeNull();
    const names = [...m![0].matchAll(/'([a-z-]+)'/g)].map((x) => x[1]).filter((n) => n !== "role_name");
    expect(names.length).toBe(12);
    for (const n of names) expect(localProblem(n)).toContain("shared mailbox");
  });

  test("the display name refuses an address, markup and invisible characters", () => {
    expect(displayProblem("Nauman Sherwani")).toBeNull();
    expect(displayProblem("")).not.toBeNull();
    expect(displayProblem("a@b")).not.toBeNull();
    expect(displayProblem("a<b>")).not.toBeNull();
    expect(displayProblem("Nau\u202Eman")).not.toBeNull();
    expect(displayProblem("Nau\u200Bman")).not.toBeNull();
    expect(displayProblem("x".repeat(81))).not.toBeNull();
    expect(displayProblem("x".repeat(80))).toBeNull();
  });

  test("a suggestion comes only from a usable first name", () => {
    expect(suggestLocal("Nauman Sherwani")).toBe("nauman");
    expect(suggestLocal("  ")).toBe("");
    expect(suggestLocal(null)).toBe("");
    expect(suggestLocal("Admin Person")).toBe("");
  });

  test("the sign-in switch is shown only when the server offers it (package isolation)", () => {
    expect(showSigninSwitch({ ok: true, signin_offered: true })).toBe(true);
    expect(showSigninSwitch({ ok: true, signin_offered: false })).toBe(false);
    expect(showSigninSwitch({ ok: false, signin_offered: true })).toBe(false);
    expect(showSigninSwitch(null)).toBe(false);
    expect(signinUsable({ ok: true, signin_offered: true, signin_ready: true }, null)).toBe(true);
    expect(signinUsable({ ok: true, signin_offered: true, signin_ready: true }, { ok: true, reason: "ok", words: "", signin_ready: false })).toBe(false);
    expect(signinUsable({ ok: true, signin_offered: false, signin_ready: true }, { ok: true, reason: "ok", words: "", signin_ready: true })).toBe(false);
  });

  test("the request key has the shape the database accepts and changes per press", () => {
    const a = newRequestKey();
    const b = newRequestKey();
    expect(a).toMatch(/^[A-Za-z0-9._:-]{16,128}$/);
    expect(a).not.toBe(b);
    expect(newRequestKey(() => new Uint8Array(24))).toBe("ca-" + "00".repeat(24));
    expect(payloadSignature("d", " Nauman ", " N ", true)).toBe(payloadSignature("d", "nauman", "N", true));
    expect(payloadSignature("d", "nauman", "N", true)).not.toBe(payloadSignature("d", "nauman", "N", false));
  });

  test("the four ticks: sent is not delivered, a failed send says so, nothing is green without the server", () => {
    const none = tickRows(null, null);
    expect(none.map((r) => r.state)).toEqual(["waiting", "waiting", "off", "waiting"]);
    const sent = tickRows({ ok: true, mailbox_made: true, mail_delivered: false, welcome_state: "sent", signin_asked: true, signin_on: true }, 1);
    expect(sent.map((r) => r.state)).toEqual(["done", "waiting", "done", "done"]);
    const failed = tickRows({ ok: true, mailbox_made: true, mail_delivered: false, welcome_state: "failed", signin_asked: false }, 0);
    expect(failed[1].state).toBe("failed");
    expect(failed[1].note).toContain("Retry");
    expect(failed[2].state).toBe("off");
    expect(failed[3].state).toBe("off");
    const done = tickRows({ ok: true, mailbox_made: true, mail_delivered: true, welcome_state: "delivered", signin_asked: true, signin_on: false }, 2);
    expect(done[1].state).toBe("done");
    expect(done[2].state).toBe("failed");
  });

  test("asking for the ticks stops: on delivery, on a failed send, and after two minutes", () => {
    expect(keepAsking({ ok: true, mail_delivered: false, welcome_state: "sent" }, 1)).toBe(true);
    expect(keepAsking({ ok: true, mail_delivered: true, welcome_state: "delivered" }, 1)).toBe(false);
    expect(keepAsking({ ok: true, mail_delivered: false, welcome_state: "failed" }, 1)).toBe(false);
    expect(keepAsking({ ok: true, mail_delivered: false, welcome_state: "sent" }, 40)).toBe(false);
    expect(keepAsking(null, 3)).toBe(false);
  });

  test("an error of a door is always plain words, never a code", () => {
    for (const [s, c] of [[409, "key_in_use"], [422, "key_reused"], [403, "not_allowed"], [429, "too_many"], [404, "procedure_not_in_rust"], [503, "company_not_ready"], [500, "db_error"], [0, undefined]] as const) {
      const w = doorErrorWords(s, c, "x_y");
      expect(w).not.toMatch(/[_{}]/);
      expect(w.length).toBeGreaterThan(10);
    }
    expect(doorErrorWords(429, "too_many", "Too many tries. Please write to resolved@anexomail.com.")).toContain("resolved@anexomail.com");
  });

  test("a team invitation needs a real e-mail and a good name", () => {
    expect(teamProblem("sara@gmail.com", "sara")).toBeNull();
    expect(teamProblem("sara", "sara")).not.toBeNull();
    expect(teamProblem("sara@gmail.com", "postmaster")).not.toBeNull();
  });

  test("the words of his approved form are in the code, and no technology word is shown", () => {
    expect(CREATE_BUTTON).toBe("Create my company account");
    expect(VERIFY_FIRST).toBe("Verify your domain first.");
    expect(HELP_LINE).toContain("resolved@anexomail.com");
    const ui = read("src/components/app/domains/CompanyAccountStep.tsx");
    expect(ui).toContain("CREATE_BUTTON");
    expect(ui).toContain("VERIFY_FIRST");
    expect(ui).toContain("Use this address to sign in");
    expect(ui).toContain("is ready");
    for (const w of ["Rust", "SQL", "SHA-", "WebTransport", "kernel", "Postfix", "idempot", "ledger", "hash"]) {
      const shown = ui.split("\n").filter((l) => !l.trim().startsWith("//") && !l.trim().startsWith("*") && !l.trim().startsWith("/*"));
      expect(shown.some((l) => l.includes(`"${w}`) || l.includes(`>${w}`) || l.includes(` ${w} `) && l.includes("t(\""))).toBe(false);
    }
  });

  test("the form is mounted inside the Domains page and calls only the company doors of the engine", () => {
    const page = read("src/routes/app.domains.tsx");
    expect(page).toContain("<CompanyAccountStep");
    const lib = read("src/lib/company-account.ts");
    for (const p of ["mail.company.offer", "mail.company.check", "mail.company.create", "mail.company.state", "mail.company.retry"]) expect(lib).toContain(`"${p}"`);
    expect(lib).not.toContain("rpcOrRest");
    expect(lib).toContain("idempotency_key");
    const rust = read("server/rust/dnsauth_glue.rs");
    for (const p of ["mail.company.offer", "mail.company.check", "mail.company.create", "mail.company.state", "mail.company.retry"]) expect(rust).toContain(`"${p}"`);
  });

  test("INTERNATIONAL NAMES: any script passes; one word mixing two alphabets is refused; NFC gives one form (SQL E258)", () => {
    for (const n of ["نعمان شیروانی", "محمد", "山田太郎", "José Müller", "Иван Smith", "Zoë O'Brien-Smith"]) expect(displayProblem(n)).toBeNull();
    expect(mixedScriptWord("N\u0430uman")).toBe(true);
    expect(displayProblem("N\u0430uman")).toContain("two alphabets");
    expect(displayProblem("P\u03B1ypal Team")).not.toBeNull();
    expect(nfcName("  Jose\u0301 ")).toBe("Jos\u00e9");
    expect(payloadSignature("d", "a", "Jose\u0301", true)).toBe(payloadSignature("d", "A ", " Jos\u00e9", true));
    const sql = read("docs/cursor-work/sql/E258_company_account_signed_receipt.sql");
    expect(sql).toContain("[\\u0370-\\u03FF\\u0400-\\u052F]");
    expect(sql).toContain("normalize(btrim(coalesce(p_name, '')), NFC)");
  });

  test("THE GRACE TIME: a failed send is 'checking' for 15 seconds, then failed with Retry; pending and failed are never mixed up", () => {
    const failed = { ok: true, mailbox_made: true, mail_delivered: false, welcome_state: "failed" as const, signin_asked: false, can_retry: true };
    const sent = { ok: true, mailbox_made: true, mail_delivered: false, welcome_state: "sent" as const, signin_asked: false, can_retry: true };
    expect(GRACE_MS).toBe(15000);
    expect(settledAfter(14999)).toBe(false);
    expect(settledAfter(15000)).toBe(true);
    expect(tickRows(failed, 0, false).find((r) => r.key === "mail")!.state).toBe("waiting");
    expect(tickRows(failed, 0, true).find((r) => r.key === "mail")!.state).toBe("failed");
    expect(tickRows(sent, 0, true).find((r) => r.key === "mail")!.state).toBe("waiting");
    expect(tickRows(sent, 0, true).find((r) => r.key === "mail")!.note).toContain("Waiting for it to arrive");
    expect(keepAsking(failed, 3, false)).toBe(true);
    expect(keepAsking(failed, 3, true)).toBe(false);
    expect(showRetry(failed, 3, false)).toBe(false);
    expect(showRetry(failed, 3, true)).toBe(true);
    expect(showRetry(sent, 5, true)).toBe(false);
    expect(showRetry(sent, 40, true)).toBe(true);
    expect(showRetry({ ...sent, mail_delivered: true }, 40, true)).toBe(false);
    expect(showRetry(null, 40, true)).toBe(false);
  });

  test("each tick has its own reason, and the looks start quick", () => {
    const rows = tickRows({ ok: true, mailbox_made: false, mail_delivered: false, welcome_state: "failed", signin_asked: true, signin_on: false }, 0, true);
    const notes = rows.map((r) => r.note);
    expect(new Set(notes).size).toBe(notes.length);
    expect(rows.find((r) => r.key === "mailbox")!.state).toBe("failed");
    expect([0, 1, 6, 7, 12, 13].map(pollDelayMs)).toEqual([0, 1000, 1000, 2000, 2000, 3000]);
    let total = 0;
    for (let i = 0; i < 40; i++) total += pollDelayMs(i);
    expect(total).toBeGreaterThan(90_000);
    expect(total).toBeLessThan(120_000);
  });

  test("409 waits and asks again with the same key, at most three times; an expired key has plain words", () => {
    expect([1, 2, 3, 4, 0].map(busyRetryDelayMs)).toEqual([2000, 4000, 6000, null, null]);
    expect(doorErrorWords(422, "key_expired", "x")).toBe("Please press the button again.");
    const step = read("src/components/app/domains/CompanyAccountStep.tsx");
    expect(step).toContain('if (x?.code === "key_expired") keyRef.current = null;');
    expect(step).toContain("setTimeout(() => press(attempt + 1), wait);");
    const glue = read("server/rust/dnsauth_glue.rs");
    expect(glue).toContain("axum::http::header::RETRY_AFTER");
    expect(glue).toContain('company_refusal(422, "key_expired"');
  });

  test("a person who already has a company address is told so and reaches step 4 (found live 22 Dec 2026)", () => {
    const step = read("src/components/app/domains/CompanyAccountStep.tsx");
    expect(step).toContain('{t("You already have a company address")}');
    expect(step).toContain("const freeDomains = readyDomains.filter((d) => !owned.some((x) => x.domain_id === d.id));");
    expect(step.indexOf("owned.length > 0 ?")).toBeGreaterThan(0);
    expect(read("server/rust/dnsauth_glue.rs")).toContain('"company_account_owned258"');
  });
});
