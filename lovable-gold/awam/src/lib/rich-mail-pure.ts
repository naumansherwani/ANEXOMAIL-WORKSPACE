// Business Max compose, rich text (his 23 Dec 2026 01:55 and 01:57 words: the founder compose features, moulded for the awam).
// Browser wall 1 of 2: the editor's DOM is turned into mail HTML by an ALLOW-LIST walk, never by copying innerHTML. Only
// bold, italic, underline, inline code, link (https or mailto), bullet and numbered list, quote and line break survive;
// every other tag keeps its text and loses the tag, every attribute except a safe link address is dropped.
// Wall 2 is the server (mail_glue.rs mail_html_clean): it cleans again and decides. Pure: works on a small node shape.

export type RichNode = {
  nodeType: number;
  nodeName: string;
  textContent: string | null;
  childNodes: ArrayLike<RichNode>;
  getAttribute?: (name: string) => string | null;
};

const INLINE: Record<string, string> = { b: "strong", strong: "strong", i: "em", em: "em", u: "u", code: "code" };
const BLOCK: Record<string, string> = {
  ul: "ul", ol: "ol", li: "li", blockquote: "blockquote", p: "p", div: "p",
  // his 23 Dec 2026 02:5x word: the "/" block menu (heading, checklist, table, divider) — the same tags pass wall 2 (mail_glue.rs HTML_KEEP)
  h1: "h3", h2: "h3", h3: "h3", table: "table", thead: "thead", tbody: "tbody", tr: "tr", th: "th", td: "td", s: "s", strike: "s",
};
export const RICH_HTML_MAX = 1_048_576;

export function escapeHtml(s: string): string {
  return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
}

/** Only https and mailto links are kept (no javascript:, data:, http:). */
export function safeHref(h: string | null | undefined): string | null {
  const v = (h ?? "").trim();
  if (!/^(https:\/\/[^\s<>"]+|mailto:[^\s<>"]+)$/i.test(v)) return null;
  return v;
}

function walk(n: RichNode): string {
  if (n.nodeType === 3) return escapeHtml(n.textContent ?? "");
  if (n.nodeType !== 1) return "";
  const tag = n.nodeName.toLowerCase();
  if (tag === "script" || tag === "style" || tag === "iframe" || tag === "object" || tag === "template") return "";
  const inner = Array.from(n.childNodes).map(walk).join("");
  if (tag === "br") return "<br>";
  if (tag === "hr") return "<hr>";
  if (INLINE[tag]) return inner ? `<${INLINE[tag]}>${inner}</${INLINE[tag]}>` : "";
  if (tag === "a") {
    const href = safeHref(n.getAttribute?.("href"));
    return href ? `<a href="${escapeHtml(href)}">${inner}</a>` : inner;
  }
  if (BLOCK[tag]) return `<${BLOCK[tag]}>${inner}</${BLOCK[tag]}>`;
  return inner; // any other tag: text kept, tag dropped
}

/** The editor root -> mail HTML (allow-list). Empty editor -> "". */
export function richToHtml(root: RichNode): string {
  const html = Array.from(root.childNodes).map(walk).join("");
  const bare = html.replace(/<br>|<\/?p>/g, "").trim();
  return bare ? html.slice(0, RICH_HTML_MAX) : "";
}

/** The editor root -> the plain twin of the mail (the text part, drafts, the mail lock and the checks use it). */
export function richToText(root: RichNode): string {
  const out: string[] = [];
  const go = (n: RichNode) => {
    if (n.nodeType === 3) { out.push(n.textContent ?? ""); return; }
    if (n.nodeType !== 1) return;
    const tag = n.nodeName.toLowerCase();
    if (tag === "br") { out.push("\n"); return; }
    if (tag === "hr") { out.push("\n———\n"); return; }
    if (tag === "li") out.push("• ");
    Array.from(n.childNodes).forEach(go);
    if (tag === "td" || tag === "th") out.push(" | ");
    if (tag === "p" || tag === "div" || tag === "li" || tag === "blockquote" || tag === "tr" || /^h[1-6]$/.test(tag)) out.push("\n");
    if (tag === "a") {
      const href = safeHref(n.getAttribute?.("href"));
      if (href && href !== (n.textContent ?? "")) out.push(` (${href})`);
    }
  };
  Array.from(root.childNodes).forEach(go);
  return out.join("").replace(/\n{3,}/g, "\n\n").trim();
}
