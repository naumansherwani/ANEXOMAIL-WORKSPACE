/**
 * Package rail — locked cards in `src/lib/plans.ts` (DO NOT import or change
 * prices / copy). Basic £40 · Pro £105 · Business £360 · Business Pro £2850 (flat per company, Rule 51).
 *
 * Two account kinds (onboarding first): Personal | Business.
 * Inside each: Basic / Pro / Premium. Premium = Business Pro card.
 * Rule (founder 11 Sep 2026): Personal Pro = Business Pro **power**,
 * presentation alag (no Org / company centre). LEO zero on anexomail.com.
 */

export type WorkspacePlanId = "basic" | "pro" | "business" | "business_pro" | "business_premium" | "business_max";

export type AccountKind = "personal" | "business";

export type SurfaceHosts = {
  publicMailHost: boolean;
  aiHost: boolean;
  founderHost: boolean;
};

export type SurfaceOpts = SurfaceHosts & {
  /** Polar / entitlement billed plan (Basic · Pro · Business · Business Pro). */
  plan: WorkspacePlanId;
  /** Personal | Business — NOT a Polar product. Session/backend. */
  kind?: AccountKind;
  founder: boolean;
};

export type SurfaceDenial = {
  title: string;
  body: string;
};

export function normalizeWorkspacePlan(plan: string | null | undefined): WorkspacePlanId {
  const p = String(plan || "basic")
    .trim()
    .toLowerCase()
    .replace(/[\s-]+/g, "_");
  if (p === "business_max" || p === "businessmax") return "business_max";
  // PREM-1 (his 17 Dec 2026 02:34 word: the Business Premium test account showed the Basic features, would a real user see it too, fix it): the name
  // business_premium was missing here, so every Premium account (test AND real) fell to "basic" (Basic name, Basic rail, Basic locks). Now it is its own plan.
  if (p === "business_premium" || p === "businesspremium") return "business_premium";
  if (p === "business_pro" || p === "businesspro") return "business_pro";
  if (p === "business") return "business";
  if (p === "pro") return "pro";
  return "basic";
}

/**
 * PM-LOOK-2 (his 17 Dec 2026 04:28 word): a screen never prints a raw plan id (business_premium) to a customer.
 * Known plan ids answer their own name; anything else answers null so the screen shows nothing rather than code.
 */
export function planDisplayName(plan: string | null | undefined): string | null {
  const p = String(plan ?? "").trim().toLowerCase();
  if (!p) return null;
  const names: Record<string, string> = {
    basic: "Basic",
    pro: "Pro",
    business: "Business",
    business_pro: "Business Pro",
    business_premium: "Business Premium",
    business_max: "Business Max",
  };
  return names[p] ?? null;
}

/** Display name. AI grant apna naam rakhta hai — Raana = AI Executive, Business Pro nahi. */
export function packageCopyName(
  plan: WorkspacePlanId,
  kind?: AccountKind | null,
  aiPlan?: string | null,
): string {
  const ai = String(aiPlan || "")
    .trim()
    .toLowerCase();
  if (ai === "ai_executive") return "AI Executive";
  if (ai === "ai_business") return "AI Business";
  if (ai === "ai_pro" || ai === "ai") return "AI Pro";
  const k = kind ?? resolveAccountKind(null, plan);
  // Personal packages are retired (2 Nov 2026): every account, whatever its workspace kind, shows the Business-ladder name.
  void k;
  if (plan === "business_max") return "Business Max";
  if (plan === "business_premium") return "Business Premium";
  if (plan === "business_pro") return "Business Pro";
  if (plan === "business") return "Business";
  if (plan === "pro") return "Pro";
  return "Basic";
}

export function hasAiPlan(aiPlan: string | null | undefined): boolean {
  const p = String(aiPlan || "")
    .trim()
    .toLowerCase();
  return Boolean(p) && p !== "none" && (p.startsWith("ai_") || p === "ai" || p === "ai_executive");
}

function planRank(plan: WorkspacePlanId): number {
  if (plan === "business_max") return 6;
  if (plan === "business_premium") return 5;
  if (plan === "business_pro") return 4;
  if (plan === "business") return 3;
  if (plan === "pro") return 2;
  return 1;
}

