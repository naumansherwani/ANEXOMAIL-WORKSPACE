/**
 * Reading a conversation the way the best mail programs do (his 23 Dec 2026 07:13 word: "Gmail se compete, Microsoft jaisa khula khula,
 * thread ki mail khul ke samne aati hai buri lagti hai"). Every package. Pure rules, no React.
 *
 *  - Gmail conversation view: older messages collapsed to one line, the newest one open, "N older messages" for a long middle,
 *    "Expand all" at the top. Click a line to open it, click its header to close it again.
 *  - Gmail "Show trimmed content": the text a reply repeats from earlier in the thread is hidden behind three dots.
 *  - Outlook dark mode: a simple message is shown on the dark reading pane; a designed (complex) message keeps its own look,
 *    and "Turn on the lights" shows any message in its original colours.
 */

/** Where the quoted earlier mail starts in a plain-text reply (Gmail, Outlook, Apple Mail and Anexomail forms). */
const QUOTE_START: RegExp[] = [
  /^\s*On .{3,200}wrote:\s*$/,
  /^\s*On .{3,200}$/, // Gmail wraps "On Wed, ... <a@b>" + "wrote:" over two lines
  /^-{2,}\s*Original Message\s*-{2,}\s*$/i,
  /^\s*From:\s.+$/,
  /^\s*>/,
];

export type SplitText = { main: string; quoted: string };

/** Splits a plain-text body into what is new and what is quoted from earlier. Nothing is lost: main + quoted = the body. */
export function splitQuotedText(text: string | null | undefined): SplitText {
  const body = (text ?? "").replace(/\r\n/g, "\n");
  const lines = body.split("\n");
  for (let i = 1; i < lines.length; i++) {
    const line = lines[i] ?? "";
    const next = lines[i + 1] ?? "";
    const twoLineOn = /^\s*On .{3,200}$/.test(line) && /^\s*.{0,200}wrote:\s*$/.test(next);
    const hit = QUOTE_START.some((re, k) => (k === 1 ? twoLineOn : re.test(line)));
    if (!hit) continue;
    // a "From:" line only counts when a header block follows (Outlook), so a sentence starting with "From:" stays
    if (/^\s*From:\s/.test(line) && !/^\s*(Sent|Date|To):\s/i.test(next)) continue;
    // a single ">" line in the middle of a text is not a quote trail unless the rest of the mail is quoted
    if (/^\s*>/.test(line) && !lines.slice(i).every((l) => /^\s*(>|$)/.test(l))) continue;
    const main = lines.slice(0, i).join("\n").replace(/\s+$/, "");
    const quoted = lines.slice(i).join("\n");
    if (!main.trim() || main.split("\n").every((l) => /^\s*(>|$)/.test(l))) return { main: body, quoted: "" };
    return { main, quoted };
  }
  return { main: body, quoted: "" };
}

/** The HTML blocks mail programs use for the quoted earlier mail (Gmail, Outlook web and desktop, Apple Mail, Thunderbird). */
export const QUOTE_SELECTORS = [
  ".gmail_quote",
  ".gmail_extra",
  "blockquote[type=cite]",
  "#appendonsend",
  "#divRplyFwdMsg",
  "div.OutlookMessageHeader",
  ".moz-cite-prefix",
  ".yahoo_quoted",
] as const;

const QUOTE_HTML = /class\s*=\s*["'][^"']*\b(gmail_quote|gmail_extra|yahoo_quoted|moz-cite-prefix)\b|<blockquote[^>]*type\s*=\s*["']?cite|id\s*=\s*["'](appendonsend|divRplyFwdMsg)["']|OutlookMessageHeader/i;

export function htmlHasQuote(html: string | null | undefined): boolean {
  return QUOTE_HTML.test(html ?? "");
}

/** The style that hides the quoted part inside the message frame until "Show trimmed content" is pressed. */
export function hideQuoteCss(): string {
  return `${QUOTE_SELECTORS.join(",")}{display:none!important}`;
}

/**
 * A "simple" message has no design of its own (no colours, backgrounds, tables, images or style sheets): it is shown on the dark
 * reading pane like Outlook dark mode. Anything designed keeps its own colours on white, so a newsletter is never broken.
 */
export function isSimpleHtml(html: string | null | undefined): boolean {
  const h = html ?? "";
  if (!h.trim()) return true;
  return !/<(table|img|style|svg|video|picture|canvas)\b|\bbgcolor\s*=|\bbackground(-color|-image)?\s*[:=]|(^|[\s;"'])color\s*:|<font\b[^>]*\bcolor\s*=/i.test(h);
}

/** One-line preview of a collapsed message (Gmail shows the first words of what is new, never the quoted trail). */
export function collapsedPreview(text: string | null | undefined, html: string | null | undefined, max = 140): string {
  let t = text ?? "";
  if (!t.trim() && html) t = html.replace(/<(style|script)[\s\S]*?<\/\1>/gi, " ").replace(/<[^>]+>/g, " ").replace(/&nbsp;/g, " ").replace(/&amp;/g, "&");
  const { main } = splitQuotedText(t);
  const one = main.replace(/\s+/g, " ").trim();
  return one.length > max ? `${one.slice(0, max - 1).trimEnd()}…` : one;
}

export type ConversationRow =
  | { kind: "open"; index: number }
  | { kind: "line"; index: number }
  | { kind: "older"; count: number; from: number };

/**
 * Gmail conversation view: the newest message open, the rest one line each; when more than three lines would sit between the
 * first and the last two, they fold into one "N older messages" row. `opened` holds the messages the person opened.
 */
export function conversationRows(total: number, opened: ReadonlySet<number>, expandAll: boolean): ConversationRow[] {
  if (total <= 0) return [];
  const last = total - 1;
  const isOpen = (i: number) => expandAll || i === last || opened.has(i);
  if (expandAll || total <= 4) {
    return Array.from({ length: total }, (_, i) => (isOpen(i) ? { kind: "open", index: i } : { kind: "line", index: i }));
  }
  const rows: ConversationRow[] = [];
  rows.push(isOpen(0) ? { kind: "open", index: 0 } : { kind: "line", index: 0 });
  const midFrom = 1;
  const midTo = last - 2; // the two before the newest stay visible as lines
  const anyMidOpen = Array.from({ length: midTo - midFrom + 1 }, (_, k) => midFrom + k).some((i) => opened.has(i));
  if (midTo >= midFrom && !anyMidOpen) {
    rows.push({ kind: "older", count: midTo - midFrom + 1, from: midFrom });
  } else {
    for (let i = midFrom; i <= midTo; i++) rows.push(isOpen(i) ? { kind: "open", index: i } : { kind: "line", index: i });
  }
  for (let i = Math.max(midTo + 1, 1); i <= last; i++) rows.push(isOpen(i) ? { kind: "open", index: i } : { kind: "line", index: i });
  return rows;
}
