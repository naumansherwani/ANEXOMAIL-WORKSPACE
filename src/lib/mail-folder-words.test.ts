import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";
import { draftOpenProps, emptyFolderWords } from "./mail-folder-words";

describe("folder words and drafts", () => {
  it("every folder has its own empty line, no folder says new mail lands in Drafts", () => {
    expect(emptyFolderWords("drafts")).toContain("saved here");
    expect(emptyFolderWords("sent")).not.toContain("delivered");
    expect(emptyFolderWords("unknown")).toBe("Nothing in this folder yet.");
  });
  it("a draft reopens with its own id, recipient, subject and text", () => {
    const p = draftOpenProps({ id: "d1", subject: "Hi", draft_to: "a@b.com", draft_body: "text" } as never);
    expect(p).toEqual({ initialTo: "a@b.com", initialSubject: "Hi", initialBody: "text", initialDraftId: "d1" });
  });
  it("is wired into the list, the overlay and the writer", () => {
    const list = readFileSync(new URL("../components/app/mail/ThreadList.tsx", import.meta.url), "utf8");
    expect(list).toContain("setOpenDraft(thread as DraftRow)");
    expect(readFileSync(new URL("../components/app/ComposeOverlay.tsx", import.meta.url), "utf8")).toContain("initialDraftId");
    const studio = readFileSync(new URL("../components/app/compose/ComposeStudio.tsx", import.meta.url), "utf8");
    expect(studio).toContain("useState<string | undefined>(initialDraftId)");
  });
});
