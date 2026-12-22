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
