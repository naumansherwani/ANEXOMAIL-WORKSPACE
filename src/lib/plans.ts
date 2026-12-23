/**
 * ANEXOMAIL — Pricing truth (FOUNDER LOCKED).
 *
 * Ek hi jagah: workspace plans, AI plans, annual discount math.
 * Frontend sirf display karta hai; charge Polar + Supabase se hota hai.
 *
 * Annual rules (locked):
 *  - Basic / Pro          → 1 month free             → monthly * 11
 *  - Business / Business Pro → 2 months free (16.67%) → monthly * 10
 *  - All AI plans         → 2 months free (16.67%)   → monthly * 10
 */

import {
  BASIC_CALENDAR_HEADING,
  BASIC_CALENDAR_LINES,
  BUSINESS_CALENDAR_LINES,
  BUSINESS_PRO_CALENDAR_LINES,
  PRO_CALENDAR_LINES,
  TOP_CALENDAR_LINES,
  planHeading,
} from "@/lib/calendar-plan-pure";
import { soonHeading, soonLine } from "@/lib/coming-soon-pure";

export type BillingCycle = "monthly" | "yearly";

export type AnnualRule = "one-month-free" | "two-months-free" | "three-months-free";

export type PricedPlan = {
  id: string;
  name: string;
  /** Monthly list price in £. */
  monthly: number;
  /** Billing unit shown next to the price. */
  unit: string;
  tagline: string;
  annual: AnnualRule;
  /** Founder-locked yearly charge in £. */
  yearly: number;
  features: string[];
  /** Rule 55: flat-per-month plans ka user cap, price ke neeche saaf dikhta hai. */
  userCap?: string;
  /** Explicit "not included" lines. */
  excludes?: string[];
  badge?: string;
};

/**
 * MONTHLY TRANSFER POOL = his package table (13 Dec 2026, "table is the source of truth"; SQL package_fact.pool_gb):
 * the whole company's outbound data in a month. ONE place: the plan cards (landing page and Billing page) and the
 * current-plan line on the Billing page all read it from here. Business Premium and Business Max are listed too
 * (his 14 Dec 01:02 word: show every number of his table on their cards).
 */
export const PLAN_TRANSFER_POOL: Record<string, string> = {
  basic: "250GB",
  pro: "1TB",
  business: "3TB",
  business_pro: "28.5TB",
  business_premium: "350TB",
  business_max: "500TB",
};

/** The one card line for a package's pool, or null when the package has no public pool number yet. */
/** S5 TWO-ID (his 15 Dec 2026 word, both lines): the cards of the Business packages say that the team may sign in with the company address too.
 *  Basic and Pro keep name@anexomail.com only, so their cards do not carry these lines. Enforced in SQL E242 (sign_in_name_business242). */
export const COMPANY_SIGNIN_LINES: readonly string[] = [
  "Sign in with your company address too, once your domain is verified",
  "Your team signs in with name@yourcompany.com or name@anexomail.com — same account",
];
export const COMPANY_SIGNIN_PLANS: readonly string[] = ["business", "business_pro", "business_premium", "business_max"];

export function transferPoolLine(plan: string | null | undefined): string | null {
  const v = plan ? PLAN_TRANSFER_POOL[plan] : undefined;
  return v ? `${v} monthly transfer for the whole company` : null;
}

export const ANNUAL_NOTE: Record<AnnualRule, string> = {
  "one-month-free": "Get 1 month free",
  "two-months-free": "Get 2 months free",
  "three-months-free": "Get 3 months free",
};

/** Yearly total for a plan, rounded to the penny. */
export function yearlyTotal(plan: Pick<PricedPlan, "yearly">): number {
  return plan.yearly;
}

/** Effective per-month price when paid yearly. */
export function yearlyPerMonth(plan: Pick<PricedPlan, "yearly">): number {
  return Math.round((plan.yearly / 12) * 100) / 100;
}

