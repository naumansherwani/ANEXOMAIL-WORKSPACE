/**
 * Business Max workspace overhaul, approved demo v4 (his 23 Dec 2026 22:41 word: "V4 KA DEMO APPROVED HAI LIKHNA SHURU KERO").
 * Demo file: AWAM-MAX-WORKSPACE-OVERHAUL-DEMO-V4-23DEC.html (the demo folder of the repo)
 *
 * Every sidebar folder (not the mailbox, which has its own approved look) gets one page frame:
 *   path line  "Organization Center / Audit ledger"
 *   folder name in Max's own Ice caps, with the A logo side lines
 *   "What this is for": one plain sentence for the folder AND for every tab inside it.
 * Pure data and one pure lookup; no network, no plan logic (the caller already knows the plan is Business Max).
 */

export type MaxFrame = { section: string; name: string; tab: string; purpose: string };

type Tab = { path: string; tab: string; purpose: string; exact?: boolean };
type Folder = { base: string; section: string; name: string; tabs: Tab[] };

/** One sentence per folder and per tab, in plain words (no technology word). The words match the approved demo v4. */
export const MAX_FOLDERS: readonly Folder[] = [
  // Dashboard has no frame (his 23:08 word): the greeting line is its title, a frame above it only repeated it.
  {
    base: "/app/people", section: "Contacts", name: "People",
    tabs: [{ path: "/app/people", tab: "All people", purpose: "Everyone your company writes to, in one book, shared with your team." }],
  },
  {
    base: "/app/calendar", section: "Calendar", name: "Calendar",
    tabs: [{ path: "/app/calendar", tab: "Week", purpose: "Your week at a glance, with meetings and the time you keep for focus." }],
  },
  {
    base: "/app/work", section: "Work", name: "Work",
    tabs: [{ path: "/app/work", tab: "Board", purpose: "Tasks and promises from your mail, on one board you move from To do to Done." }],
  },
  {
    base: "/app/crm", section: "Sales", name: "CRM",
    tabs: [
      { path: "/app/crm", tab: "Overview", exact: true, purpose: "How sales are going: open deals, money won and who needs a reply." },
      { path: "/app/crm/leads", tab: "Leads", purpose: "New people who may buy, caught from your mail and forms, before they become a deal." },
      { path: "/app/crm/pipeline", tab: "Pipeline", purpose: "Every deal by stage. Move a deal when it moves." },
      { path: "/app/crm/relationships", tab: "Relationships", purpose: "How warm each customer is, from the mail you really sent and got." },
      { path: "/app/crm/accounts", tab: "Accounts", purpose: "Each customer company with its people, deals and mail in one place." },
      { path: "/app/crm/tasks", tab: "Tasks", purpose: "The next step on every deal, with who does it and by when." },
      { path: "/app/crm/collab", tab: "Shared work", purpose: "Mail and deals your team handles together, with drafts and approvals." },
      { path: "/app/crm/activity", tab: "Activity", purpose: "Every mail, call and note on your deals, newest first." },
      { path: "/app/crm/reports", tab: "Reports", purpose: "Win rate, deal size and time to close, ready to export." },
      { path: "/app/crm/setup", tab: "Setup", purpose: "Stages, fields and who may see what in your CRM." },
      { path: "/app/crm/settings", tab: "Settings", purpose: "Who sees money, your currency, lost reasons and your work week." },
    ],
  },
  {
    base: "/app/org", section: "Organization Center", name: "Org",
    tabs: [
      { path: "/app/org", tab: "Overview", exact: true, purpose: "Who works here, what they can do, and the proof that this domain is yours." },
      { path: "/app/org/members", tab: "Members", purpose: "Everyone in your company, their role and when they joined. Invite or remove people here." },
      { path: "/app/org/roles", tab: "Roles", purpose: "What each role may do. Give people only the power they need." },
      { path: "/app/org/departments", tab: "Departments", purpose: "Teams inside your company, so mail and work go to the right group." },
      { path: "/app/org/policies", tab: "Policies", purpose: "Company rules, like who may send mail outside. Try a rule before you switch it on." },
      { path: "/app/org/security", tab: "Security", purpose: "Who signed in, from where, and access our staff asked for (only with your yes)." },
      { path: "/app/org/audit", tab: "Audit ledger", purpose: "Every admin action in your company, in a signed record nobody can change, Anexomail staff included." },
      { path: "/app/org/graph", tab: "Org graph", purpose: "A picture of who reports to whom and who works with whom." },
      { path: "/app/org/compliance", tab: "Compliance", purpose: "The evidence an auditor asks for, in one place, ready to download." },
      { path: "/app/org/emoji", tab: "Emoji", purpose: "Your company's own emoji and reactions for mail and chat." },
    ],
  },
  {
    base: "/app/analytics", section: "Analytics", name: "Analytics",
    tabs: [
      { path: "/app/analytics", tab: "Response debt", exact: true, purpose: "Mail still waiting for an answer, and how long it has waited." },
      { path: "/app/analytics/threads", tab: "Thread economics", purpose: "What long conversations cost your team in time." },
      { path: "/app/analytics/deep-work", tab: "Deep work", purpose: "How much quiet time people really get between mail and meetings." },
      { path: "/app/analytics/leaks", tab: "Attention leaks", purpose: "Where mail and meetings break people's focus most." },
      { path: "/app/analytics/promises", tab: "Promise SLA", purpose: "Promises made in mail, and how many were kept on time." },
      { path: "/app/analytics/forecast", tab: "Forecast", purpose: "How busy the coming weeks look, from today's mail and calendar." },
      { path: "/app/analytics/team", tab: "Team", purpose: "How fast each team answers, side by side." },
      { path: "/app/analytics/meeting-cost", tab: "Meeting cost", purpose: "What your meetings cost in time and money, by department." },
    ],
  },
  {
    base: "/app/domains", section: "Domains", name: "Domains",
    tabs: [{ path: "/app/domains", tab: "Domains", purpose: "Your company domains, their five checks, and the addresses on them." }],
  },
  {
    base: "/app/safety", section: "Safety Center", name: "Safety",
    tabs: [{ path: "/app/safety", tab: "Overview", purpose: "Mail we stopped, devices that signed in, and anything that needs a look." }],
  },
];

