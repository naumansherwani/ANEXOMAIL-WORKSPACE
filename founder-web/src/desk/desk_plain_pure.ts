// ADMIN DESK (RESOLUTION HUB) BL-29CC1-D5C (7 Dec 2026): the PLAIN WORDS of the Hub in ONE place. PURE (no browser, no network). Words only: no colour, no layout, no data path is here.
// World-level law (his 2 Dec 23:48): a person who has never seen the product understands every line. Reference patterns read from pages (Rule 52 17th entry): an empty list is a short positive title, one next step and one action;
// a status is never colour alone (a shape or symbol plus a word); an off state that is normal is not an alarm. The words below were shown to him in the demo W-PLAIN-WORDS-DEMO-07DEC.html (Hub colours copied from DeskShell.tsx) and written as code by his word.

/** ONE product name and ONE release line (his 7 Dec word: VERSION Anexomail Command OS . Release 1.0). Every screen that shows the version reads this line. */
export const PRODUCT = "Anexomail Command OS";
export const RELEASE = "Release 1.0";
export const VERSION_LINE = `${PRODUCT} · ${RELEASE}`;

/** W10 UNDONE by his word 9 Dec 2026 02:22: the sidebar group headings are the ORIGINAL ones from the first day (Anexomail Workspace, Customer Operations, Anexomail Command OS, Restricted Vault Perimeter). No plain-word rewrite of a heading. The function stays so nothing else changes. */
const GROUP_WORDS: Record<string, string> = {};
export const groupWord = (stored: string): string => GROUP_WORDS[stored] ?? stored;

/** His word 9 Dec 2026 (pick B): the listed 3 Dec words are back (Link open/closed, The link, Last crossing, Window last 24 hours, Recompute every record..., Nothing has crossed yet, footer line, Connecting…, Everything we measure is working., Plans and prices are not connected yet, Page not found); everything else stays. W1 to W9: the Bridge screen. The off state is NORMAL, never an alarm. */
export const BRIDGE = {
  title: "Executive Command connection",
  subline: "Money matters and counts are shared with Executive Command only while the connection is on. Only the Chairman can turn it on.",
  on: "Link open", off: "Link closed",
  connectionBox: "The link", lastMessage: "Last crossing", declined: "Declined requests",
  offNow: "The connection is off.", offIn: "Connection turns off in",
  barTitle: "Window, last 24 hours", barGroup: "Connection on, each hour of the last 24 hours", barHint: "Press an hour to see the exact time the connection was on.",
  noDeclined: "No declined requests in the last 24 hours.", declinedTitle: "Declined, last 24 hours",
  recordsTitle: "Records", recordsLine: "Recompute every record of this link from its first row.",
  quietTitle: "Needs attention", quietHead: "✓ Nothing needs attention", attentionTitle: "Needs attention",
  caughtUp: "All caught up", caughtUpEsc: "A money matter sent by an employee will appear here.", caughtUpAct: "Nothing has crossed yet.",
  openEsc: "Open Escalations",
  howTitle: "How this works",
  howBody: "Only counts and plain words cross this link. Nothing from Executive Command's own mail or data reaches the Command OS, and the Command OS never calls Executive Command.",
} as const;

/** W7: when the connection is off and nothing else is wrong, the box says so plainly instead of a false alarm. */
export function offIsNormal(administrator: boolean): string {
  return administrator
    ? "Off is normal. When you need the connection, turn it on in the Security Vault."
    : "Off is normal. Escalations wait until the Chairman turns the connection on.";
}

/** W11: the Security Vault lock screen speaks to a person, not at him. */
/** W11 UNDONE by his word 9 Dec 2026 02:40: the Security Vault lock screen carries its ORIGINAL words (3 Dec 2026 state, same as the founder side naming): heading Restricted Vault Perimeter, the Zero-Trust paragraph, the plain button Stop requiring device-bound session. */
export const VAULT_LOCK = {
  title: "Restricted Vault Perimeter",
  body: "Security posture and key custody telemetry are sealed under Zero-Trust governance. Executive clearance only; operators must remain outside this red zone and never attempt access.",
} as const;
export const VAULT_CARD_WHAT = "Restricted Vault Perimeter: executive clearance only";

/** W12 and W14: the first connection chip, the dashboard lines that used builder words. */
export const CONNECTING_CHIP = "Connecting…";
export const PRICES_WORDS = "Plans and prices are not connected yet";
export const HEALTH_OK = "Everything we measure is working.";

/** W13: one number cannot say healthy while a line below says something waits. Urgent and waiting alerts are told apart. */
export function urgentLine(p1: number, unacked: number | null): string {
  if (p1 > 0) return `${p1} need${p1 === 1 ? "s" : ""} you now.`;
  return unacked && unacked > 0 ? "Nothing urgent. Some alerts still wait for you." : "Nothing urgent.";
}
/** W13 and W14: a long wait is told in days, not in a number of hours and minutes that nobody can read at a glance. */
export function waitWords(seconds: number | null): string | null {
  if (seconds === null || seconds < 0) return null;
  const m = Math.floor(seconds / 60), h = Math.floor(m / 60);
  if (h >= 48) { const d = Math.floor(h / 24), r = h % 24; return `${d} days${r ? ` ${r} hours` : ""}`; }
  if (h >= 1) return `${h} h ${m % 60} min`;
  return `${m} min ${Math.round(seconds % 60)} s`;
}
/** W14: the clock says which time zone it shows. */
export function zoneWord(d: Date, home = ""): string {
  const part = new Intl.DateTimeFormat("en", { timeZoneName: "short" }).formatToParts(d).find((p) => p.type === "timeZoneName")?.value ?? "";
  return home ? `${home} · ${part}` : part;
}

/** W15: a page that is planned but not built says so, with the next step; a page that does not exist says that. */
export function comingSoon(label: string): { title: string; body: string; action: string } {
  return { title: `${label} is coming soon`, body: "We are building this part now. It will show here as soon as it opens.", action: "Back to Dashboard" };
}
export const NO_SUCH_PAGE = { title: "Page not found", body: "Check the address, or go back to the Dashboard.", action: "Back to Dashboard" } as const;
