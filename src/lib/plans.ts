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

export type BillingCycle = "monthly" | "yearly";

export type AnnualRule = "one-month-free" | "two-months-free";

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
 * current-plan line on the Billing page all read it from here. Business Premium and Business Max are NOT listed:
 * their cards come later and their starred numbers stay non-public until Hetzner confirms them in writing.
 */
export const PLAN_TRANSFER_POOL: Record<string, string> = {
  basic: "250GB",
  pro: "1TB",
  business: "3TB",
  business_pro: "28.5TB",
};

/** The one card line for a package's pool, or null when the package has no public pool number yet. */
export function transferPoolLine(plan: string | null | undefined): string | null {
  const v = plan ? PLAN_TRANSFER_POOL[plan] : undefined;
  return v ? `${v} monthly transfer for the whole company` : null;
}

export const ANNUAL_NOTE: Record<AnnualRule, string> = {
  "one-month-free": "Get 1 month free",
  "two-months-free": "Get 2 months free",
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

export const WORKSPACE_PLANS: PricedPlan[] = [
  {
    id: "basic",
    name: "Basic",
    monthly: 40,
    yearly: 440,
    unit: "/ month",
    tagline: "Small teams that want a professional company inbox.",
    annual: "one-month-free",
    userCap: "Up to 5 users · flat price for the whole company, no per-user fees",
    features: [
      "Up to 5 users — no per-user fees",
      "Every app below is included — no charges for any app, nothing extra to buy",
      "Bring your own company domain (1 domain)",
      "5 mailboxes, 15GB shared storage",
      transferPoolLine("basic") as string,
      "Free aliases — no extra seat",
      "Email attachments up to 25MB, undo send (30s)",
      "Calendar with Find-a-time and 1 public booking link",
      "Contacts and thread ownership",
      "Cmd+K workspace search",
      "Passkey sign-in and 2 trusted devices",
      "One-click data export",
      "Human support — 72h response",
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
      "Availability, focus time and meeting cost",
      "Overlap Matrix for team time zones",
      "3 public booking links",
      "Email attachments up to 35MB",
      "4 trusted devices",
      "Human support — 48h response",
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
    userCap: "Up to 60 users · flat price for the whole company, no per-user fees",
    features: [
      "Everything in Basic + Pro",
      "Up to 60 users — no per-user fees",
      "1.5TB shared storage for the whole company",
      "Email attachments up to 45MB",
      transferPoolLine("business") as string,
      "Roles & departments",
      "Policies & audit ledger",
      "One-click access revocation",
      "One-click data export",
      "Native integrations",
      "ANEXOChat included",
      "50GB transfer per user / month",
      "500MB max file sending",
      "File evidence chain — Selected → Verified → Available",
      "Device Safety Vault — sealed, non-biometric device identity",
      "Device trust list with one-click revoke",
      "Report a message, person, file or conversation",
      "Delete for me · delete for everyone — still works after 48 hours",
      "Edit a sent message with an honest edit marker",
      "Reply quoting, forwarding, starring and pinned messages",
      "Voice notes, photos, video and documents in chat",
      "Relay video calls with screen share (ANEXOVideoCall) — coming with ANEXOChat",
      "One person, one account — sealed device identity, no biometrics",
      "72-hour export window if an account is ever blocked",
      "Message → Task · Promise · Decision (deterministic, no AI)",
      "Work chain: owner · deadline · completion evidence",
      "200 open work objects",
      "Promise recovery — remind, move a deadline with a written reason",
      "Conversation → outcome timeline — what was said beside what actually resulted",
      "Mark a message Important (marking and unmarking both stay on record)",
      "Matter health — on track · waiting · blocked · completed, with owner and next date",
      "Every health state shows its reason and the record it came from",
      "Message provenance — sender, workspace, exact UTC time, delivery confirmation",
      "Integrity Verified — the message still matches its sealed copy",
      "Original promise date never overwritten (append-only ledger)",
      "Self-hosted malware & file-type scanning (no external service)",
      "File business context card — uploader · conversation · related work · related email",
      "Deterministic document version diff (no AI) with the message that sent each version",
      "Duplicate-by-hash detection across the workspace — pooled storage saved",
      "Stale-file warning when a decision moved past the file version, with evidence",
      "Call business record — who started, who joined, who never joined (ms UTC) — coming with ANEXOChat",
      "Real call duration from join/leave events — never estimated — coming with ANEXOChat",
      "In-call file sharing on the same evidence chain (no “Delivered” wording) — coming with ANEXOChat",
      "Call → Task · Promise · Decision with call provenance — coming with ANEXOChat",
      "Relay honesty badge — direct or our own relay, and the moment it switched — coming with ANEXOChat",
      "Group calls up to 8 participants — coming with ANEXOChat",
      "QUIC call setup — invite and answer travel on our own engine, not a queue — coming with ANEXOChat",
      "Pre-warmed network path before you press call (measured, never claimed) — coming with ANEXOChat",
      "Our own ringtone and ringback — no third-party sound service — coming with ANEXOChat",
      "Calm Mode ring — silent visual pulse instead of sound — coming with ANEXOChat",
      "45-second ring window recorded as “no answer”, never as “missed” — coming with ANEXOChat",
      "Answered · declined · no answer — the ring result is on record — coming with ANEXOChat",
      "Audio-first survival — video pauses, the voice and the call stay up — coming with ANEXOChat",
      "AV1 → VP9 → H.264 → VP8 codec ladder with three simulcast layers — coming with ANEXOChat",
      "Opus voice protection with in-band FEC and DTX — coming with ANEXOChat",
      "Live media-path badge — Direct P2P or TURN relay — coming with ANEXOChat",
      "Every connection step timed: signal · answer · media · first frame — coming with ANEXOChat",
      "Business workspace identity",
      "Team collaboration tools",
      "Human support — 24h response",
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
    badge: "Most complete",
    userCap: "Up to 570 users · flat price for the whole company, no per-user fees",
    features: [
      "Everything in Basic + Pro + Business",
      "Up to 570 users — no per-user fees",
      "ANEXOChat Business Pro",
      "10TB shared storage for the whole company",
      "Email attachments up to 60MB",
      transferPoolLine("business_pro") as string,
      "1.5GB max file / video sending in chat, 150GB transfer per user / month",
      "Resumable file transfer (Rust engine)",
      "File evidence chain with download proof",
      "Self-hosted content safety — nothing leaves our infrastructure",
      "Archive-bomb & disguised-file protection",
      "Device Trust & cryptographic vault",
      "Safety review queue — new → under review → action → resolved — coming with ANEXOChat",
      "Sealed report evidence: opening it is logged with a reason — coming with ANEXOChat",
      "Enforcement history & device ban list — coming with ANEXOChat",
      "Company-wide delete for everyone (no time limit) with audit record",
      "Suspicious-device detection: 3+ accounts or 3 signups in 24h — coming with ANEXOChat",
      "Final-warning ladder before any account block — coming with ANEXOChat",
      "8K-capable Relay video calls with simulcast & call telemetry — coming with ANEXOChat",
      "Work dependencies — nothing closes out of order",
      "Completion refuses to happen without evidence",
      "5,000 open work objects",
      "Promise handover — reassign an owner with a logged reason",
      "Downstream impact recorded on every slipping promise",
      "Tamper-evident conversation record — whole-chain integrity audit",
      "Commitment collision prevention — warns only on links your team recorded",
      "Collision actions (move the date · hand over · unlink · dismiss) need a written reason",
      "Append-only collision ledger — every warning and decision stays readable",
      "Device block appeals — one device only, never your network",
      "Relationship graph — file ↔ person ↔ company ↔ decision (recorded links only)",
      "2,000-line document version diffs",
      "Group calls up to 40 participants — coming with ANEXOChat",
      "QUIC call setup on our Rust engine — one round trip, no polling queue — coming with ANEXOChat",
      "Pre-warmed network path with relay readiness shown honestly — coming with ANEXOChat",
      "Our own ringtone and ringback — nothing leaves our infrastructure — coming with ANEXOChat",
      "Calm Mode ring — silent pulse, never a hidden sound — coming with ANEXOChat",
      "60-second ring window, recorded as “no answer” with the exact millisecond — coming with ANEXOChat",
      "Audio-first survival with the written reason video was paused — coming with ANEXOChat",
      "Group calls run on our own media engine — a relay is never called an engine — coming with ANEXOChat",
      "Three quality layers per participant (AV1 · VP9 · H.264 · VP8 order) — coming with ANEXOChat",
      "Opus in-band FEC + DTX with 60–80ms playout tuning — coming with ANEXOChat",
      "Live Direct P2P / TURN relay badge from browser call readings — coming with ANEXOChat",
      "Connect report p50 · p95 · p99 across every company call — coming with ANEXOChat",
      "Full join truth ledger — invited · ringing · joined · rejoined · left — coming with ANEXOChat",
      "Every transport switch recorded — direct, our relay, and why — coming with ANEXOChat",
      "Audit Ledger & message provenance",
      "Conversation → Task engine",
      "Promise tracking",
      "Decision ledger — coming with ANEXOChat",
      "Conversation health & timeline",
      "Permanent business search",
      "Email ↔ Chat bridge — coming with ANEXOChat",
      "Export & no lock-in guarantee",
      "Priority human support — 12h response",
    ],
  },
];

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
