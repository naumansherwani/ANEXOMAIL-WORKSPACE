// Business Max compose, the "/" block menu (his 23 Dec 2026 02:18 list, "Rich editing: / palette"; 02:5x word: write it).
// Type "/" at the start of a line or after a space and a small menu opens: heading, bullet list, numbered list, checklist,
// quote, code, divider, table, today's date. Pure part: the list, the filter and the trigger reader. The editor builds each
// block with DOM nodes (never an HTML string), and the allow-list walk (rich-mail-pure.ts) plus the server (mail_glue.rs)
// keep only these tags.

export type SlashBlock = { key: SlashKey; label: string; hint: string; words: string[] };
export type SlashKey = "h" | "ul" | "ol" | "check" | "quote" | "code" | "hr" | "table" | "date";

export const SLASH_BLOCKS: SlashBlock[] = [
  { key: "h", label: "Heading", hint: "A section title", words: ["heading", "title", "h"] },
  { key: "ul", label: "Bullet list", hint: "A simple list", words: ["bullet", "list", "ul"] },
  { key: "ol", label: "Numbered list", hint: "A list with numbers", words: ["numbered", "number", "ol", "list"] },
  { key: "check", label: "Checklist", hint: "Items to tick off", words: ["checklist", "todo", "task", "check"] },
  { key: "quote", label: "Quote", hint: "Quoted words", words: ["quote", "cite"] },
  { key: "code", label: "Code", hint: "Code or a command", words: ["code", "command"] },
  { key: "hr", label: "Divider", hint: "A line between parts", words: ["divider", "line", "hr", "separator"] },
  { key: "table", label: "Table", hint: "Two columns, two rows", words: ["table", "grid"] },
  { key: "date", label: "Today's date", hint: "Writes today's date", words: ["date", "today"] },
];

export const CHECK_BOX = "☐ ";

/** Blocks whose name or words start with the query (case-insensitive); an empty query lists all. */
export function filterBlocks(query: string): SlashBlock[] {
  const q = query.trim().toLowerCase();
  if (!q) return SLASH_BLOCKS;
  return SLASH_BLOCKS.filter((b) => b.label.toLowerCase().startsWith(q) || b.words.some((w) => w.startsWith(q)));
}

/** The text of the current line before the caret -> the "/query" that opens the menu, or null. */
export function slashTrigger(beforeCaret: string): { query: string; length: number } | null {
  const m = /(?:^|\s)\/([a-z]{0,12})$/i.exec(beforeCaret);
  if (!m) return null;
  return { query: m[1], length: m[1].length + 1 };
}

/** Today's date in plain words for the "date" block, e.g. "23 December 2026". */
export function todayWords(now: Date = new Date(), locale = "en-GB"): string {
  return now.toLocaleDateString(locale, { day: "numeric", month: "long", year: "numeric" });
}
