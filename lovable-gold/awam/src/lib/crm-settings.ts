/** The plain rules of the CRM Settings page (SQL E293, E294). Only what a person changed is sent, so two people never write over each other's part. */
import { list, num, str, type Row } from "@/lib/tool-doors";

export const WHO_SEES = [["everyone", "Everyone in the company"], ["managers", "The owner and the admins"], ["nobody", "Nobody, amounts stay hidden"]] as const;
export const WEEK = [[1, "Mon"], [2, "Tue"], [3, "Wed"], [4, "Thu"], [5, "Fri"], [6, "Sat"], [7, "Sun"]] as const;

export type Form = {
  zone: string; work_days: number[]; stage_days: string; quiet_days: string; wait_hours: string; big_deal: string;
  holidays: { day: string; name: string }[]; limits: { pipeline: string; stage: string; days: string }[];
};
export const formOf = (d: Row): Form => ({
  zone: str(d.zone), work_days: (Array.isArray(d.work_days) ? d.work_days : []).map(Number).sort(), stage_days: str(d.stage_days), quiet_days: str(d.quiet_days), wait_hours: str(d.wait_hours), big_deal: str(d.big_deal),
  holidays: list(d.holidays).map((h) => ({ day: str(h.day), name: str(h.name) })),
  limits: list(d.limits).map((l) => ({ pipeline: str(l.pipeline), stage: str(l.stage), days: str(l.days) })),
});
/** Only the parts that are not the same as what was read. Null = nothing to save. */
export function changed(was: Form, now: Form): Row | null {
  const p: Row = {};
  const same = (a: unknown, b: unknown) => JSON.stringify(a) === JSON.stringify(b);
  if (was.zone !== now.zone) p.zone = now.zone;
  if (!same(was.work_days, [...now.work_days].sort())) p.work_days = [...now.work_days].sort();
  for (const k of ["stage_days", "quiet_days", "wait_hours"] as const) if (was[k] !== now[k]) p[k] = num(now[k]);
  if (was.big_deal !== now.big_deal) p.big_deal = now.big_deal.trim();
  const h = now.holidays.filter((x) => x.day || x.name.trim()).map((x) => ({ day: x.day, name: x.name.trim() }));
  if (!same(was.holidays, h)) p.holidays = h;
  const l = now.limits.filter((x) => x.days.trim());
  if (!same(was.limits, l)) p.limits = l.map((x) => ({ ...x, days: num(x.days) }));
  return Object.keys(p).length ? p : null;
}

export type Reason = { key: string; words: string; on: boolean; own: boolean };
export const reasonsOf = (d: Row): Reason[] => list(d.reasons).map((r) => ({ key: str(r.key), words: str(r.words), on: r.on === true, own: r.own === true }));
/** A key for a new reason out of its words, never one that is taken; the words stay as the person wrote them. */
export function reasonKey(words: string, taken: string[]) {
  const base = ("r_" + words.toLowerCase().normalize("NFKD").replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "")).slice(0, 24).replace(/_+$/, "");
  const b = base.length > 2 ? base : "r_own";
  let k = b;
  for (let i = 2; taken.includes(k); i++) k = `${b}_${i}`;
  return k;
}
/** Where a rate came from, in words. */
export const rateFrom = (r: Row) => (r.from === "company" ? "Your own rate" : r.from === "bank" ? `Published bank rate of ${str(r.day)}` : "The currency of your totals");
