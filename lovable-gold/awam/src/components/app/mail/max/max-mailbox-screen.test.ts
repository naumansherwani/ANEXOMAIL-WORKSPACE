// Demo v3 in code (his 23 Dec 2026 words): the parts of the approved screen, and the old features kept.
import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";

import { filterMaxTab, MAX_TABS, MAX_TILE, poolPercent } from "@/lib/max-mailbox";
import { maxMailFolders } from "@/lib/ia";
import type { ThreadListItem } from "@/lib/mail";
import { MAX_MAILBOX_CSS } from "./max-mailbox-css";

const read = (p: string) => readFileSync(new URL(p, import.meta.url), "utf8");
const screen = read("./MaxMailbox.tsx");
const route = read("../../../../routes/app.mail.$folder.tsx");

const row = (id: string, more: Partial<ThreadListItem>): ThreadListItem =>
  ({ id, unread: false, has_attachments: false, snippet: "", ...more }) as ThreadListItem;

describe("demo v3 Max mailbox", () => {
  const list = [
    row("a", { unread: true }),
    row("b", { snippet: "-----BEGIN PGP MESSAGE----- x" }),
    row("c", { has_attachments: true }),
  ];

  it("filters the four tabs", () => {
    expect(MAX_TABS.map((t) => t.label)).toEqual(["All", "Unread", "Locked", "With files"]);
    expect(filterMaxTab(list, "all")?.length).toBe(3);
    expect(filterMaxTab(list, "unread")?.map((t) => t.id)).toEqual(["a"]);
    expect(filterMaxTab(list, "locked")?.map((t) => t.id)).toEqual(["b"]);
    expect(filterMaxTab(list, "files")?.map((t) => t.id)).toEqual(["c"]);
    expect(filterMaxTab(undefined, "unread")).toBeUndefined();
  });

  it("never draws the storage bar past full or below empty", () => {
    expect(poolPercent(undefined)).toBe(0);
    expect(poolPercent(-1)).toBe(0);
    expect(poolPercent(125e12)).toBe(50);
    expect(poolPercent(900e12)).toBe(100);
  });

  it("gives every Max folder its tile colour", () => {
    for (const f of [...maxMailFolders("main"), ...maxMailFolders("more")]) expect(MAX_TILE[f.id]).toBeDefined();
  });

  it("carries the parts of the approved screen", () => {
    for (const part of ["mxv3-new", "mxv3-tile", "mxv3-box", "mxv3-chips", "mxv3-cats", "mxv3-tabs", "mxv3-store", "mxv3-fab", "mxv3-idle"]) {
      expect(screen).toContain(part);
      expect(MAX_MAILBOX_CSS).toContain(`.${part}`);
    }
    for (const words of ["Manage subscriptions", "Storage update", "part of", "of 250 TB", 'aria-label="Snooze"', 'aria-label="Mark unread"']) {
      expect(screen).toContain(words);
    }
  });

  it("keeps the old mailbox functions and the old screen for other packages", () => {
    for (const kept of ["<ThreadList", "onSwipeArchive", "onSwipeSnooze", "onLongPress", "onStar", "onDrop", "HandoffBanner", "mail-search"]) {
      expect(screen).toContain(kept);
    }
    expect(route).toContain("if (isMax) {");
    expect(route).toContain("<MailRail");
    expect(route).toContain("<Outlet />");
    expect(route).toContain("{mailFoldersFor(proMail).map((f) => {");
    expect(route).toContain('case "j":');
  });

  it("keeps its style inside the Max screen", () => {
    expect(MAX_MAILBOX_CSS).not.toMatch(/^\s*(button|input|body|html)\s*\{/m);
    expect(MAX_MAILBOX_CSS).toContain("prefers-reduced-motion");
  });
});

describe("his 23 Dec 2026 05:31 word: open layout and no import card", () => {
  const css = readFileSync("src/components/app/mail/max/max-mailbox-css.ts", "utf8");
  it("the Max mailbox is at least 920 px tall on tablet and computer, so the page scrolls on the side", () => {
    expect(css).toContain("@media (min-width:761px){.mxv3{min-height:920px}}");
  });
  it("no Import old mail or Moving from Gmail link on any mail screen", () => {
    for (const f of ["src/components/app/mail/InboxWelcome.tsx", "src/components/app/mail/MailRail.tsx", "src/components/app/mail/max/MaxMailbox.tsx"]) {
      const s = readFileSync(f, "utf8");
      expect(s).not.toContain('to="/app/import"');
    }
    expect(readFileSync("src/routes/app.import.tsx", "utf8")).toContain('ParkedPage product="managed_move_in"');
  });
});