/** How much a year of yearly billing saves against 12 monthly payments. */
export function yearlySaving(plan: Pick<PricedPlan, "monthly" | "yearly">): number {
  return Math.round((plan.monthly * 12 - plan.yearly) * 100) / 100;
}

export function discountPercent(rule: AnnualRule): string {
  return rule === "two-months-free" ? "16.67%" : "8.33%";
}

export const money = (n: number) =>
  `£${n.toLocaleString("en-GB", { maximumFractionDigits: n % 1 === 0 ? 0 : 2 })}`;

/** Price + suffix for a card, for the selected cycle. Yearly shows the REAL
 *  yearly total big — monthly number kabhi repeat nahi hota. */
export function priceFor(plan: PricedPlan, cycle: BillingCycle) {
  if (cycle === "monthly")
    return { big: money(plan.monthly), suffix: plan.unit, note: null as string | null };
  return {
    big: money(plan.yearly),
    suffix: plan.unit.replace(/month/i, "year"),
    note: `${ANNUAL_NOTE[plan.annual]} · ${money(plan.monthly)}${plan.unit} billed monthly`,
  };
}

/* ── Workspace plans (anexomail.com — no AI) ─────────────────────────── */

/** Calendar counts by package (his 17 Dec 2026 01:33 word, table APPROVED: Business 20 links and 10 rooms, Business Pro 50 and 50,
 *  unlimited only on Business Premium and Business Max). Enforced in SQL E248; the card says the same number. */
export const CALENDAR_COUNT_LINES: Record<"business" | "business_pro" | "business_premium" | "business_max", string> = {
  business: "20 public booking links and up to 10 meeting rooms",
  business_pro: "50 public booking links and up to 50 meeting rooms",
  business_premium: "Unlimited public booking links and meeting rooms",
  business_max: "Unlimited public booking links and meeting rooms",
};

