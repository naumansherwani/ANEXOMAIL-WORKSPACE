/**
 * Business Max Dashboard: pure logic (no React, no network, no storage, no imports of the Hub).
 *
 * His orders (10 Dec 2026 01:31-01:37): the approved coloured apps launcher goes ABOVE the old widgets,
 * the old widgets stay intact, nothing is invented, no Bun fallback, WebSocket / Bun / Node banned.
 * Rule: the OLD awam code was read first (plan-surface.ts railItemVisible, AppShell rail, dashboard.ts,
 * live.ts); this module only ADDS. The technology taken from the Hub dashboard is the HONEST STATE
 * PATTERN: a screen says plainly "waiting" / "not available yet" and never draws a number it does not have.
 *
 * Endpoint counts below are from ENDPOINTS-awam.csv (3 Nov table, re-counted 10 Dec). They say where a Rust
 * twin is WRITTEN. They are never claimed green; each app is re-counted when its phase starts.
 */

import { planDisplayName, railItemVisible, type WorkspacePlanId } from "./plan-surface";

/**
 * Users on a Business Max page: NEVER a limit (his 10 Dec 2026 01:47 order). The card says unlimited, so the page
 * says Unlimited users. The strict 125,000 cap per company lives only in the backend and SQL (E201 package_seat_cap,
 * package_cap_ledger with its 90 and 95 percent alerts) and is seen in the Hub, never here.
 */
export const USERS_UNLIMITED_WORDS = "Unlimited users";

/** The count of users in the company, only when it is a real whole number. Zero is a real number. */
export function usersCount(n: unknown): number | null {
  if (typeof n !== "number" || !Number.isFinite(n) || n < 0 || !Number.isInteger(n)) return null;
  return n;
}

/**
 * ORG-156 (12 Dec 2026, bug list O-02): the Organisation overview told a Business Max company "Seats used 1/1", a LIMIT, on the package whose card says unlimited users.
 * His order (10 Dec 01:47) is that a Max page never shows a users limit; the strict cap lives only in the backend and SQL. So on Max the stat is the real number of people
 * with the words Unlimited users; every other package keeps used/total and its plan name exactly as before.
 */
export function orgSeatsStat(
  used: number | null | undefined,
  total: number | null | undefined,
  isMax: boolean,
  plan: string | null | undefined,
): { value: string; hint?: string } {
  const u = usersCount(used);
  if (u === null) return { value: "\u2014", hint: isMax ? USERS_UNLIMITED_WORDS : planDisplayName(plan) ?? undefined };
  if (isMax) return { value: String(u), hint: USERS_UNLIMITED_WORDS };
  return { value: `${u}/${total ?? "\u2014"}`, hint: planDisplayName(plan) ?? undefined };
}

export type Readiness = "ready" | "partial" | "none" | "unknown";

export type AppDef = {
  id: string;
  label: string;
  to: string;
  icon: string;
  colors: [string, string];
  group: "Talk" | "Work" | "Company";
  /** Endpoints behind the real app and how many of them have a Rust twin written. null = no Lovable file of its own. */
  endpoints: { total: number; rust: number } | null;
  /** Path used with railItemVisible, or null for pages outside the rail (always shown). */
  rail: string | null;
};

