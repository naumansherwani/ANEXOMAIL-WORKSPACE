/**
 * THE TEN LINES OF A PRICE CARD (approved price cards V3, his 30 Dec 2026 22:03 word): only what sets a package apart, under four headings, never crowded.
 * HIS LAW (30 Dec 2026 20:11): a line stands on a card only after it was seen working live. A line with `waits: true` is NOT drawn.
 * To show it: look at it live, write the proof in docs/claude/state/CARD-LIVE-PROOF.json, then take the flag away. The full list of a package stays in plans.ts and in the Feature Matrix.
 */
export type MoatGroup = "People and space" | "Mail and calendar" | "CRM" | "Safety and help";
export type MoatLine = { group: MoatGroup; text: string; waits?: true };

export const PLAN_MOAT: Record<string, MoatLine[]> = {
  basic: [
    { group: "People and space", text: "Up to 5 people, one flat price" },
    { group: "People and space", text: "5 mailboxes and 15GB, on your own domain" },
    { group: "People and space", text: "Every app included, nothing extra to buy" },
    { group: "Mail and calendar", text: "Undo send, 25MB attachments" },
    { group: "Mail and calendar", text: "Every attachment checked for viruses" },
    { group: "Mail and calendar", text: "A booking link in each guest's own time" },
    { group: "Mail and calendar", text: "Google and Outlook calendars beside yours" },
    { group: "Safety and help", text: "Sign in with a passkey" },
    { group: "Safety and help", text: "Take everything out in one click" },
    { group: "Safety and help", text: "A person answers within 72 hours" },
  ],
  pro: [
    { group: "People and space", text: "Up to 20 people, one flat price" },
    { group: "People and space", text: "20 mailboxes, 300GB, 3 domains" },
    { group: "Mail and calendar", text: "Shared inbox: two people never answer the same mail" },
    { group: "Mail and calendar", text: "Send later, snooze, templates, reminders" },
    { group: "Mail and calendar", text: "Overlap Matrix for teams in many time zones" },
    { group: "Mail and calendar", text: "What a meeting costs, before you book it" },
    { group: "CRM", text: "Leads, accounts and your own pipeline stages" },
    { group: "CRM", text: "A web form that turns visitors into leads" },
    { group: "Safety and help", text: "4 trusted devices" },
    { group: "Safety and help", text: "A person answers within 48 hours" },
  ],
  business: [
    { group: "People and space", text: "Up to 60 people, 1.5TB shared" },
    { group: "People and space", text: "Sign in with your company address" },
    { group: "Mail and calendar", text: "No open or click tracking" },
    { group: "Mail and calendar", text: "A promise moves only with a written reason" },
    { group: "Mail and calendar", text: "Meeting rooms booked with the meeting" },
    { group: "CRM", text: "Every mail, note and call of a customer in one place", waits: true },
    { group: "CRM", text: "Every mail can become a lead", waits: true },
    { group: "Safety and help", text: "A record of every change, and who made it" },
    { group: "Safety and help", text: "Close a lost device or a person in one click" },
    { group: "Safety and help", text: "A person answers within 24 hours" },
  ],
  business_pro: [
    { group: "People and space", text: "Up to 570 people, 10TB shared" },
    { group: "People and space", text: "A task closes only with proof it was done" },
    { group: "Mail and calendar", text: "A warning when two commitments clash" },
    { group: "Mail and calendar", text: "50 booking links and 50 meeting rooms" },
    { group: "CRM", text: "Quotes your customer signs with one click", waits: true },
    { group: "CRM", text: "Mail sequences that stop when they answer", waits: true },
    { group: "CRM", text: "Your own rules: if this, then that", waits: true },
    { group: "CRM", text: "A team inbox that hands out mail like tickets", waits: true },
    { group: "Safety and help", text: "Support looks only with your passkey" },
    { group: "Safety and help", text: "Priority help within 12 hours" },
  ],
  business_premium: [
    { group: "People and space", text: "Up to 7,000 people, 70TB shared" },
    { group: "People and space", text: "Mailboxes on your own domain" },
    { group: "Mail and calendar", text: "Post-quantum mail keys with a record you check" },
    { group: "Mail and calendar", text: "A signed receipt for every change of a meeting" },
    { group: "CRM", text: "Invoices, and what is paid", waits: true },
    { group: "CRM", text: "Your customer's own page, in your colours", waits: true },
    { group: "CRM", text: "Forecast against target, per person", waits: true },
    { group: "CRM", text: "Response timers that warn before it is late", waits: true },
    { group: "Safety and help", text: "A lost mail key stops within 2 minutes" },
    { group: "Safety and help", text: "Priority help within 12 hours" },
  ],
  business_max: [
    { group: "People and space", text: "Unlimited people, 250TB shared" },
    { group: "People and space", text: "Many companies and domains in one account", waits: true },
    { group: "Mail and calendar", text: "250MB attachments, 500TB transfer a month" },
    { group: "Mail and calendar", text: "A signed receipt for every change of a meeting" },
    { group: "CRM", text: "Everything in the Premium CRM, no limits", waits: true },
    { group: "Safety and help", text: "Access only from your office networks", waits: true },
    { group: "Safety and help", text: "Legal hold: records nobody can delete", waits: true },
    { group: "Safety and help", text: "Audit record sent to your own systems", waits: true },
    { group: "Safety and help", text: "A lost mail key stops within 30 seconds" },
    { group: "Safety and help", text: "Your vote on new features counts first", waits: true },
  ],
};

/** What the card draws: the headings that have a line, each with its lines. */
export function moatGroups(planId: string): { group: MoatGroup; lines: string[] }[] {
  const out: { group: MoatGroup; lines: string[] }[] = [];
  for (const l of PLAN_MOAT[planId] ?? []) {
    if (l.waits) continue;
    const g = out.find((x) => x.group === l.group);
    if (g) g.lines.push(l.text);
    else out.push({ group: l.group, lines: [l.text] });
  }
  return out;
}

export const PLAN_PEOPLE: Record<string, string> = {
  basic: "Up to 5 people",
  pro: "Up to 20 people",
  business: "Up to 60 people",
  business_pro: "Up to 570 people",
  business_premium: "Up to 7,000 people",
  business_max: "Unlimited people",
};
export const PLAN_FOR: Record<string, string> = {
  basic: "A small team with a company inbox.",
  pro: "A team that answers customers every day.",
  business: "A growing company that must know who did what.",
  business_pro: "Sales and work for the whole company.",
  business_premium: "A large company, with its customers inside.",
  business_max: "The whole workspace, for any number of people.",
};

/** A row of the Feature Matrix is shown when at least one package has it today; a row that is only waiting comes after its live look. */
export const rowIsLive = (cells: string[]): boolean => cells.some((c) => c !== "—" && !/coming soon/i.test(c));