export const WORKSPACE_PLANS: PricedPlan[] = [
  {
    id: "basic",
    name: "Basic",
    monthly: 40,
    yearly: 440,
    unit: "/ month",
    tagline: "Small teams that want a professional company inbox.",
    annual: "one-month-free",
    badge: "Up to 5 people",
    userCap: "Up to 5 users · flat price for the whole company, no per-user fees",
    features: [
      "Up to 5 users — no per-user fees",
      "Every app below is included — no charges for any app, nothing extra to buy",
      "Bring your own company domain (1 domain)",
      "5 mailboxes, 15GB shared storage",
      transferPoolLine("basic") as string,
      "Free aliases — no extra seat",
      "Email attachments up to 25MB, undo send (30s)",
      "Every attachment is checked for viruses before it is stored",
      "Contacts and thread ownership",
      "Cmd+K workspace search",
      "Passkey sign-in and 2 trusted devices",
      "One-click data export",
      "Human support — 72h response",
      // his 16 Dec 2026 07:29 word: a Calendar heading on the Basic card, then what the calendar holds as bullet points
      planHeading(BASIC_CALENDAR_HEADING),
      ...BASIC_CALENDAR_LINES,
    ],
  },
  {
    id: "pro",
    name: "Pro",
    monthly: 105,
    yearly: 1155,
    unit: "/ month",
    tagline: "Teams answering customers every day.",
    annual: "one-month-free",
    badge: "Up to 20 people",
    userCap: "Up to 20 users · flat price for the whole company, no per-user fees",
    features: [
      "Everything in Basic",
      "Up to 20 users — no per-user fees",
      "Every app below is included — no charges for any app, nothing extra to buy",
      "3 company domains",
      "20 mailboxes, 300GB shared storage",
      transferPoolLine("pro") as string,
      "Shared inbox with collision guard",
      "Snooze & schedule send",
      "Email templates",
      "Boards & notes",
      "Tasks & thread analytics",
      "CRM: accounts, leads and pipeline",
      "CRM setup: your own pipeline stages, 5 custom fields, duplicate merge",
      "Web form that turns visitors into leads",
      "Pre-send scan, follow-up reminders and snippets",
      "Email attachments up to 35MB",
      "Every attachment is checked for viruses before it is stored",
      "4 trusted devices",
      "Human support — 48h response",
      // his 17 Dec 2026 02:34 word: every card carries its own Calendar section
      planHeading(BASIC_CALENDAR_HEADING),
      PRO_CALENDAR_LINES[0] as string,
      "2 public booking links",
      ...PRO_CALENDAR_LINES.slice(1),
    ],
  },
  {
    id: "business",
    name: "Business",
    monthly: 360,
    yearly: 3600,
    unit: "/ month",
    tagline: "For growing companies that need governance over their email, not just storage.",
    annual: "two-months-free",
    badge: "Up to 60 people",
    userCap: "Up to 60 users · flat price for the whole company, no per-user fees",
    features: [
      "Everything in Basic + Pro",
      "Up to 60 users — no per-user fees",
      "1.5TB shared storage for the whole company",
      "Email attachments up to 45MB",
      "Every attachment is checked for viruses before it is stored",
      "Large files are sent in parts and carry on if the connection drops",
      transferPoolLine("business") as string,
      ...COMPANY_SIGNIN_LINES,
      "Roles & departments",
      "Policies & audit ledger",
      "One-click access revocation",
      "One-click data export",
      "Native integrations",
      "Promise reminders — move a deadline only with a written reason",
      "Up to 200 open tasks, promises and decisions",
      "Every file checked for viruses on our own servers",
      "Trusted devices with one-click remove",
      "Human support — 24h response",
      planHeading(BASIC_CALENDAR_HEADING),
      BUSINESS_CALENDAR_LINES[0] as string,
      CALENDAR_COUNT_LINES.business,
      ...BUSINESS_CALENDAR_LINES.slice(1),
      "Priority Support included — resolved@anexomail.com",
      // ANEXOChat is parked until after the awam launch (his 21 Dec 2026 22:42 word): every word kept, shown as Coming soon
      soonHeading("ANEXOChat"),
      soonLine("ANEXOChat included — company chat for your whole team"),
      soonLine("Send files up to 500MB in chat"),
      soonLine("Voice notes, photos, video and documents in chat"),
      soonLine("Reply, forward, edit, star and pin messages"),
      soonLine("Delete for me or for everyone"),
      soonLine("Report a message, person, file or conversation"),
      soonLine("Turn a message into a task, promise or decision"),
      soonLine("Video calls with screen share, up to 8 people"),
    ],
  },
  {
    id: "business_pro",
    name: "Business Pro",
    monthly: 2850,
    yearly: 28500,
    unit: "/ month",
    tagline: "The complete company communication stack — one price for the whole company, not per user.",
    annual: "two-months-free",
    badge: "Up to 570 people",
    userCap: "Up to 570 users · flat price for the whole company, no per-user fees",
    features: [
      "Everything in Basic + Pro + Business",
      "Up to 570 users — no per-user fees",
      "10TB shared storage for the whole company",
      "Email attachments up to 60MB",
      "Every attachment is checked for viruses before it is stored",
      "Large files are sent in parts and carry on if the connection drops",
      transferPoolLine("business_pro") as string,
      ...COMPANY_SIGNIN_LINES,
      "Work dependencies — nothing closes out of order",
      "A task closes only with proof it was done",
      "Hand over a promise to a new owner with a written reason",
      "Warning when two commitments clash",
      "Up to 5,000 open tasks, promises and decisions",
      "Device block appeals",
      "Export anytime — no lock-in",
      "Priority human support — 12h response",
      planHeading(BASIC_CALENDAR_HEADING),
      ...BUSINESS_PRO_CALENDAR_LINES,
      CALENDAR_COUNT_LINES.business_pro,
      "Priority Support included — resolved@anexomail.com",
      // ANEXOChat is parked until after the awam launch (his 21 Dec 2026 22:42 word): every word kept, shown as Coming soon
      soonHeading("ANEXOChat"),
      soonLine("ANEXOChat included — company chat for your whole company"),
      soonLine("Send files and videos up to 1.5GB in chat"),
      soonLine("Large uploads carry on after a dropped connection"),
      soonLine("Company-wide delete for everyone, with an audit record"),
      soonLine("Tamper-evident conversation record"),
      soonLine("Safety review of reports"),
      soonLine("8K video calls, up to 40 people"),
      soonLine("Email and chat in one thread"),
    ],
  },
];