function clean(pathname: string): string {
  const p = (pathname || "/").split(/[?#]/)[0].replace(/\/+$/, "");
  return p === "" ? "/" : p;
}

/** The frame of one page, or null where no frame is drawn (mailbox, settings, chat, billing, account and every other page). */
export function maxFrameFor(pathname: string): MaxFrame | null {
  const p = clean(pathname);
  for (const f of MAX_FOLDERS) {
    const inFolder = f.base === "/app" ? p === "/app" : p === f.base || p.startsWith(`${f.base}/`);
    if (!inFolder) continue;
    // longest matching tab wins (so /app/org/audit beats /app/org)
    const hit = [...f.tabs]
      .filter((t) => (t.exact ? p === t.path : p === t.path || p.startsWith(`${t.path}/`)))
      .sort((a, b) => b.path.length - a.path.length)[0];
    if (!hit) return null; // a sub page we do not know: no made-up purpose line
    return { section: f.section, name: f.name, tab: hit.tab, purpose: hit.purpose };
  }
  return null;
}

/** His 22:54 word "EK JAGA PE LIKHO SIRF": a short label inside the page that only repeats the folder name, its section or the open tab. */
export function isRepeatOfFrame(text: string, frame: MaxFrame): boolean {
  const t = text.replace(/\s+/g, " ").trim().toLowerCase();
  if (!t) return false;
  // a description that only says the purpose line again (Org overview, his "EK JAGA PE LIKHO" word)
  const why = frame.purpose.toLowerCase().replace(/\.$/, "");
  if (t.length <= why.length + 40 && t.includes(why)) return true;
  if (t.length > 40) return false;
  return [frame.name, frame.section, frame.tab].some((w) => w.toLowerCase() === t);
}

/** His 23:08 word: the greeting takes the person's own first name, read from the account (display name, then name, then the
 * part of the address before the first dot), never a guessed or fixed name. */
export function greetingFirstName(displayName?: string | null, name?: string | null, email?: string | null): string {
  const pick = (v?: string | null) => (v ?? "").trim().split(/\s+/)[0] ?? "";
  const n = pick(displayName) || pick(name);
  if (n) return n;
  const local = (email ?? "").split("@")[0].split(/[._+-]/)[0] ?? "";
  return local ? local.charAt(0).toUpperCase() + local.slice(1).toLowerCase() : "";
}
