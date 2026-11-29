// ADMIN DESK desk_mailguard_pure.ts (BL-49 B11 step F3, 29 Nov 2026): pure logic of the INBOUND SPOOF AND LINK GUARD card: "this message looks clean / needs care / suspicious / is a spoof", with the reasons in plain words.
// Rust door: mailguard.rs (/desk/v1/case/mailguard); SQL: AD42 (the database decides the verdict word; this file only shows it). The card is READ-ONLY. Fail closed: an answer that is not exactly the expected shape is "not available"; a verdict is never guessed.
// RULE 52 COMBO: S = every answer is kernel-verified before it reaches this file; M = DMARC words of RFC 9989 (obsoletes RFC 7489) shown as plain text; L = this file logs nothing and holds no address, host, URL or message text.
const CTRL = /[\u0000-\u001f\u007f]/;
const caseOk = (c: string) => /^[A-Za-z0-9_.:-]{3,64}$/.test(c.trim());
export const MAX_ITEMS = 200;
export const VERDICTS = ["clean", "caution", "suspicious", "spoof"] as const;
export const REASONS = ["auth_untrusted", "dmarc_fail", "dmarc_none", "spf_fail", "dkim_fail", "arc_fail", "from_lookalike", "from_mixed_script", "from_unrestricted", "link_lookalike", "link_mixed_script", "link_userinfo", "link_ip", "link_punycode", "link_http", "tracker_images"] as const;
const DMARC = ["aligned_pass", "aligned_fail", "none", "unknown"] as const, RES = ["pass", "fail", "none", "unknown"] as const, ARC = ["pass", "fail", "none"] as const;
const LEVELS = ["ascii", "single", "highly", "moderately", "minimally", "unrestricted"] as const;
export type Verdict = (typeof VERDICTS)[number];
export type Reason = (typeof REASONS)[number];
export type GuardItem = { msgRef: string; at: string; verdict: Verdict; reasons: Reason[]; trusted: boolean; dmarc: string; spf: string; dkim: string; arc: string; fromLevel: string; links: number; linksUnwrapped: number; imagesBlocked: number; trackers: number };