/**
 * BUSINESS PREMIUM and BUSINESS MAX cards (his 14 Dec 2026 00:43 and 01:02 words). Every number comes from his
 * table in SQL (package_fact + package_seat_cap, E201): price, users, own-domain mailboxes, shared storage,
 * attachment, ANEXOChat file and the monthly transfer pool, ALL shown (his 01:02 word: show them, he manages the
 * capacity). The pool's alert and slow-down rules are NOT written on a card (his word). The button is the SAME
 * checkout button as every other card; the Polar products of these two plans are connected in P8 (until then
 * the checkout answers with an error, his word: let it).
 * Yearly = monthly x (12 - free months), his G5: Premium 2 months free, Max 3 months free.
 */
export const CONTRACT_PLANS: PricedPlan[] = [
  {
    id: "business_premium",
    name: "Business Premium",
    monthly: 21000,
    yearly: 210000,
    unit: "/ month",
    tagline: "For large companies — mailboxes on your own domain, one price for the whole company.",
    annual: "two-months-free",
    badge: "Up to 7,000 people",
    userCap: "Up to 7,000 users · flat price for the whole company, no per-user fees",
    features: [
      "Everything in Basic + Pro + Business + Business Pro",
      "Up to 7,000 users — no per-user fees",
      "Mailboxes on your company's own domain",
      "70TB shared storage for the whole company",
      "Email attachments up to 100MB",
      "Every attachment is checked for viruses before it is stored",
      "Large files are sent in parts and carry on if the connection drops",
      transferPoolLine("business_premium") as string,
      // Rule B (his 22 Dec 2026 19:40 word): the mail key record of SQL E260 and E261, the Premium policy (2 minutes)
      "Post-quantum mail keys for your mailboxes, with a key record you can check on your own device",
      "A revoked mail key stops being handed out within 2 minutes",
      "Every mail key you upload has both of its own signatures checked before it is accepted",
      ...COMPANY_SIGNIN_LINES,
      "Priority human support — 12h response",
      planHeading(BASIC_CALENDAR_HEADING),
      TOP_CALENDAR_LINES[0] as string,
      CALENDAR_COUNT_LINES.business_premium,
      ...TOP_CALENDAR_LINES.slice(1),
      "Priority Support included — resolved@anexomail.com",
      soonHeading("ANEXOChat"),
      soonLine("ANEXOChat included — send files and videos up to 4GB in chat"),
    ],
  },
  {
    id: "business_max",
    name: "Business Max",
    monthly: 125000,
    yearly: 1125000,
    unit: "/ month",
    tagline: "The whole Anexomail workspace for your company, with unlimited users.",
    annual: "three-months-free",
    badge: "Unlimited users",
    userCap: "Unlimited users · flat price for the whole company, no per-user fees",
    features: [
      "Everything in Basic + Pro + Business + Business Pro + Business Premium",
      "Unlimited users — no per-user fees",
      "Mailboxes on your company's own domain",
      "250TB shared storage for the whole company",
      "Email attachments up to 250MB",
      "Every attachment is checked for viruses before it is stored",
      "Large files are sent in parts and carry on if the connection drops",
      // His 23 Dec 2026 05:36 word: the Max compose that is in code and was pressed live on 23 Dec 2026
      "Write mail in its own window: move it, resize it, make it full screen",
      "Formatting, send-later choices and a 30 second undo",
      "Warnings for outside and look-alike addresses before you send",
      "Your company footer added to every mail by the server",
      transferPoolLine("business_max") as string,
      // Rule B (his 22 Dec 2026 19:40 word): the mail key record of SQL E260 and E261, the Max policy (30 seconds)
      "Post-quantum mail keys for your mailboxes, with a key record you can check on your own device",
      "A revoked mail key stops being handed out within 30 seconds",
      "Every mail key you upload has both of its own signatures checked before it is accepted",
      ...COMPANY_SIGNIN_LINES,
      "Priority human support — 12h response",
      planHeading(BASIC_CALENDAR_HEADING),
      TOP_CALENDAR_LINES[0] as string,
      CALENDAR_COUNT_LINES.business_max,
      ...TOP_CALENDAR_LINES.slice(1),
      "Priority Support included — resolved@anexomail.com",
      soonHeading("ANEXOChat"),
      soonLine("ANEXOChat included — send files and videos up to 10GB in chat"),
    ],
  },
];