/** Workspace plan after applying the AI grant's included platform. */
export function platformPlan(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined,
): WorkspacePlanId {
  const workspace = normalizeWorkspacePlan(workspacePlan);
  const ai = String(aiPlan || "")
    .trim()
    .toLowerCase();
  let included: WorkspacePlanId = "basic";
  if (ai === "ai_executive") included = "business_pro";
  else if (ai === "ai_business" || ai === "ai_pro" || ai === "ai") included = "business";
  return planRank(included) > planRank(workspace) ? included : workspace;
}

/**
 * Personal | Business — from session, else slug, else plan:
 * basic/pro → personal (Masood Pro buyer). business / business_pro → company.
 */
export function resolveAccountKind(
  kind: string | null | undefined,
  workspacePlan: string | null | undefined,
  orgSlug?: string | null,
): AccountKind {
  const k = String(kind || "")
    .trim()
    .toLowerCase();
  if (k === "personal" || k === "business") return k;
  if (String(orgSlug || "").toLowerCase().startsWith("personal-")) return "personal";
  // BL-AWAM-BPS-23 (16 Dec 2026): personal packages are retired (his 2 Nov word); Basic and Pro follow the Business way (his 16 Dec
  // word). Nothing stored = a company account on every plan. The old guess "basic / pro = personal" hid the Domains page from new
  // Basic and Pro buyers and gave an unstamped Pro account Business Pro power. Stored personal keeps its old path above.
  void workspacePlan;
  return "business";
}

/** Personal Pro / Premium = Business Pro feature rank. Org still needs kind=business. */
export function featurePlan(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: AccountKind | string | null | undefined = null,
): WorkspacePlanId {
  const base = platformPlan(workspacePlan, aiPlan);
  const k = resolveAccountKind(kind, workspacePlan);
  if (k === "personal" && base !== "basic") return "business_pro";
  return base;
}

export function surfaceFromSession(
  user?: {
    workspace_plan?: string | null;
    ai_plan?: string | null;
    account_kind?: string | null;
    personal_plan_name?: string | null;
    /** E20 (13 Oct 2026): true sirf jab koi REAL plan mila (family/trial_subscribe). */
    has_chosen_plan?: boolean | null;
  } | null,
  orgSlug?: string | null,
): { billed: WorkspacePlanId; kind: AccountKind; power: WorkspacePlanId; copyName: string } {
  const billed = platformPlan(user?.workspace_plan, user?.ai_plan);
  const kind = resolveAccountKind(user?.account_kind, user?.workspace_plan, orgSlug);
  const power = featurePlan(user?.workspace_plan, user?.ai_plan, kind);
  const fromSql =
    kind === "personal" && !hasAiPlan(user?.ai_plan) ? String(user?.personal_plan_name || "").trim() : "";
  // E20: personal account jisne abhi tak koi plan select/pay nahi kiya —
  // "billed"/"power" upar gating ke liye waise hi 'basic' default rehte hain
  // (purane feature-gate consumers na toote), lekin LABEL kabhi jhoota
  // "Personal Basic" nahi bolta. Business kind ya kisi real plan wale
  // account ke liye yeh bilkul pehle jaisa hi chalta hai.
  const noPlanYet = kind === "personal" && !fromSql && user?.has_chosen_plan === false;
  return {
    billed,
    kind,
    power,
    copyName: noPlanYet ? "Choose your plan" : fromSql || packageCopyName(billed, kind, user?.ai_plan),
  };
}

/** Business Pro, Business Premium or Business Max: the top of the ladder (Premium and Max = the Business Pro set + their own parts). */
export function isTopPlan(plan: string | null | undefined): boolean {
  const id = normalizeWorkspacePlan(plan);
  return id === "business_pro" || id === "business_premium" || id === "business_max";
}

/** Business Max only: no Bun fallback, its own surface. */
export function isMaxPlan(plan: string | null | undefined): boolean {
  return normalizeWorkspacePlan(plan) === "business_max";
}

export function hasBusinessPlan(plan: string | null | undefined): boolean {
  const id = normalizeWorkspacePlan(plan);
  return id === "business" || id === "business_pro" || id === "business_premium" || id === "business_max";
}

/** PREM-2: Business Premium only (its own Carbon and Copper skin, premium-skin-pure.ts). */
export function isPremiumPlan(plan: string | null | undefined): boolean {
  return normalizeWorkspacePlan(plan) === "business_premium";
}

