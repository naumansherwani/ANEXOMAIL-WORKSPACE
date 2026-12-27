import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";
import { renderToStaticMarkup } from "react-dom/server";

import { FOLDER_SIGN, FolderSign } from "@/components/app/mail/MailFolderSigns";
import { MAIL_FOLDERS, MAX_VIEW_FOLDERS, type MailFolder } from "@/lib/ia";

const ids = [...new Set([...MAIL_FOLDERS, ...MAX_VIEW_FOLDERS].map((f) => f.id))] as MailFolder[];

describe("mail folder signs (his 27 Dec 06:02 word)", () => {
  it("every awam folder has a sign", () => {
    for (const id of ids) expect(FOLDER_SIGN[id]).toBeDefined();
  });
  it("no two folders share one sign, so Snoozed, Scheduled and Waiting can be told apart", () => {
    const drawn = ids.map((id) => renderToStaticMarkup(<FolderSign folder={id} />).replace(/data-sign="[^"]*"/, ""));
    expect(new Set(drawn).size).toBe(ids.length);
  });
  it("both awam folder lists draw it and the founder code is never touched", () => {
    for (const f of ["MailRail.tsx", "max/MaxMailbox.tsx"]) {
      const s = readFileSync(new URL(f, import.meta.url), "utf8");
      expect(s).toContain("<FolderSign folder={");
    }
    expect(readFileSync(new URL("MailFolderSigns.tsx", import.meta.url), "utf8")).not.toContain("founder-web");
  });
});
