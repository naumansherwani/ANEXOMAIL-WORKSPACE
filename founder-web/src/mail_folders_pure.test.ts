import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import * as f from "./mail_folders_pure";
import { rowText, type Row } from "./mail_pure";
import { arrivalLine } from "./mailbox_pure";
const R = (id: string, o: Partial<Row> = {}): Row => ({ id, thread_id: id, folder: "inbox", direction: "in", received_ms: 1_000, size: 1, attach: 0, read: false, starred: false, draft: false, thread_count: 1, spf: "none", dkim: "none", dmarc: "none", arc: "none", lookalike: false, scan: "clean", tls: null, domain: null, seal_mode: "vault", gated: false, sum: { from: "a@b.example", subject: "s" }, ...o });
const P = [R("a", { read: true, starred: true }), R("b"), R("c", { starred: true }), R("d", { read: true })];

describe("the folder list", () => {
  test("is his list in his order, Reports last, then Protected", () => {
    expect(f.MAIN.map((x) => x.label)).toEqual(["Inbox", "Starred", "Snoozed", "Sent", "Drafts", "Important", "Scheduled", "All Mail", "Spam", "Trash", "Reports"]);
    expect(f.PROTECTED.map((x) => x.label)).toEqual(["Quarantine", "Vault"]);
  });
  test("has no Purchases and no Manage subscriptions", () => { expect(f.ALL_FOLDERS.some((x) => /purchase|subscription/i.test(x.label))).toBe(false); });
  test("equals the list in the database", () => {
    const sql = readFileSync(new URL("../../docs/cursor-work/sql/E285_founder_mail_clean_folders.sql", import.meta.url), "utf8");
    const keys = [...sql.matchAll(/^ {2}\('([a-z]+)',\s+'([A-Za-z ]+)',\s*\d+, '(main|protected)'/gm)].map((m) => `${m[1]}:${m[2]}`);
    expect(keys).toEqual(f.ALL_FOLDERS.map((x) => `${x.key}:${x.label}`));
  });
  test("old names still open the right folder", () => { expect([f.folderOf("outbox"), f.folderOf("archive"), f.folderOf("nope"), f.folderOf(null), f.folderOf("vault")]).toEqual(["scheduled", "all", "inbox", "inbox", "vault"]); });
});
describe("choosing mails", () => {
  test("the six choices", () => {
    const k = (x: f.Kind) => [...f.selectKind(P, x)].join("");
    expect([k("all"), k("none"), k("read"), k("unread"), k("starred"), k("unstarred")]).toEqual(["abcd", "", "ad", "bc", "ac", "bd"]);
  });
  test("the header box is empty, half or full", () => { expect([f.boxState(P, new Set()), f.boxState(P, new Set(["a"])), f.boxState(P, f.selectKind(P, "all")), f.boxState([], new Set())]).toEqual(["false", "mixed", "true", "false"]); });
  test("Shift takes the range both ways and can clear it", () => {
    expect([...f.toggle(P, new Set(["a"]), "c", "a", true)].sort().join("")).toBe("abc"); expect([...f.toggle(P, new Set(["d"]), "b", "d", true)].sort().join("")).toBe("bcd");
    expect([...f.toggle(P, new Set(["a", "b", "c"]), "b", "c", true)].join("")).toBe("a"); expect([...f.toggle(P, new Set(["a"]), "a", null, false)]).toEqual([]);
  });
  test("a mail that left the page is no longer chosen", () => { expect([...f.stillThere(P, new Set(["a", "gone"]))]).toEqual(["a"]); const s = new Set(["a"]); expect(f.stillThere(P, s)).toBe(s); });
  test("the whole folder is offered only when it holds more than the page", () => {
    expect(f.wholeFolder("inbox", true, 50, 50, false)).toBeNull(); expect(f.wholeFolder("inbox", false, 50, 900, false)).toBeNull();
    expect(f.wholeFolder("all", true, 50, 1900, false)).toEqual({ text: "All 50 mails on this page are selected.", button: "Select all 1,900 mails in All Mail" }); expect(f.wholeFolder("all", true, 50, 1900, true)!.button).toBe("Clear selection");
  });
  test("select all reaches exactly the newest mail he sees", () => { expect(f.uptoOf([R("a", { received_ms: 1_000 }), R("b", { received_ms: 5_000 })])).toBe("1970-01-01T00:00:05.001Z"); expect(f.uptoOf([])).toBeNull(); });
  test("star and Important switch off only when every chosen mail has the mark", () => { expect(f.flip("star", P, new Set(["a", "c"]))).toBe("unstar"); expect(f.flip("star", P, new Set(["a", "b"]))).toBe("star"); expect(f.flip("important", P, new Set(["a"]))).toBe("important"); });
  test("protected, written and trashed mail offer only what works", () => {
    expect(f.allowed("vault")).toEqual({ delete: true, move: false, spam: false }); expect(f.allowed("sent").move).toBe(false); expect(f.allowed("trash").delete).toBe(false); expect(f.allowed("spam").spam).toBe(false);
    expect(f.moveTargets("reports").map((x) => x.label)).toEqual(["Inbox", "All Mail", "Vault"]);
  });
  test("only an unsent mail is asked about", () => { expect(f.unsent([R("x", { direction: "out", folder: "drafts" }), R("y", { direction: "out", folder: "sent" })], new Set(["x", "y"]))).toBe(1); });
});
describe("the words", () => {
  test("say what happened, one or many", () => { expect(f.doneWords("delete", 1)).toBe("1 mail moved to Trash."); expect(f.doneWords("move", 42, "reports")).toBe("42 mails moved to Reports."); expect(f.backWords(3, 1)).toBe("3 mails put back. 1 mail stayed where you left it."); });
  test("the sender buttons follow the rule that stands", () => {
    expect(f.senderChoices(R("a")).map((x) => x.label)).toEqual(["Always send to Reports", "Block sender"]); expect(f.senderChoices(R("a", { rule: "block" })).map((x) => x.label)).toEqual(["Unblock sender"]);
    expect(f.senderChoices(R("a", { rule: "reports", folder: "reports" })).map((x) => x.label)).toEqual(["Stop sending to Reports", "Block sender"]); expect(f.senderChoices(R("a", { direction: "out" }))).toEqual([]);
  });
  test("snooze offers only times to come", () => {
    expect(f.snoozeChoices(new Date(2026, 11, 27, 9)).map((x) => x.label)).toEqual(["This evening, 8 PM", "Tomorrow, 8 AM"]);           // a Sunday: Monday is tomorrow
    const w = f.snoozeChoices(new Date(2026, 11, 30, 21)); expect(w.map((x) => x.label)).toEqual(["Tomorrow, 8 AM", "Monday, 8 AM"]); expect(new Date(w[1].at).getDay()).toBe(1); expect(w.every((x) => x.at > new Date(2026, 11, 30, 21).getTime())).toBe(true);
  });
  test("a server sentence is shown as a sentence", () => { expect(f.words("no mail is selected", 400)).toBe("No mail is selected."); expect(f.words(undefined, 500)).toBe("That did not work (500)."); });
  test("a mail whose key is elsewhere is not called broken", () => {
    const pq = { seal_mode: "recipient_pq" as const, sum: null };
    expect(rowText(R("a", { ...pq, nokey: true })).subject).toBe("The key for this mail is not on this device"); expect(rowText(R("a", { ...pq, nokey: false })).subject).toBe("Touch your key to see it");
    expect(rowText(R("a", { ...pq, broken: true })).subject).toBe("This message does not verify"); expect(arrivalLine(R("a", { ...pq, nokey: true })).what).toBe("its key is not on this device");
  });
  test("no file number, engine or plan word on the mailbox screen", () => {
    for (const n of ["MailBox.tsx", "MailFolders.tsx", "MailBulkBar.tsx", "MailNewsletters.tsx", "mail_folders_pure.ts"]) {
      const t = readFileSync(new URL(`./${n}`, import.meta.url), "utf8").replace(/\/\*[\s\S]*?\*\//g, "").replace(/(^|\s)\/\/.*$/gm, "");
      expect(`${n}: ${t.match(/>[^<{]*\b(SQL|E1\d\d|E2\d\d|Rust|Tokio|Postgres|blueprint|checklist)\b[^<{]*</)?.[0] ?? "clean"}`).toBe(`${n}: clean`);
      expect(/"[^"]*(sql-run|SQL step)[^"]*"/.test(t)).toBe(false);
    }
  });
});