/**
 * C4 and C5 (his 17 Dec 2026 01:33 table and 02:34 word: the signed meeting record and the company meeting cost report): ONLY Business Premium
 * and Business Max. Every other package never sees them (strict tier isolation, his 00:38 word). Server gate: calrec_core.rs plan_allows_record.
 */
export function showMeetingRecord(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  const p = powerOf(workspacePlan, aiPlan, kind);
  return p === "business_premium" || p === "business_max";
}

/**
 * Which Analytics tab a person sees (strict tier isolation, his 17 Dec 2026 00:38 word): Response debt on every package, Thread economics and Deep work on Pro
 * and above, Attention leaks, Promise SLA, Forecast and Team on Business and above, Meeting cost ONLY on Business Premium and Business Max.
 */
export function analyticsTabVisible(
  to: string,
  user?: Parameters<typeof surfaceFromSession>[0],
  orgSlug?: string | null,
): boolean {
  const { billed, kind } = surfaceFromSession(user, orgSlug);
  if (to === "/app/analytics/threads" || to === "/app/analytics/deep-work") return showAnalyticsPro(billed, null, kind);
  if (to === "/app/analytics/leaks" || to === "/app/analytics/promises" || to === "/app/analytics/forecast" || to === "/app/analytics/team")
    return showAnalyticsBusiness(billed, null, kind);
  if (to === "/app/analytics/meeting-cost") return showMeetingRecord(billed, null, kind);
  return true;
}

export function showDashboard(): boolean {
  return true;
}

type KindArg = AccountKind | string | null | undefined;

function powerOf(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined,
  kind: KindArg,
): WorkspacePlanId {
  return featurePlan(workspacePlan, aiPlan, kind);
}

/** Personal table: Work on every Personal tier. Business: Pro+. */
export function showWork(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  const k = resolveAccountKind(kind, workspacePlan);
  if (k === "personal") return true;
  const plan = platformPlan(workspacePlan, aiPlan);
  return plan === "pro" || hasBusinessPlan(plan);
}

/** Personal Pro+ = full chat. Personal Basic = wall. Business card+ = chat. */
export function showChat(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return hasBusinessPlan(powerOf(workspacePlan, aiPlan, kind));
}

/** Company Org — Business account type only. Personal never (even Personal Pro). */
export function showOrg(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  const k = resolveAccountKind(kind, workspacePlan);
  if (k !== "business") return false;
  return hasBusinessPlan(platformPlan(workspacePlan, aiPlan));
}

/** Full CRM rail. Personal Basic = People only. Personal Pro+ = full book. */
export function showCrm(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  const k = resolveAccountKind(kind, workspacePlan);
  if (k === "personal") return isTopPlan(powerOf(workspacePlan, aiPlan, k));
  return showWork(workspacePlan, aiPlan, k);
}

/** Collaboration inside CRM — Personal Pro power and Business cards. */
export function showCrmCollab(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return hasBusinessPlan(powerOf(workspacePlan, aiPlan, kind));
}

/** Activity ledger — Personal Pro / Premium and Business Pro. */
export function showCrmLedger(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return isTopPlan(powerOf(workspacePlan, aiPlan, kind));
}

/** Work ledgers (files, calls, recovery) — same power rule as CRM collab. */
export function showWorkBusinessRecord(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return hasBusinessPlan(powerOf(workspacePlan, aiPlan, kind));
}

export function showCrmRisk(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return hasBusinessPlan(powerOf(workspacePlan, aiPlan, kind));
}

export function showCrmGraph(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return showCrmLedger(workspacePlan, aiPlan, kind);
}

export function showProMailTools(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return powerOf(workspacePlan, aiPlan, kind) !== "basic";
}

/**
 * Calendar Pro tools — Overlap Matrix (team hours across time zones), Focus Ring, meeting cost.
 * Find-a-time + 1 public booking link stay on EVERY package (founder: calendar generous on Basic).
 */
export function showProCalendar(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return powerOf(workspacePlan, aiPlan, kind) !== "basic";
}

/** Analytics: Response debt = every package. Thread economics + Deep work = Pro and above. */
export function showAnalyticsPro(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return powerOf(workspacePlan, aiPlan, kind) !== "basic";
}

