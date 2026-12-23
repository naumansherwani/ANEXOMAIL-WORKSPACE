// The top of the Business Max dashboard: the company's own name and the real "Your day" line (demo v2, his 24 Dec 2026 00:17 word). Pure rules only, no request here.
// The numbers and marks come from ONE signed answer (SQL E267 through the Rust door dashboard.max.day); a failed check never shows a number.

export interface DayMark {
  id: string;
  title: string;
  who?: string;
  at?: string;
  from?: string;
  to?: string;
  all_day?: boolean;
}

export interface MaxDay {
  ok: true;
  as_of: string;
  company: { title: string; source: "name" | "domain" | "none"; domain: string | null; domain_state: "verified" | "pending" | "none" };
  day: {
    tz: string;
    date: string;
    from: string;
    to: string;
    line_start_hour: number;
    line_end_hour: number;
    work_start_hour: number;
    work_end_hour: number;
    refresh_seconds: number;
  };
  meetings: { total: number; items: DayMark[]; unreadable: number };
  mail: { total: number; today: number; older: number; items: DayMark[] };
  work: { total: number; today: number; late: number; items: DayMark[] };
}

export type LineRules = Pick<MaxDay["day"], "line_start_hour" | "line_end_hour" | "work_start_hour" | "work_end_hour">;

/** The hours of the line until the answer is here (the same built-in values as SQL E267 maxday_rule267). */
export const LINE_RULES: LineRules = { line_start_hour: 6, line_end_hour: 24, work_start_hour: 9, work_end_hour: 18 };

const UNSET = new Set(["", "anexomail", "anexomail workspace", "my workspace", "workspace", "personal workspace", "untitled", "company", "my company"]);

/** The name while the signed answer is still on its way: the same order as SQL E267 (name, first part of the domain, "Your company"). Our own name never stands in. */
export function crestTitle(name: string | null | undefined, domain: string | null | undefined): string {
  const n = (name ?? "").replace(/\s+/g, " ").trim();
  if (!UNSET.has(n.toLowerCase())) return n;
  const d = (domain ?? "").trim().toLowerCase().replace(/\.$/, "").replace(/^www\.(?=.+\.)/, "");
  if (!d.includes(".") || /(^|\.)anexomail\.com$/.test(d)) return "Your company";
  return d.startsWith("xn--") ? d : (d.split(".")[0] ?? d);
}

export type CrestSize = "s" | "m" | "l" | "x";

/** Long names get smaller letters (demo v2: to 11 letters big, to 20 medium, longer small; beyond 40 one step smaller), and may wrap; nothing is ever cut. */
export function crestSize(title: string): CrestSize {
  const n = [...title].length;
  return n > 40 ? "x" : n > 20 ? "l" : n > 11 ? "m" : "s";
}

/** Scripts whose letters join or stack (Urdu, Arabic, Hebrew, Hindi and its family) must not be pulled apart by letter spacing. */
export function joinedScript(title: string): boolean {
  return /[\u0590-\u08FF\u0900-\u0DFF\uFB1D-\uFEFC]/.test(title);
}

/** The local hour of a moment (14.5 = half past two) in a zone; the browser's own zone when the zone is unknown. */
export function localHour(at: Date, tz: string): number {
  let parts: Intl.DateTimeFormatPart[];
  const o = { hour: "2-digit", minute: "2-digit", hourCycle: "h23" } as const;
  try {
    parts = new Intl.DateTimeFormat("en-GB", { ...o, timeZone: tz || undefined }).formatToParts(at);
  } catch {
    parts = new Intl.DateTimeFormat("en-GB", o).formatToParts(at);
  }
  const n = (t: string) => Number(parts.find((p) => p.type === t)?.value ?? 0);
  return n("hour") + n("minute") / 60;
}

/** An hour of the day as a place on the line, 0 to 100; earlier than the line stands at its start. */
export function linePos(hour: number, r: LineRules = LINE_RULES): number {
  const p = ((hour - r.line_start_hour) / (r.line_end_hour - r.line_start_hour)) * 100;
  return Math.min(100, Math.max(0, p));
}

/** Every third hour is written under the line. */
export function hourLabels(r: LineRules, twelve: boolean): { pos: number; text: string; edge: boolean }[] {
  const out: { pos: number; text: string; edge: boolean }[] = [];
  for (let h = r.line_start_hour; h <= r.line_end_hour; h += 3) {
    const d = h % 24;
    const text = twelve ? `${d % 12 || 12} ${d < 12 ? "AM" : "PM"}` : `${String(d).padStart(2, "0")}:00`;
    out.push({ pos: linePos(h, r), text, edge: h === r.line_start_hour || h + 3 > r.line_end_hour });
  }
  return out;
}

export interface Bar {
  id: string;
  title: string;
  left: number;
  width: number;
}

/** Meetings as bars, as long as the meeting is; one that began yesterday starts at the left end, one that ends tomorrow at the right end. */
export function meetingBars(items: DayMark[], day: Pick<MaxDay["day"], "from" | "to" | "tz"> & LineRules): Bar[] {
  const a = Date.parse(day.from);
  const b = Date.parse(day.to);
  return items.flatMap((m) => {
    const s = Date.parse(m.from ?? "");
    const e = Date.parse(m.to ?? "");
    if (!(s < b) || !(e > a)) return [];
    const left = m.all_day || s <= a ? 0 : linePos(localHour(new Date(s), day.tz), day);
    const right = m.all_day || e >= b ? 100 : linePos(localHour(new Date(e), day.tz), day);
    const width = Math.max(1, right - left);
    return [{ id: `${m.id}-${s}`, title: m.title, left: Math.min(left, 100 - width), width }];
  });
}

export interface Dot {
  key: string;
  pos: number;
  titles: string[];
}

/** Moments as dots; those too close to be told apart become one dot that carries how many it holds, so none is hidden. */
export function dots(items: DayMark[], day: Pick<MaxDay["day"], "tz"> & LineRules, near = 2.4): Dot[] {
  const all = items
    .map((m) => ({ m, t: Date.parse(m.at ?? "") }))
    .filter((x) => Number.isFinite(x.t))
    .sort((x, y) => x.t - y.t)
    .map(({ m, t }) => ({ m, pos: linePos(localHour(new Date(t), day.tz), day) }));
  const out: Dot[] = [];
  for (const { m, pos } of all) {
    const last = out[out.length - 1];
    if (last && pos - last.pos < near) last.titles.push(m.title);
    else out.push({ key: m.id, pos, titles: [m.title] });
  }
  return out;
}

/** What stands under the line, the way a person would say it. */
export function daySentence(d: MaxDay): string {
  if (d.meetings.total + d.mail.total + d.work.total === 0) {
    return "Nothing on your line today. Meetings, mail waiting for your reply and work due will show up here.";
  }
  const say = (n: number, one: string, many: string) => (n === 1 ? one : many.replace("{n}", String(n)));
  const out: string[] = [];
  if (d.mail.older > 0) out.push(say(d.mail.older, "1 mail from an earlier day is still waiting for your reply.", "{n} mails from earlier days are still waiting for your reply."));
  if (d.work.late > 0) out.push(say(d.work.late, "1 task is past its date.", "{n} tasks are past their date."));
  return out.join(" ");
}

/** The line under the name: the company's own domain, and in plain words when it still needs a step. */
export function domainWords(c: MaxDay["company"] | null | undefined, typed: string | null | undefined): string {
  const d = (c ? c.domain : (typed ?? "").trim()) || "";
  return d && !/(^|\.)anexomail\.com$/i.test(d) ? d : "Domain not connected yet";
}