export const APPS: readonly AppDef[] = [
  { id: "mail", label: "Mail", to: "/app/mail/inbox", icon: "mail", colors: ["#F0654D", "#C23B2A"], group: "Talk", endpoints: { total: 34, rust: 33 }, rail: "/app/mail/inbox" },
  { id: "people", label: "People", to: "/app/people", icon: "people", colors: ["#27B28A", "#17806B"], group: "Talk", endpoints: { total: 10, rust: 10 }, rail: "/app/people" },
  { id: "calendar", label: "Calendar", to: "/app/calendar", icon: "cal", colors: ["#E8A23A", "#BD7A12"], group: "Talk", endpoints: { total: 17, rust: 17 }, rail: "/app/calendar" },
  { id: "chat", label: "ANEXOChat", to: "/app/chat", icon: "chat", colors: ["#7A68F0", "#5143C2"], group: "Talk", endpoints: { total: 141, rust: 0 }, rail: "/app/chat" },
  { id: "work", label: "Work", to: "/app/work", icon: "work", colors: ["#6C7BF2", "#4651C4"], group: "Work", endpoints: null, rail: "/app/work" },
  { id: "crm", label: "CRM", to: "/app/crm", icon: "crm", colors: ["#B35CE0", "#8036B0"], group: "Work", endpoints: { total: 22, rust: 13 }, rail: "/app/crm" },
  { id: "analytics", label: "Analytics", to: "/app/analytics", icon: "bars", colors: ["#5BBF5A", "#3B8D3A"], group: "Work", endpoints: { total: 1, rust: 1 }, rail: "/app/analytics" },
  { id: "domains", label: "Domains", to: "/app/domains", icon: "globe", colors: ["#2BB5B0", "#1B827E"], group: "Work", endpoints: null, rail: "/app/domains" },
  { id: "org", label: "Org", to: "/app/org", icon: "org", colors: ["#2FA6C9", "#1B7491"], group: "Company", endpoints: { total: 23, rust: 3 }, rail: "/app/org" },
  { id: "safety", label: "Safety and sign-in", to: "/app/safety", icon: "shield", colors: ["#E2557B", "#B02F55"], group: "Company", endpoints: { total: 46, rust: 21 }, rail: "/app/safety" },
  { id: "movein", label: "Move-In", to: "/app/movein", icon: "movein", colors: ["#F08A3C", "#BF5F17"], group: "Company", endpoints: { total: 8, rust: 6 }, rail: null },
  { id: "storage", label: "Storage", to: "/app/storage", icon: "store", colors: ["#5E86C9", "#3D5F9E"], group: "Company", endpoints: { total: 8, rust: 6 }, rail: null },
  { id: "billing", label: "Billing", to: "/app/billing", icon: "card", colors: ["#D4A82E", "#9C7A12"], group: "Company", endpoints: { total: 19, rust: 9 }, rail: null },
  { id: "settings", label: "Settings", to: "/app/settings", icon: "gear", colors: ["#8A94A8", "#5B6579"], group: "Company", endpoints: { total: 24, rust: 16 }, rail: null },
  { id: "account", label: "Account", to: "/app/account", icon: "user", colors: ["#4DAF7C", "#2F7D54"], group: "Company", endpoints: { total: 3, rust: 3 }, rail: null },
];

/** Gradient + line glyph of every app icon (24x24 viewBox, stroke only), copied from the approved demo. */
export const GLYPHS: Readonly<Record<string, string>> = {
  mail: '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 7l9 6 9-6"/>',
  people: '<circle cx="9" cy="8" r="3.2"/><path d="M3 20c0-3.3 2.7-5.5 6-5.5s6 2.2 6 5.5"/><circle cx="17" cy="9" r="2.4"/><path d="M16.5 14.6c2.6 0 4.5 1.7 4.5 4.4"/>',
  cal: '<rect x="3.5" y="5" width="17" height="15" rx="2"/><path d="M3.5 10h17M8 3v4M16 3v4"/>',
  work: '<rect x="4" y="4" width="16" height="16" rx="3"/><path d="M8 12l3 3 5-6"/>',
  crm: '<rect x="3.5" y="4" width="5" height="16" rx="1.5"/><rect x="9.5" y="4" width="5" height="10" rx="1.5"/><rect x="15.5" y="4" width="5" height="13" rx="1.5"/>',
  org: '<path d="M4 20V6l8-3 8 3v14"/><path d="M9 20v-5h6v5M8 9h2M14 9h2M8 12h2M14 12h2"/>',
  bars: '<path d="M5 20V11M12 20V5M19 20v-7"/>',
  globe: '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18"/>',
  shield: '<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/><path d="M9 12l2 2 4-4"/>',
  chat: '<path d="M4 5h16v11H9l-5 4z"/>',
  movein: '<path d="M12 3v12M7 10l5 5 5-5"/><path d="M4 17v3h16v-3"/>',
  store: '<ellipse cx="12" cy="6" rx="7" ry="3"/><path d="M5 6v12c0 1.7 3.1 3 7 3s7-1.3 7-3V6M5 12c0 1.7 3.1 3 7 3s7-1.3 7-3"/>',
  card: '<rect x="3" y="6" width="18" height="12" rx="2"/><path d="M3 10h18M7 15h3"/>',
  gear: '<path d="M4 7h10M18 7h2M4 17h2M10 17h10"/><circle cx="16" cy="7" r="2"/><circle cx="8" cy="17" r="2"/>',
  user: '<circle cx="12" cy="8" r="3.5"/><path d="M5 20c0-3.6 3.1-6 7-6s7 2.4 7 6"/>',
};

