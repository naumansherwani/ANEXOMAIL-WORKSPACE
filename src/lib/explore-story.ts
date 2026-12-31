/**
 * "Explore workspace" (his 31 Dec 2026 22:05 word: the button only opened the sign-in). One mail is followed through the whole workspace, and the visitor does each step himself.
 * The people and the company are an example and are called so on the page. The record beside it is real: the visitor's own browser joins every line to the one before it with SHA-256.
 */
export type StepKey = "mail" | "promise" | "meeting" | "deal" | "safety";
export type Line = { text: string; at: string; prev: string; hash: string };

export const STEPS: { key: StepKey; room: string; title: string; words: string; act: string; done: string; line: string }[] = [
  { key: "mail", room: "Mail", title: "A customer writes to sales@", words: "Everyone in sales sees the mail. One person takes it, and the others see his name on it.", act: "Take this mail", done: "It is yours. Nobody else answers it by mistake.", line: "Mail from Sara Haddad taken by you" },
  { key: "promise", room: "Work", title: "You promise the offer for Monday", words: "A sentence with a promise becomes a task with a person and a day. It keeps its link to the mail.", act: "Keep the promise", done: "The task stands in your list for Monday. It can not get lost in a folder.", line: "Promise kept as a task: send the offer on Monday" },
  { key: "meeting", room: "Calendar", title: "Sara wants to talk first", words: "She is in Dubai, you are where you are. Your booking page shows each of you the right hour.", act: "Book this hour", done: "Both calendars have it, each in its own time.", line: "Meeting with Sara Haddad booked" },
  { key: "deal", room: "CRM", title: "The talk becomes a deal", words: "The mail, the promise and the meeting are already in the story of the deal. You only move the card.", act: "Move it to Proposal", done: "The card moved, and its line in the record was written in the same moment.", line: "Deal Haddad Trading moved from Qualified to Proposal" },
  { key: "safety", room: "Safety", title: "A laptop is lost at the airport", words: "One press ends every session on it. The mail and the customers stay with the company.", act: "End that laptop", done: "The door is closed. The record says when, and who closed it.", line: "Lost laptop ended, 2 sessions closed" },
];

export async function sha256(text: string): Promise<string> {
  const d = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

export async function addLine(chain: Line[], text: string, at: string): Promise<Line[]> {
  const prev = chain[chain.length - 1]?.hash ?? "0".repeat(64);
  return [...chain, { text, at, prev, hash: await sha256(`${prev}\n${at}\n${text}`) }];
}

/** The number of the first line that is not the one that was written; -1 when all are right. */
export async function firstBroken(chain: Line[]): Promise<number> {
  let prev = "0".repeat(64);
  for (let i = 0; i < chain.length; i++) {
    const l = chain[i]!;
    if (l.prev !== prev || l.hash !== (await sha256(`${prev}\n${l.at}\n${l.text}`))) return i;
    prev = l.hash;
  }
  return -1;
}

/** Next Monday, 3 in the afternoon in Dubai, as each of the two people sees it. */
export function meetingHours(now: Date, zone: string): { theirs: string; yours: string; when: Date } {
  const d = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate(), 11));
  d.setUTCDate(d.getUTCDate() + (((1 - d.getUTCDay() + 7) % 7) || 7));
  const say = (z: string) => new Intl.DateTimeFormat("en-GB", { weekday: "long", day: "numeric", month: "long", hour: "2-digit", minute: "2-digit", timeZone: z }).format(d);
  return { theirs: say("Asia/Dubai"), yours: say(zone), when: d };
}