/** Analytics: Attention leaks, Promise SLA, Forecast, Team = Business and above. */
export function showAnalyticsBusiness(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return hasBusinessPlan(powerOf(workspacePlan, aiPlan, kind));
}

export function showCrmHealth(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return showCrm(workspacePlan, aiPlan, kind);
}

export function showMultipleIdentities(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return powerOf(workspacePlan, aiPlan, kind) !== "basic";
}

export function showFullVideo(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return powerOf(workspacePlan, aiPlan, kind) !== "basic";
}

/** Company domains + addresses (#8) — Business account type only; Personal uses its ANEXOMAIL address. */
export function showDomains(
  workspacePlan: string | null | undefined,
  kind: KindArg = null,
): boolean {
  return resolveAccountKind(kind, workspacePlan) === "business";
}

export function showAdmin(opts: { founder: boolean; founderHost: boolean }): boolean {
  return opts.founder && opts.founderHost;
}

/** Safety centre (review queue + device appeals) — Business Pro power only. */
export function showSafety(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  return isTopPlan(powerOf(workspacePlan, aiPlan, kind));
}

/** LEO / AI Center — AI host only. Workspace cards have no AI. */
export function showAiCenter(aiHost: boolean): boolean {
  return aiHost;
}

function optsKind(opts: SurfaceOpts): AccountKind {
  return opts.kind ?? resolveAccountKind(null, opts.plan);
}

export function railItemVisible(to: string, opts: SurfaceOpts): boolean {
  // Customer company domains: founder host ka apna UI alag hai (locked) — wahan rail mein nahi.
  if (to === "/app/domains") return !opts.founderHost && showDomains(opts.plan, optsKind(opts));
  if (opts.founderHost) return true;
  const kind = optsKind(opts);
  if (to.startsWith("/app/founder")) return false;
  if (to === "/app/perf") return false;
  if (to === "/app/crm") return showCrm(opts.plan, null, kind);
  if (to === "/app/admin") return showAdmin({ founder: opts.founder, founderHost: opts.founderHost });
  if (to === "/app/ai-center") return showAiCenter(opts.aiHost);
  if (to === "/app") return showDashboard();
  if (to === "/app/chat") return showChat(opts.plan, null, kind);
  if (to === "/app/org") return showOrg(opts.plan, null, kind);
  if (to === "/app/work") return showWork(opts.plan, null, kind);
  if (to === "/app/safety") return showSafety(opts.plan, null, kind);
  return true;
}