/** Every plan card the public sees, in order: the four online plans, then the two contract plans. */
export const ALL_PLAN_CARDS: PricedPlan[] = [...WORKSPACE_PLANS, ...CONTRACT_PLANS];

/* ── AI plans (ai.anexomail.com only) ────────────────────────────────── */

export type AiPricedPlan = PricedPlan & { credits: number };

export const AI_PRICED_PLANS: AiPricedPlan[] = [
  {
    id: "ai_pro",
    name: "AI Pro",
    monthly: 400,
    yearly: 4000,
    credits: 1200,
    unit: "/ month",
    tagline: "Individual professionals who need AI assistance.",
    annual: "two-months-free",
    features: [
      "All Business platform features included",
      "1,200 AI credits / month",
      "Leo chat assistant",
      "Ask, Explain, Summarize",
      "Draft, Translate, Find",
      "Document understanding — PDF, DOCX, XLSX, PPTX",
      "Grammar & rewrite",
      "Smart reply suggestions",
      "Conversation summary",
      "Citation-only answers",
      "Pre-flight credit estimate",
      "Receipt for every AI action",
      "AI top-up recharge available",
      "ANEXOChat included",
      "File evidence chain — Selected → Verified → Available",
      "Self-hosted file safety (no external moderation service)",
      "Device Safety Vault + trust list with one-click revoke",
      "Report a message, person, file or conversation",
      "Message → Task · Promise · Decision with evidence chain",
      "Promise recovery — remind + deadline change with written reason",
      "Conversation → outcome timeline with matter health and owner",
      "Message provenance with delivery confirmation and Integrity Verified",
      "Delete for me · delete for everyone — still works after 48 hours",
      "Relay video calls with screen share",
      "One person, one account — sealed device identity, no biometrics",
      "72-hour export window if an account is ever blocked",
      "File business context card + duplicate-by-hash + stale-file warning",
      "Deterministic document version diff (no AI)",
      "Call business record with join truth and real duration (group up to 8)",
      "Call → Task · Promise · Decision with call provenance",
      // PHASE 31A — NEW ADDED (lightspeed calling)
      "QUIC call setup on our own engine — invite and answer in one trip",
      "Pre-warmed network path before the call button",
      "Our own ringtone and ringback, with silent Calm Mode ring",
      "45-second ring window recorded as “no answer”, never “missed”",
      "Audio-first survival — the voice and the call stay up",
      "AV1 → VP9 → H.264 → VP8 codec ladder with three simulcast layers",
      "Opus in-band FEC + DTX and live P2P / TURN path badge",
    ],
  },
  {
    id: "ai_business",
    name: "AI Business",
    monthly: 1500,
    yearly: 15000,
    credits: 5000,
    unit: "/ month",
    tagline: "Business teams that need AI-powered workflow.",
    annual: "two-months-free",
    features: [
      "Everything in AI Pro",
      "Business platform + ANEXOChat included",
      "5,000 AI credits / month",
      "AI workflow builder",
      "Task extraction from conversations",
      "Promise intelligence",
      "Promise handover with logged reason + downstream impact",
      "Decision extraction",
      "Meeting extraction — decisions, tasks, owners, deadlines",
      "Work intelligence",
      "AI Studio — build structured AI operations",
      "AI business search in natural language",
      "Work dependencies + evidence-locked completion",
      "5,000 open work objects",
      "1.5GB max file sending + resumable transfer (Rust engine)",
      "Suspicious-device detection with final-warning ladder",
      "Commitment collision prevention on recorded dependencies",
      "Tamper-evident conversation record — whole-chain integrity audit",
      "Relationship graph — file ↔ person ↔ company ↔ decision (recorded links only)",
      "Group calls up to 40 participants with full join truth ledger",
      // PHASE 31A — NEW ADDED (lightspeed calling)
      "Group calls on our own media engine with three quality layers each — coming with ANEXOChat",
      "60-second ring window with millisecond ring result on record",
      "Audio-first survival with the written reason for every pause",
      "AV1-first codec ladder, three simulcast layers and Opus FEC/DTX",
      "Live Direct P2P / TURN relay path badge from real call readings",
      "AI top-up recharge available",
    ],
  },
  {
    id: "ai_executive",
    name: "AI Executive",
    monthly: 4000,
    yearly: 40000,
    credits: 10000,
    unit: "/ month",
    tagline: "Companies that want the full AI + platform bundle.",
    annual: "two-months-free",
    badge: "Full bundle",
    features: [
      "Everything in AI Business",
      "Business Pro platform — unlimited users + 1TB + ANEXOChat",
      "Full file safety review queue + enforcement history",
      "Safety review queue with logged evidence reveal",
      "Device ban list + enforcement history",
      "8K-capable Relay video calls with simulcast & telemetry",
      "Company-wide delete for everyone (no time limit) with audit record",
      "20,000 open work objects",
      "Full promise recovery ledger + device block appeal review",
      "Full commitment collision prevention with append-only decision ledger",
      "Whole-conversation tamper-evident provenance audit",
      "10,000 AI credits / month",
      "AI Executive Briefing — daily business communication summary",
      "AI personal work assistant",
      "AI file comparison",
      "AI email composer",
      'AI inbox intelligence — "What needs my attention today?"',
      "AI automation preparation",
      "AI attention brief",
      "AI risk detection",
      "AI conversation prioritization",
      "Group calls up to 60 participants with full call business record",
      // PHASE 31A — NEW ADDED (lightspeed calling)
      "Company connect report — p50 · p95 · p99 setup times from real calls",
      "Every connection step timed: pre-warm · signal · answer · media · first frame",
      "Full ring ledger across the company — answered · declined · no answer",
      "Rust SFU media forwarding for group calls up to 60 participants",
      "AV1-first three-layer simulcast + Opus FEC/DTX + relay truth",
      "Company-wide relationship graph + 5,000-line document diffs",
      "Priority model routing & higher context limits",
      "AI top-up recharge available",
    ],
  },
];

/**
 * E230 (12 Dec 2026, his word: Business Max, Premium or any package must see its OWN real data): the name on the plan card.
 * A package of the public list keeps its list name; any other package (Business Premium, Business Max, every package the
 * door E230 adds) shows the name the SERVER reads from the chart, never another package's name and never "No active plan".
 */
export function planNameFor(plan: string | null | undefined, serverName: string | null | undefined, listName: string): string {
  if (!plan) return listName;
  const known = WORKSPACE_PLANS.find((p) => p.id === plan)?.name;
  if (known) return known;
  return serverName && serverName.trim() ? serverName.trim() : listName;
}