export function readiness(a: AppDef): Readiness {
  const e = a.endpoints;
  if (!e) return "unknown";
  if (e.total <= 0) return "unknown";
  if (e.rust >= e.total) return "ready";
  if (e.rust <= 0) return "none";
  return "partial";
}

/**
 * Small words on a tile, for the customer. Build status such as "Rust" or "In progress" is internal and is
 * never shown (10 Dec 2026, his photo of the real Max page). The only word a customer needs is the honest one:
 * an app with no Rust twin cannot run on Max (no Bun fallback), so its tile says it is not available yet.
 */
export function readinessWords(r: Readiness): string {
  if (r === "none") return "Not available yet";
  return "";
}

export type LauncherOpts = {
  plan: WorkspacePlanId;
  kind?: "personal" | "business" | null;
  founder?: boolean;
  founderHost?: boolean;
  aiHost?: boolean;
};

/** The apps this company sees: the same rule as the sidebar (railItemVisible). Pages outside the rail always show. */
export function launcherApps(opts: LauncherOpts): AppDef[] {
  return APPS.filter((a) => {
    if (a.rail === null) return true;
    return railItemVisible(a.rail, {
      plan: opts.plan,
      kind: opts.kind ?? "business",
      founder: Boolean(opts.founder),
      founderHost: Boolean(opts.founderHost),
      aiHost: Boolean(opts.aiHost),
      publicMailHost: false,
    });
  });
}

export function groupApps(apps: readonly AppDef[]): { group: AppDef["group"]; apps: AppDef[] }[] {
  const order: AppDef["group"][] = ["Talk", "Work", "Company"];
  return order
    .map((group) => ({ group, apps: apps.filter((a) => a.group === group) }))
    .filter((g) => g.apps.length > 0);
}

/** The honest live chip (B4): WebTransport or poll, never a false "live". */
export function liveChip(transport: "webtransport" | "poll" | null | undefined): { text: string; live: boolean } {
  // P5 (24 Dec 2026): plain words only, no technology name on a screen (his rule). Both live roads (WebTransport, the HTTP/3 stream) arrive here as webtransport and say Live.
  if (transport === "webtransport") return { text: "Live", live: true };
  if (transport === "poll") return { text: "Updating", live: false };
  return { text: "Connecting", live: false };
}

/**
 * Storage line on the Max launcher card (his 10 Dec 2026 word, from the Lovable brief): ONLY the used amount.
 * The limit is not shown, because the account's own limit is not a verified Max capacity and a number may be
 * written only when the capacity is verified. Zero is a real number ("0 KB used"). Wrong input gives null.
 */
export function storageUsedWords(usedBytes: unknown): string | null {
  if (typeof usedBytes !== "number" || !Number.isFinite(usedBytes) || usedBytes < 0) return null;
  const b = usedBytes;
  const size = b >= 1e12 ? `${(b / 1e12).toFixed(1)} TB` : b >= 1e9 ? `${(b / 1e9).toFixed(1)} GB` : b >= 1e6 ? `${(b / 1e6).toFixed(1)} MB` : `${Math.round(b / 1e3)} KB`;
  return `${size} used`;
}

/** Storage line of the card: the real used and the real limit of this account, nothing added. */
export function storageWords(usedBytes: unknown, limitBytes: unknown): string | null {
  if (typeof usedBytes !== "number" || typeof limitBytes !== "number") return null;
  if (!Number.isFinite(usedBytes) || !Number.isFinite(limitBytes) || usedBytes < 0 || limitBytes <= 0) return null;
  const gb = (b: number) => (b >= 1e12 ? `${(b / 1e12).toFixed(1)} TB` : b >= 1e9 ? `${(b / 1e9).toFixed(1)} GB` : b >= 1e6 ? `${(b / 1e6).toFixed(1)} MB` : `${Math.round(b / 1e3)} KB`);
  return `${gb(usedBytes)} of ${gb(limitBytes)}`;
}