export function surfaceDenial(pathname: string, opts: SurfaceOpts): SurfaceDenial | null {
  if (opts.founderHost) return null;
  const path = pathname.replace(/\/+$/, "") || "/app";
  const kind = optsKind(opts);
  const personal = kind === "personal";

  if (path.startsWith("/app/founder")) {
    return {
      title: "Founder view is not on this host",
      body: "Founder tools open only on the founder workspace host. This mail workspace stays on your package.",
    };
  }
  if (path.startsWith("/app/perf")) {
    return {
      title: "Speed is not part of this workspace",
      body: "Speed lives on the founder host. It is not a mail package feature.",
    };
  }
  if (path.startsWith("/app/admin")) {
    return {
      title: "Platform admin is not on this package",
      body: "Your package is {package}. Organisation tools for Business sit under Org, not platform Admin.",
    };
  }
  if (
    path.startsWith("/app/analytics/leaks") ||
    path.startsWith("/app/analytics/promises") ||
    path.startsWith("/app/analytics/forecast") ||
    path.startsWith("/app/analytics/team")
  ) {
    if (showAnalyticsBusiness(opts.plan, null, kind)) return null;
    return {
      title: personal ? "This report is on Pro" : "This report is on Business",
      body: personal
        ? "Attention leaks, promise SLA, forecast and team reports sit on Pro and above. Your package is {package}."
        : "Attention leaks, promise SLA, forecast and team reports sit on Business and Business Pro. Your package is {package}.",
    };
  }
  // C5 (his 17 Dec 2026 word): ONLY Business Premium and Business Max; a typed address elsewhere gets the one plain line
  if (path.startsWith("/app/analytics/meeting-cost")) {
    if (showMeetingRecord(opts.plan, null, kind)) return null;
    return { title: "This page is not part of your plan", body: "" };
  }
  if (path.startsWith("/app/analytics/threads") || path.startsWith("/app/analytics/deep-work")) {
    if (showAnalyticsPro(opts.plan, null, kind)) return null;
    return {
      title: "This report is on Pro",
      body: "Thread economics and deep work sit on Pro and above. Response debt stays on every package. Your package is {package}.",
    };
  }
  if (path.startsWith("/app/crm/collab")) {
    if (showCrmCollab(opts.plan, null, kind)) return null;
    return {
      title: personal ? "Collaboration is on Pro" : "Shared CRM work is on Business",
      body: personal
        ? "Assignment and shared CRM work sit on Pro and above. Your package is {package}."
        : "Assignment, mentions and approvals sit on Business and Business Pro. Your package is {package}.",
    };
  }
  if (path.startsWith("/app/crm/activity")) {
    if (showCrmLedger(opts.plan, null, kind)) return null;
    return {
      title: personal ? "CRM activity is on Pro" : "CRM activity ledger is on Business Pro",
      body: personal
        ? "The timeline of every touch sits on Pro and above. Your package is {package}."
        : "The company timeline of every touch sits on Business Pro. Your package is {package}.",
    };
  }
  if (path.startsWith("/app/crm")) {
    if (showCrm(opts.plan, null, kind)) return null;
    return {
      title: "CRM is on Pro",
      body: "People stay on every package. Leads, pipeline and intelligence sit on Pro and above. Your package is {package}.",
    };
  }
  if (path === "/app/settings/ai" && !opts.aiHost) {
    return {
      title: "AI settings are not on this workspace",
      body: "Your package is {package}. AI lives in the separate ANEXOMAIL AI product, so there is nothing to set here.",
    };
  }
  if (path.startsWith("/app/ai-center") || path === "/app/ai" || path.startsWith("/app/ai/")) {
    return {
      title: "LEO is not on this workspace",
      body: "Basic, Pro, Business and Business Pro have no AI.",
    };
  }
  // T3b (his 17 Dec 2026 00:38 word, strict tier isolation): snooze is a Pro tool (server mail.snooze is Pro+),
  // so a typed /app/mail/snoozed on Basic gets the one plain line, never an empty folder of another package.
  if (path === "/app/mail/snoozed" || path.startsWith("/app/mail/snoozed/")) {
    if (showProMailTools(opts.plan, null, kind)) return null;
    return { title: "This page is not part of your plan", body: "" };
  }
  // Business Max mailbox (demo v3 approved 23 Dec 2026): Starred, All Mail and Scheduled are Max views (the server answers 403 to
  // every other package), so a typed address on another package gets the one plain line.
  for (const v of ["starred", "allmail", "scheduled", "important", "purchases"]) {
    if (path === `/app/mail/${v}` || path.startsWith(`/app/mail/${v}/`)) {
      if (isMaxPlan(opts.plan)) return null;
      return { title: "This page is not part of your plan", body: "" };
    }
  }
  if (path.startsWith("/app/chat")) {
    if (showChat(opts.plan, null, kind)) return null;
    return {
      title: personal ? "ANEXOChat is on Pro" : "ANEXOChat is on Business",
      body: personal
        ? "Your package is {package}. Chat and ANEXOVideoCall sit on Pro and above."
        : "Your package is {package}. Chat and ANEXOVideoCall sit on Business and Business Pro.",
    };
  }
  if (path.startsWith("/app/org")) {
    if (showOrg(opts.plan, null, kind)) return null;
    return {
      title: personal ? "Organisation centre is a Business workspace" : "Organisation centre is on Business",
      body: personal
        ? "This workspace has no company Org. Roles and departments sit on a Business workspace. Your package is {package}."
        : "Roles, departments, policies and the audit ledger sit on Business and Business Pro. Your package is {package}.",
    };
  }
  if (path.startsWith("/app/domains")) {
    if (showDomains(opts.plan, kind)) return null;
    return {
      title: "Company domains are on a Business workspace",
      body: "This workspace sends and receives on your ANEXOMAIL address. Connecting your own domain needs a Business workspace. Your package is {package}.",
    };
  }
  if (path.startsWith("/app/work")) {
    if (showWork(opts.plan, null, kind)) return null;
    return {
      title: "Work is on Pro",
      body: "Boards, notes, tasks and thread analytics sit on Pro and above. Your package is {package}.",
    };
  }
  if (path.startsWith("/app/safety")) {
    if (showSafety(opts.plan, null, kind)) return null;
    return {
      title: personal ? "Safety centre is on Pro" : "Safety centre is on Business Pro",
      body: personal
        ? "The review queue, sealed evidence and device appeals sit on Pro and above. Your package is {package}."
        : "The review queue, sealed evidence and device appeals sit on Business Pro. Your package is {package}.",
    };
  }
  return null;
}