export function buildGuardRead(caseRef: string): { case_ref: string } | null { const c = caseRef.trim(); return caseOk(c) ? { case_ref: c } : null; }
const cnt = (v: unknown): v is number => Number.isInteger(v) && (v as number) >= 0 && (v as number) <= 500;
export function parseGuard(j: unknown): GuardItem[] | null {
  const x = j as Record<string, unknown> | null;
  if (x === null || typeof x !== "object" || !Array.isArray(x.items) || x.items.length < 1 || x.items.length > MAX_ITEMS) return null;
  const out: GuardItem[] = [];
  for (const r of x.items as unknown[]) {
    const o = r as Record<string, unknown> | null;
    if (o === null || typeof o !== "object" || Object.keys(o).length !== 14) return null;
    if (typeof o.msg_ref !== "string" || !/^[0-9a-f]{64}$/.test(o.msg_ref) || typeof o.at !== "string" || o.at.length > 40 || CTRL.test(o.at)) return null;
    if (!VERDICTS.includes(o.verdict as Verdict) || !Array.isArray(o.reasons) || o.reasons.length > 20 || !o.reasons.every((w) => REASONS.includes(w as Reason))) return null;
    if (typeof o.trusted !== "boolean" || !DMARC.includes(o.dmarc as never) || !RES.includes(o.spf as never) || !RES.includes(o.dkim as never) || !ARC.includes(o.arc as never) || !LEVELS.includes(o.from_level as never)) return null;
    if (!cnt(o.links) || !cnt(o.link_wrapped) || !cnt(o.images_remote) || !cnt(o.images_tracker)) return null;
    out.push({ msgRef: o.msg_ref, at: o.at, verdict: o.verdict as Verdict, reasons: o.reasons as Reason[], trusted: o.trusted, dmarc: o.dmarc as string, spf: o.spf as string, dkim: o.dkim as string, arc: o.arc as string, fromLevel: o.from_level as string, links: o.links, linksUnwrapped: o.link_wrapped, imagesBlocked: o.images_remote, trackers: o.images_tracker });
  }
  return out;
}
export const REASON_WORDS: Record<Reason, string> = {
  auth_untrusted: "The sender checks were not made by our own mail server, so they are not trusted.",
  dmarc_fail: "The sender's domain did not pass its own DMARC check.",
  dmarc_none: "The sender's domain publishes no DMARC result for this message.",
  spf_fail: "The sending server is not allowed to send for that domain (SPF failed).",
  dkim_fail: "The message signature (DKIM) failed.",
  arc_fail: "The forwarding chain (ARC) is broken.",
  from_lookalike: "The sender's domain looks like one of our customers' domains but is not it.",
  from_mixed_script: "The sender's domain mixes letters from different alphabets.",
  from_unrestricted: "The sender's domain uses an unusual mix of alphabets.",
  link_lookalike: "A link goes to a domain that looks like a known company domain.",
  link_mixed_script: "A link goes to a domain that mixes letters from different alphabets.",
  link_userinfo: "A link hides its real destination behind a name before an @ sign.",
  link_ip: "A link goes to a bare number address instead of a name.",
  link_punycode: "A link goes to a domain written in special characters.",
  link_http: "A link is not encrypted (http).",
  tracker_images: "The message contains hidden tracking images. They were not loaded.",
};
export const VERDICT_WORDS: Record<Verdict, { tone: "ok" | "warn" | "bad"; head: string; detail: string }> = {
  clean: { tone: "ok", head: "Looks genuine", detail: "The sender passed the checks and no link looks wrong." },
  caution: { tone: "warn", head: "Take care", detail: "Some proof is missing or a link is weak. Look at the reasons before you act." },
  suspicious: { tone: "bad", head: "Suspicious", detail: "Do not follow links or open files from this message until you have checked the sender another way." },
  spoof: { tone: "bad", head: "Looks like a fake sender", detail: "The sender's domain imitates a known domain and did not prove it. Do not follow links or open files." },
};
const RANK: Record<Verdict, number> = { clean: 0, caution: 1, suspicious: 2, spoof: 3 };
/** The worst verdict first (a spoof is never hidden behind a newer clean message). */
export function worstFirst(items: GuardItem[]): GuardItem[] { return [...items].sort((a, b) => RANK[b.verdict] - RANK[a.verdict] || (a.at < b.at ? 1 : a.at > b.at ? -1 : 0)); }
export function summaryLine(i: GuardItem): string {
  const p: string[] = [];
  if (i.imagesBlocked > 0) p.push(`${i.imagesBlocked} remote ${i.imagesBlocked === 1 ? "image" : "images"} blocked`);
  if (i.trackers > 0) p.push(`${i.trackers} ${i.trackers === 1 ? "tracker" : "trackers"}`);
  if (i.linksUnwrapped > 0) p.push(`${i.linksUnwrapped} wrapped ${i.linksUnwrapped === 1 ? "link" : "links"} resolved from the address`);
  p.push(`${i.links} ${i.links === 1 ? "link" : "links"}`);
  return p.join(" · ");
}
/** A link is ALWAYS shown by its full address, never only by its text. `mismatch` = the visible text looks like another site than the real destination. Pure parse, no network. */
export function describeLink(anchorText: string, href: string): { shown: string; host: string; mismatch: boolean; secure: boolean } | null {
  let u: URL; try { u = new URL(href.trim()); } catch { return null; }
  if (u.protocol !== "https:" && u.protocol !== "http:") return null;
  const shown = `${u.protocol}//${u.username || u.password ? "[hidden name] " : ""}${u.host}${u.pathname}${u.search ? "?…" : ""}`;
  const t = anchorText.trim().toLowerCase(); const m = t.match(/^(?:https?:\/\/)?([a-z0-9.-]+\.[a-z]{2,})(?:[/:?#]|$)/);
  const th = m ? m[1].replace(/^www\./, "") : null; const h = u.hostname.toLowerCase().replace(/^www\./, "");
  return { shown, host: u.hostname, mismatch: th !== null && th !== h && !h.endsWith(`.${th}`), secure: u.protocol === "https:" };
}
