import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { canMarkUnread, emlFilename, messageSource, rfc5322Date } from "./message-menu-pure";
import type { MailMessage } from "./mail";

const read = (p: string) => readFileSync(new URL(p, import.meta.url), "utf8");
const msg = (over: Partial<MailMessage> = {}): MailMessage => ({
  id: "8671b949-cb02-4ca7",
  direction: "in",
  from_name: "Muhammad Nauman",
  from_address: "hostflowaibuilder@gmail.com",
  to: ["business.max.test@anexomail.com"],
  cc: [],
  subject: "Anexomail Business Max test mail",
  body_text: "Hello\nthere",
  body_html: null,
  sent_at: "2026-12-23T01:30:05.000Z",
  scheduled_at: null,
  attachments: [],
  ...over,
});

describe("AW-MAILMENU: the Gmail three-dot menu on every message (his 23 Dec 07:52 / 08:04 words)", () => {
  test("message source is RFC 5322 with CRLF and UTC date", () => {
    const s = messageSource(msg(), "x");
    expect(s.startsWith('From: "Muhammad Nauman" <hostflowaibuilder@gmail.com>\r\n')).toBe(true);
    expect(s).toContain("\r\nDate: Wed, 23 Dec 2026 01:30:05 +0000\r\n");
    expect(s).toContain('Content-Type: text/plain; charset="utf-8"');
    expect(s.endsWith("Hello\r\nthere")).toBe(true);
  });
  test("a line break can never add a header (injection refused)", () => {
    const s = messageSource(msg({ subject: "Hi\r\nBcc: evil@x.com" }), "x");
    expect(s).not.toContain("\r\nBcc:");
    expect(s).toContain("Subject: Hi Bcc: evil@x.com");
  });
  test("a formatted mail becomes multipart/alternative with both parts", () => {
    const s = messageSource(msg({ body_html: "<p>Hello</p>" }), "x");
    expect(s).toContain("multipart/alternative");
    expect(s).toContain("text/html");
    expect(s.trimEnd().endsWith("--")).toBe(true);
  });
  test("file name keeps only safe characters", () => {
    expect(emlFilename("Re: a/b & c #1", "2026-12-23T01:30:05Z")).toBe("Re a b c 1 2026-12-23.eml");
    expect(emlFilename("", "bad")).toBe("message.eml");
    expect(rfc5322Date("nope")).toBe("");
  });
  test("mark unread only where a door exists today", () => {
    expect(canMarkUnread("business_max")).toBe(true);
    expect(canMarkUnread("pro")).toBe(false);
  });
  test("wired: the menu sits in every message header and the reply bar listens", () => {
    const route = read("../routes/app.mail.$folder.$threadId.tsx");
    expect(route).toContain("<MessageMoreMenu message={message} threadId={threadId} threadSubject={threadSubject} />");
    expect(route).toContain("data-ax-msg-id={message.id}");
    expect(read("../components/app/mail/InlineReply.tsx")).toContain("window.addEventListener(MAIL_REPLY_EVENT, onPick)");
    const menu = read("../components/app/mail/MessageMoreMenu.tsx");
    for (const w of ["Reply all", "Forward", "Delete conversation", "Mark unread from here", "Report spam", "Report phishing", "Find mail from this sender", "Print", "Message source", "Download message"]) expect(menu).toContain(w);
    expect(read("../styles.css")).toContain("body[data-ax-print-msg] [data-ax-printing]");
  });
});