/**
 * Which approved skin family a billed plan wears (gate BL-AWAM-BSK-1 and BL-AWAM-BPS-1, his 16 Dec 2026 05:45 word: SEEDHA FIX KERO).
 * The universal UI guard of 21 Oct (tier-guard.test.ts) allows a plan comparison only here, so the two skin files ask this file
 * and never compare a plan themselves. Business Premium and Business Max keep their own skins (business_max: max-skin-pure.ts).
 */
export function isBusinessSkinPlan(plan: unknown): plan is "business" | "business_pro" {
  return plan === "business" || plan === "business_pro";
}
export function isBasicProSkinPlan(plan: unknown): plan is "basic" | "pro" {
  return plan === "basic" || plan === "pro";
}

/**
 * Calendar package split (his 16 Dec 2026 07:29 word, the final list).
 * Rooms are an office tool: NOT on Basic and NOT on Pro; Business and above. Server gate: rooms_core.rs plan_allows_rooms.
 */
export function showCalendarRooms(
  workspacePlan: string | null | undefined,
  aiPlan: string | null | undefined = null,
  kind: KindArg = null,
): boolean {
  const p = powerOf(workspacePlan, aiPlan, kind);
  return p !== "basic" && p !== "pro";
}

/** Public booking links by package (his 16 Dec 2026 07:29 word: Basic 1, Pro 2; his 17 Dec 2026 01:33 word: Business 20, Business Pro 50,
 *  unlimited ONLY on Business Premium and Business Max). null = no cap. Enforced in SQL (E88 trigger, numbers E246, moved by E248). */
export function bookingLinkCap(plan: string | null | undefined): number | null {
  const raw = String(plan || "").trim().toLowerCase();
  if (raw === "business_premium" || raw === "business_max") return null;
  const p = normalizeWorkspacePlan(plan);
  return p === "basic" ? 1 : p === "pro" ? 2 : p === "business" ? 20 : p === "business_pro" ? 50 : null;
}

/** Meeting rooms by package (his 17 Dec 2026 01:33 word: Business 10, Business Pro 50, unlimited ONLY on Business Premium and
 *  Business Max; Basic and Pro have no rooms). 0 = no rooms, null = no cap. Enforced in SQL E248 (room wall, ENABLE ALWAYS). */
export function roomCap(plan: string | null | undefined): number | null {
  const raw = String(plan || "").trim().toLowerCase();
  if (raw === "business_premium" || raw === "business_max") return null;
  const p = normalizeWorkspacePlan(plan);
  return p === "business" ? 10 : p === "business_pro" ? 50 : 0;
}

/** Trusted devices on the plan card (Basic 2, Pro 4, Business 10, Business Pro 50). null = the card names no number. */
export function trustedDeviceLimit(plan: string | null | undefined): number | null {
  if (plan === "business_premium") return null;
  const p = normalizeWorkspacePlan(plan);
  return p === "basic" ? 2 : p === "pro" ? 4 : p === "business" ? 10 : p === "business_pro" ? 50 : null;
}

/** The dashboard clock approved for the Basic look (demo v3, his 16 Dec 2026 07:29 word APPROVED). */
export function showDashClock(plan: unknown): boolean {
  return plan === "basic";
}

/** The Premium dashboard clock (his 17 Dec 2026 04:07 word, demo v5 approved): only Business Premium, in its own copper design. */
export function showPremiumDashClock(plan: unknown): boolean {
  return plan === "business_premium";
}

/** The Business Max dashboard clock (his 23 Dec 2026 05:02 word, demo approved): only Business Max, in its own sapphire design. */
export function showMaxDashClock(plan: unknown): boolean {
  return plan === "business_max";
}

