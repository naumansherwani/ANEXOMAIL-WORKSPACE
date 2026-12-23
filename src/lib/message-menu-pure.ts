// His 23 Dec 2026 07:52 and 08:04 words: the Gmail per-message three-dot menu, for every package, every item real.
// Pure rules only (no React): the message source text, the file name, and which items a plan may press.
import type { MailMessage } from "@/lib/mail";

export const MAIL_REPLY_EVENT = "ax:mail-reply";
export type ReplyMode = "reply" | "all" | "forward";
export type ReplyRequest = { mode: ReplyMode; messageId: string };

/** RFC 5322 header value: no line break may break the header (header injection), non-ASCII kept as UTF-8. */
function headerValue(v: string): string {
  return String(v ?? "").replace(/[\r\n]+/g, " ").trim();
}

/** RFC 5322 date (always UTC so the text is the same on every device). */
export function rfc5322Date(iso: string): string {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return "";
  const day = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][d.getUTCDay()];
  const mon = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][d.getUTCMonth()];
  const p = (n: number) => String(n).padStart(2, "0");
  return `${day}, ${p(d.getUTCDate())} ${mon} ${d.getUTCFullYear()} ${p(d.getUTCHours())}:${p(d.getUTCMinutes())}:${p(d.getUTCSeconds())} +0000`;
}

function fromLine(m: Pick<MailMessage, "from_name" | "from_address">): string {
  const addr = headerValue(m.from_address);
  const name = headerValue(m.from_name ?? "").replace(/"/g, "'");
  return name ? `"${name}" <${addr}>` : addr;
}

/**
 * The message as one RFC 5322 / MIME text (CRLF line ends), built from what the workspace keeps for it:
 * headers, the text part and, when there is one, the formatted part. Attachments are named, not embedded.
 */
export function messageSource(m: MailMessage, threadSubject: string): string {
  const subject = headerValue(m.subject ?? threadSubject ?? "");
  const head = [
    `From: ${fromLine(m)}`,
    m.to.length ? `To: ${m.to.map(headerValue).join(", ")}` : "",
    m.cc.length ? `Cc: ${m.cc.map(headerValue).join(", ")}` : "",
    `Subject: ${subject}`,
    `Date: ${rfc5322Date(m.sent_at)}`,
    `X-Anexomail-Message: ${headerValue(m.id)}`,
    m.attachments.length ? `X-Anexomail-Attachments: ${m.attachments.map((a) => headerValue(a.filename)).join("; ")}` : "",
    "MIME-Version: 1.0",
  ].filter(Boolean);
  const text = String(m.body_text ?? "").replace(/\r?\n/g, "\r\n");
  if (!m.body_html) {
    return [...head, 'Content-Type: text/plain; charset="utf-8"', "Content-Transfer-Encoding: 8bit", "", text].join("\r\n");
  }
  const boundary = `anexo-${m.id.replace(/[^a-zA-Z0-9]/g, "").slice(0, 24) || "part"}`;
  const html = String(m.body_html).replace(/\r?\n/g, "\r\n");
  return [
    ...head,
    `Content-Type: multipart/alternative; boundary="${boundary}"`,
    "",
    `--${boundary}`,
    'Content-Type: text/plain; charset="utf-8"',
    "Content-Transfer-Encoding: 8bit",
    "",
    text,
    `--${boundary}`,
    'Content-Type: text/html; charset="utf-8"',
    "Content-Transfer-Encoding: 8bit",
    "",
    html,
    `--${boundary}--`,
    "",
  ].join("\r\n");
}

/** A safe file name for Download message: letters, digits, spaces, . _ - only (his file-name rule). */
export function emlFilename(subject: string | null, sentAt: string): string {
  const base =
    String(subject ?? "")
      .normalize("NFKC")
      .replace(/[^\p{L}\p{N} ._-]+/gu, " ")
      .replace(/\s+/g, " ")
      .trim()
      .slice(0, 80) || "message";
  const day = /^\d{4}-\d{2}-\d{2}/.test(sentAt) ? sentAt.slice(0, 10) : "";
  return `${base}${day ? ` ${day}` : ""}.eml`;
}

/** Mark unread is a Max door today; every other item works on every package. */
export function canMarkUnread(billed: string | null | undefined): boolean {
  return billed === "business_max";
}
