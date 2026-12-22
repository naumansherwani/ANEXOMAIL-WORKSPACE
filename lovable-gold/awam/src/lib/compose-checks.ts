// Business Max compose (his 23 Dec 2026 01:59 word: every advanced compose feature of the world, from web search).
// The forgotten-attachment reminder (Gmail has it): the words say a file is attached but no file is. Pure.
const WORDS = /\b(attached|attachment|attachments|attaching|enclosed|find attached|see attached|ساتھ منسلک|منسلک)\b/i;

/** True when the text mentions an attachment and nothing is attached. Quoted lines (starting with >) are ignored. */
export function forgotAttachment(text: string, fileCount: number): boolean {
  if (fileCount > 0) return false;
  const own = text
    .split("\n")
    .filter((l) => !l.trimStart().startsWith(">"))
    .join("\n");
  return WORDS.test(own);
}

// ── His 23 Dec 2026 02:18 list, P0 and P1 (pure rules; the screen is MaxComposeGuards.tsx) ──

/** Every address of To, Cc and Bcc, lower case, without names or duplicates. */
export function recipientsOf(...fields: string[]): string[] {
  const out = new Set<string>();
  for (const f of fields) {
    for (const part of f.split(/[,;\n]/)) {
      const m = part.match(/<([^>]+)>/);
      const a = (m ? m[1] : part).trim().toLowerCase();
      if (/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(a)) out.add(a);
    }
  }
  return [...out];
}

export const domainOf = (addr: string): string => addr.slice(addr.lastIndexOf("@") + 1).toLowerCase();

/** Recipients outside the sender's own company domain (the external-domain banner). */
export function outsideRecipients(list: string[], ownDomain: string): string[] {
  const own = ownDomain.toLowerCase();
  if (!own) return [];
  return list.filter((a) => domainOf(a) !== own);
}

function distance(a: string, b: string): number {
  const d = Array.from({ length: a.length + 1 }, (_, i) => [i, ...Array(b.length).fill(0)]);
  for (let j = 1; j <= b.length; j++) d[0][j] = j;
  for (let i = 1; i <= a.length; i++)
    for (let j = 1; j <= b.length; j++)
      d[i][j] = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
  return d[a.length][b.length];
}
const fold = (s: string) => s.replace(/0/g, "o").replace(/[1l|]/g, "i").replace(/rn/g, "m").replace(/vv/g, "w");

/** A domain that looks almost like a trusted one (spoof warning): one or two letters off, or the same after look-alike letters are folded. */
export function lookalikeOf(domain: string, trusted: string[]): string | null {
  const d = domain.toLowerCase();
  for (const t0 of trusted) {
    const t = t0.toLowerCase();
    if (!t || d === t) continue;
    if (fold(d) === fold(t)) return t;
    if (Math.abs(d.length - t.length) <= 2 && t.length >= 6 && distance(d, t) <= (t.length >= 10 ? 2 : 1)) return t;
  }
  return null;
}

/** Internal draft notes ([[note: ...]]) never leave the company: they are cut out of the text and the formatted part before sending. */
export const NOTE_RE = /\[\[\s*note:[\s\S]*?\]\]/gi;
export function stripNotes(s: string): string {
  return s.replace(NOTE_RE, "").replace(/[ \t]+\n/g, "\n").replace(/\n{3,}/g, "\n\n");
}
export const hasNotes = (s: string) => /\[\[\s*note:/i.test(s);
