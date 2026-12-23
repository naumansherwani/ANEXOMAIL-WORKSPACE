import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";

import {
  collapsedPreview,
  conversationRows,
  hideQuoteCss,
  htmlHasQuote,
  isSimpleHtml,
  splitQuotedText,
} from "./mail-read-pure";

describe("Gmail show trimmed content (plain text)", () => {
  it("hides the quoted earlier mail and keeps the new words", () => {
    const body = "HELLO THIS IS FOUNDER\n\nOn Wed, Dec 23, 2026 at 6:12 AM <business.max.test@anexomail.com>\nwrote:\n> Assalam o Alaikum.";
    const s = splitQuotedText(body);
    expect(s.main).toBe("HELLO THIS IS FOUNDER");
    expect(s.quoted.startsWith("On Wed")).toBe(true);
    expect(`${s.main}\n\n${s.quoted}`.includes("Assalam")).toBe(true);
  });
  it("one-line 'On ... wrote:' and Outlook 'From/Sent' blocks", () => {
    expect(splitQuotedText("ok\nOn Mon, Bob wrote:\n> hi").main).toBe("ok");
    expect(splitQuotedText("thanks\nFrom: Bob <b@x.com>\nSent: Monday\nhi").main).toBe("thanks");
  });
  it("never hides a sentence that only looks like a quote", () => {
    expect(splitQuotedText("From: the start we agreed\nyes").quoted).toBe("");
    expect(splitQuotedText("a\n> one line\nb").quoted).toBe("");
    expect(splitQuotedText("> all quoted\n> still").quoted).toBe("");
  });
});

describe("HTML quotes and dark reading", () => {
  it("finds the quote blocks of Gmail and Outlook", () => {
    expect(htmlHasQuote('<div class="gmail_quote">x</div>')).toBe(true);
    expect(htmlHasQuote('<div id="appendonsend"></div>')).toBe(true);
    expect(htmlHasQuote("<p>plain</p>")).toBe(false);
    expect(hideQuoteCss()).toContain(".gmail_quote");
  });
  it("only a message without its own design goes dark", () => {
    expect(isSimpleHtml('<div dir="ltr">HELLO<br><div class="gmail_quote">On...</div></div>')).toBe(true);
    expect(isSimpleHtml('<table bgcolor="#fff"><tr><td>news</td></tr></table>')).toBe(false);
    expect(isSimpleHtml('<p style="color:#333">x</p>')).toBe(false);
    expect(isSimpleHtml('<img src="cid:a">')).toBe(false);
  });
  it("collapsed line shows only the new words", () => {
    expect(collapsedPreview("Hi there\nOn Mon, Bob wrote:\n> old", null)).toBe("Hi there");
    expect(collapsedPreview(null, "<p>Hello&nbsp;<b>you</b></p>")).toBe("Hello you");
  });
});

describe("Gmail conversation view", () => {
  it("newest open, the rest one line", () => {
    expect(conversationRows(2, new Set(), false)).toEqual([{ kind: "line", index: 0 }, { kind: "open", index: 1 }]);
  });
  it("a long middle folds into N older messages", () => {
    const r = conversationRows(8, new Set(), false);
    expect(r[0]).toEqual({ kind: "line", index: 0 });
    expect(r[1]).toEqual({ kind: "older", count: 5, from: 1 });
    expect(r.at(-1)).toEqual({ kind: "open", index: 7 });
    expect(r).toEqual([{ kind: "line", index: 0 }, { kind: "older", count: 5, from: 1 }, { kind: "line", index: 6 }, { kind: "open", index: 7 }]);
  });
  it("expand all opens every message; an opened middle message shows the middle", () => {
    expect(conversationRows(6, new Set(), true).every((x) => x.kind === "open")).toBe(true);
    expect(conversationRows(8, new Set([3]), false).some((x) => x.kind === "open" && x.index === 3)).toBe(true);
  });
  it("is wired into the reader for every package", () => {
    const src = readFileSync(new URL("../routes/app.mail.$folder.$threadId.tsx", import.meta.url), "utf8");
    expect(src).toContain("conversationRows(");
    expect(src).toContain("Show trimmed content");
    const safe = readFileSync(new URL("../components/app/mail/SafeMailBody.tsx", import.meta.url), "utf8");
    expect(safe).toContain("Turn on the lights");
    expect(safe).toContain("hideQuoteCss()");
  });
});
