import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { MAIL_FOLDERS, MAX_MAIL_MAIN, MAX_MAIL_MORE, isMailFolder, isMaxMailView, mailFoldersFor, maxMailFolders } from "./ia";
import { surfaceDenial } from "./plan-surface";
import { boxState, labelNameProblem, newByCategory, pickIds, selectedWords } from "./max-mailbox";

const T = (id: string, unread: boolean, starred: boolean, category: string | null = null) =>
  ({ id, unread, starred, category }) as never;
const rows = [T("a", true, false, "promotions"), T("b", false, true), T("c", true, true, "updates"), T("d", false, false)];
const read = (p: string) => readFileSync(new URL(p, import.meta.url), "utf8");

describe("Business Max mailbox (demo v3 approved 23 Dec 2026)", () => {
  test("select menu picks exactly what its word says", () => {
    expect(pickIds(rows, "all")).toEqual(["a", "b", "c", "d"]);
    expect(pickIds(rows, "none")).toEqual([]);
    expect(pickIds(rows, "read")).toEqual(["b", "d"]);
    expect(pickIds(rows, "unread")).toEqual(["a", "c"]);
    expect(pickIds(rows, "starred")).toEqual(["b", "c"]);
    expect(pickIds(rows, "unstarred")).toEqual(["a", "d"]);
    expect(boxState(0, 4)).toBe("none");
    expect(boxState(2, 4)).toBe("some");
    expect(boxState(4, 4)).toBe("all");
    expect(selectedWords(1)).toBe("1 selected");
    expect(selectedWords(2)).toBe("2 selected");
    expect(newByCategory(rows)).toEqual({ promotions: 1, updates: 1 });
  });

  test("label names follow the server rule", () => {
    expect(labelNameProblem("Contracts & Legal")).toBeNull();
    expect(labelNameProblem("  ")).not.toBeNull();
    expect(labelNameProblem("a,b")).not.toBeNull();
    expect(labelNameProblem("x".repeat(41))).not.toBeNull();
  });

  test("older packages keep exactly their folders; Max views are never in their list", () => {
    const pro = mailFoldersFor(true).map((f) => f.id);
    const basic = mailFoldersFor(false).map((f) => f.id);
    expect(pro).toEqual(["inbox", "snoozed", "assigned", "waiting", "sent", "drafts", "archive", "spam", "trash"]);
    expect(basic).toEqual(["inbox", "assigned", "waiting", "sent", "drafts", "archive", "spam", "trash"]);
    for (const v of ["starred", "allmail", "scheduled", "important", "purchases"]) {
      expect(isMaxMailView(v)).toBe(true);
      expect(isMailFolder(v)).toBe(true);
      expect(pro).not.toContain(v);
    }
    expect(maxMailFolders("main").map((f) => f.label)).toEqual(["Inbox", "Starred", "Snoozed", "Sent", "Drafts", "Purchases"]);
    expect(maxMailFolders("more").map((f) => f.label)).toEqual(["Important", "Scheduled", "All Mail", "Assigned to me", "Waiting", "Archive", "Spam", "Trash"]);
    // every old folder is still reachable on Max
    for (const f of pro) expect([...MAX_MAIL_MAIN, ...MAX_MAIL_MORE]).toContain(f);
    expect(MAIL_FOLDERS.length).toBe(9);
  });

  test("a typed Max view on another package gets the plain line", () => {
    for (const v of ["starred", "allmail", "scheduled", "important", "purchases"]) {
      expect(surfaceDenial(`/app/mail/${v}`, { plan: "business_pro", kind: "business" } as never)?.title).toBe("This page is not part of your plan");
      expect(surfaceDenial(`/app/mail/${v}`, { plan: "business_premium", kind: "business" } as never)).not.toBeNull();
      expect(surfaceDenial(`/app/mail/${v}`, { plan: "business_max", kind: "business" } as never)).toBeNull();
    }
    expect(surfaceDenial("/app/mail/inbox", { plan: "basic", kind: "business" } as never)).toBeNull();
  });

  test("wiring: Max only, and the old road is untouched", () => {
    const rail = read("../components/app/mail/MailRail.tsx");
    expect(rail).toContain("const isMax = isMaxPlan(billed);");
    expect(rail).toContain("return isMax ? null : folderRow(f);");
    expect(rail).toContain("{isMax && <MaxLabelTools");
    const list = read("../components/app/mail/ThreadList.tsx");
    expect(list).toContain("if (!isMax) return <ThreadListInner {...props} />;");
    const bar = read("../components/app/mail/MaxListBar.tsx");
    for (const w of ["Mark all as read", "Select messages to see more actions", "Up to date."]) expect(bar).toContain(w);
    const glue = read("../../server/rust/dnsauth_glue.rs");
    expect(glue).toContain("return crate::mailx_glue::dispatch(proc, token, input).await;");
    expect(glue).toContain("This part of the mailbox is included in Business Max.");
    // no technology word on the new screens (his 22 Dec 23:41 rule)
    for (const src of [bar, read("../components/app/mail/MaxLabelTools.tsx")]) {
      for (const bad of ["Rust", "WebTransport", "ML-DSA", "Ed25519", "SQL", "kernel"]) expect(src.includes(`>${bad}`)).toBe(false);
    }
  });
});
