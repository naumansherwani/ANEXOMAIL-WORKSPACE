/** The parts every company tool screen is made of. Colours come from the package skin that is already on the page; nothing here names a colour of its own. */
import type { ReactNode } from "react";
import { useState } from "react";
import type { UseQueryResult } from "@tanstack/react-query";

import type { ApiError } from "@/lib/api";
import { cn } from "@/lib/utils";
import { useOrgMembers } from "@/lib/org";

const FIELD = "ax-tap w-full min-w-0 rounded-[10px] border border-border bg-background/60 px-3 py-2 text-[14px] text-foreground outline-none focus-visible:ring-2 focus-visible:ring-ring";

export function Page({ title, hint, action, children }: { title: string; hint: string; action?: ReactNode; children: ReactNode }) {
  return (
    <div className="mx-auto w-full max-w-6xl px-ax-4 py-ax-5 md:px-ax-5 md:py-ax-6" data-tool={title}>
      <div className="mb-ax-4 flex flex-wrap items-end justify-between gap-3">
        <div className="min-w-0"><h1 className="ax-heading text-foreground">{title}</h1><p className="ax-caption mt-1 max-w-[65ch] text-muted-foreground">{hint}</p></div>
        {action}
      </div>
      <div className="grid gap-ax-4">{children}</div>
    </div>
  );
}
export function Box({ title, right, children }: { title?: string; right?: ReactNode; children: ReactNode }) {
  return (
    <section className="ax-plane min-w-0 rounded-2xl p-ax-4">
      {title ? <div className="mb-ax-3 flex flex-wrap items-center justify-between gap-2"><h2 className="text-[15px] font-bold text-foreground">{title}</h2>{right}</div> : null}
      {children}
    </section>
  );
}
export function Btn({ children, onClick, strong, disabled, type = "button" }: { children: ReactNode; onClick?: () => void; strong?: boolean; disabled?: boolean; type?: "button" | "submit" }) {
  return (
    <button type={type} onClick={onClick} disabled={disabled} className={cn("ax-press ax-tap inline-flex min-h-9 items-center justify-center rounded-[10px] border px-3 text-[13px] font-semibold disabled:opacity-50", strong ? "border-transparent bg-primary text-primary-foreground" : "border-border text-foreground hover:bg-secondary/60")}>{children}</button>
  );
}
export function Text({ label, value, set, area, type = "text", hint, options, max = 300 }: { label: string; value: string; set: (v: string) => void; area?: boolean; type?: string; hint?: string; options?: readonly (readonly [string, string])[]; max?: number }) {
  return (
    <label className="grid min-w-0 content-start gap-1 text-[13px] font-semibold text-foreground">
      {label}
      {options ? <select className={FIELD} value={value} onChange={(e) => set(e.target.value)}>{options.map(([v, w]) => <option key={v} value={v}>{w}</option>)}</select>
        : area ? <textarea className={cn(FIELD, "min-h-24")} value={value} maxLength={max} onChange={(e) => set(e.target.value)} />
          : <input className={cn(FIELD, type === "color" && "h-11 w-20 cursor-pointer p-1")} type={type} value={value} maxLength={max} onChange={(e) => set(e.target.value)} />}
      {hint ? <span className="ax-caption font-normal text-muted-foreground">{hint}</span> : null}
    </label>
  );
}
/** The people of this company as buttons, so nobody has to type a colleague's address from memory. Free typing stays; the engine checks it. */
export function People({ add, words = "Tap to add" }: { add: (email: string) => void; words?: string }) {
  const q = useOrgMembers("active"), all = (q.data?.members ?? []).map((m) => String(m.email ?? "")).filter(Boolean);
  if (!all.length) return null;
  return (
    <div className="flex flex-wrap items-center gap-2" role="group" aria-label="People of your company">
      <span className="ax-caption text-muted-foreground">{words}</span>
      {all.slice(0, 30).map((e) => <button key={e} type="button" onClick={() => add(e)} className="ax-tap min-h-9 max-w-full truncate rounded-full border border-border px-3 text-[12px] text-foreground">{e}</button>)}
    </div>
  );
}
export const pageOf = (v: string) => {
  const s = v.trim();
  if (!s) return "";
  let p = s;
  if (/^https?:\/\//i.test(s)) { try { p = new URL(s).pathname; } catch { p = s; } }
  p = p.split(/[?#]/)[0].replace(/ /g, "%20");
  return p.startsWith("/") ? p : "/" + p;
};
export const Grid = ({ children }: { children: ReactNode }) => <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">{children}</div>;
export function Line({ title, note, right, children }: { title: ReactNode; note?: ReactNode; right?: ReactNode; children?: ReactNode }) {
  return (
    <li className="border-t border-border/70 py-3 first:border-t-0 first:pt-0 last:pb-0">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div className="min-w-0 flex-1 basis-56"><p className="break-words text-[14px] font-semibold text-foreground">{title}</p>{note ? <p className="ax-caption mt-0.5 break-words text-muted-foreground">{note}</p> : null}</div>
        {right ? <div className="flex flex-wrap items-center gap-2">{right}</div> : null}
      </div>
      {children}
    </li>
  );
}
/** Reads, waits, fails and is empty in plain words. An empty list says what fills it; a number is never made up. */
export function Read<T>({ q, empty, isEmpty, children }: { q: UseQueryResult<T, ApiError>; empty: ReactNode; isEmpty: (d: T) => boolean; children: (d: T) => ReactNode }) {
  if (q.isPending) return <p className="ax-caption text-muted-foreground" role="status">Loading…</p>;
  if (q.isError || !q.data) return <div className="grid justify-items-start gap-2"><p className="text-[14px] text-foreground">{q.error?.message || "This could not be read right now."}</p><Btn onClick={() => void q.refetch()}>Try again</Btn></div>;
  if (isEmpty(q.data)) return typeof empty === "string" ? <p className="max-w-[65ch] text-[14px] text-muted-foreground">{empty}</p> : <>{empty}</>;
  return <>{children(q.data)}</>;
}
export const Said = ({ said }: { said: { ok: boolean; words: string } | null }) => (said ? <p role={said.ok ? "status" : "alert"} className={cn("rounded-[10px] border px-3 py-2 text-[13px] font-semibold", said.ok ? "border-success/40 text-success" : "border-danger/40 text-danger")}>{said.words}</p> : null);
/** A press that can not be taken back asks once more, on the page. */
export function Sure({ ask, yes, onYes, children }: { ask: string; yes: string; onYes: () => void; children: ReactNode }) {
  const [on, set] = useState(false);
  return on ? <span className="flex flex-wrap items-center gap-2 text-[13px] text-foreground">{ask}<Btn strong onClick={() => { set(false); onYes(); }}>{yes}</Btn><Btn onClick={() => set(false)}>Keep it</Btn></span> : <Btn onClick={() => set(true)}>{children}</Btn>;
}
export function Bars({ rows, words }: { rows: { name: string; n: number; shown: string }[]; words: string }) {
  const top = Math.max(...rows.map((r) => r.n), 0);
  return (
    <ul className="grid gap-2" aria-label={words}>
      {rows.map((r, i) => (
        <li key={i} className="grid grid-cols-[minmax(80px,1fr)_2fr_auto] items-center gap-3 text-[13px]">
          <span className="truncate text-foreground" title={r.name}>{r.name}</span>
          <span className="h-2 overflow-hidden rounded-full bg-secondary"><span className="block h-full rounded-full bg-primary" style={{ width: `${top > 0 ? Math.max(0, (r.n / top) * 100) : 0}%` }} /></span>
          <span className="font-semibold tabular-nums text-foreground">{r.shown}</span>
        </li>
      ))}
    </ul>
  );
}
