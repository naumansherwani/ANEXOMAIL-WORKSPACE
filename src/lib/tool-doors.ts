/**
 * The doors of the company tools (SQL E290, E291, E292). Every call goes to the Rust engine only: WebTransport primary, HTTP/3 fallback,
 * each answer signed and checked before it is drawn. Nothing here holds sample data: what the engine does not answer is not shown.
 */
import { useCallback, useState } from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";

import { ApiError } from "@/lib/api";
import { rpc } from "@/lib/rpc";

export type Pack = { plan: string; label: string; features: { feat: string; words?: string }[]; limits: Record<string, unknown> };

/** What this company has, from the one package table of the database. A thing that is not in it is not drawn; no screen ever says that something is closed. */
export function usePack() {
  const q = useQuery({ queryKey: ["tools", "pack"], queryFn: () => rpc<Pack>("workspace.package", {}), staleTime: 300_000, retry: 1 });
  const names = new Set((q.data?.features ?? []).map((f) => f.feat));
  return { ...q, has: (feat: string) => names.has(feat) };
}

export type Row = Record<string, unknown>;
export function useDoor<T = Row>(door: string, input: Row = {}, on = true) {
  return useQuery<T, ApiError>({ queryKey: ["tools", door, input], queryFn: () => rpc<T>(door, input), enabled: on, retry: false, staleTime: 15_000 });
}

/** One change. The words of a refusal come from the engine and are shown as they are; after a yes every open tool screen reads again. */
export function useAct() {
  const qc = useQueryClient();
  const [said, setSaid] = useState<{ ok: boolean; words: string; code?: string } | null>(null);
  const m = useMutation<Row, ApiError, { door: string; input: Row; done: string }>({
    mutationFn: ({ door, input }) => rpc<Row>(door, input),
    onSuccess: (_, v) => { setSaid({ ok: true, words: v.done }); void qc.invalidateQueries({ queryKey: ["tools"] }); void qc.invalidateQueries({ queryKey: ["crm"] }); },
    onError: (e) => setSaid({ ok: false, words: e.message || "This could not be done right now. Please try again.", code: e.code }),
  });
  const act = useCallback((door: string, input: Row, done: string) => m.mutateAsync({ door, input, done }).catch(() => null), [m]);
  const tell = useCallback((s: { ok: boolean; words: string }) => { setSaid(s); if (s.ok) void qc.invalidateQueries({ queryKey: ["tools"] }); }, [qc]);
  return { act, busy: m.isPending, said, tell, clear: () => setSaid(null) };
}

/** A name for one write, so the same press sent twice is written once. */
export const onceId = () => crypto.randomUUID().replace(/-/g, "");
export const list = (v: unknown): Row[] => (Array.isArray(v) ? (v.filter((x) => x && typeof x === "object") as Row[]) : []);
export const str = (v: unknown) => (v == null ? "" : typeof v === "object" ? "" : String(v));
export const num = (v: unknown) => (Number.isFinite(Number(v)) && v != null && v !== "" ? Number(v) : null);
/** Money is worked out by the database and only written here; two currencies are never added together. */
export function cash(v: unknown, cur: unknown) {
  const n = num(v), c = str(cur);
  if (n == null) return "Not available";
  // one way of writing money everywhere: £210,000, and pence only when there are pence
  try { return new Intl.NumberFormat("en-GB", { style: "currency", currency: c, minimumFractionDigits: Number.isInteger(n) ? 0 : undefined }).format(n); } catch { return `${c} ${n}`.trim(); }
}
export const when = (v: unknown) => { const d = new Date(str(v)); return !str(v) || Number.isNaN(d.getTime()) ? "" : d.toLocaleString(undefined, { dateStyle: "medium", timeStyle: "short" }); };
export const day = (v: unknown) => { const d = new Date(str(v)); return !str(v) || Number.isNaN(d.getTime()) ? "" : d.toLocaleDateString(undefined, { dateStyle: "medium" }); };
/** A word of the database as a person writes it: no_answer becomes No answer. */
export const plain = (v: unknown) => { const s = str(v).replace(/[_.]+/g, " ").trim(); return s ? s[0].toUpperCase() + s.slice(1) : ""; };

/** "2027-01" as a person says it: This month, Next month, March, and the year as soon as it is another year. */
export function monthWords(v: unknown, now = new Date()) {
  const m = /^(\d{4})-(\d{2})$/.exec(str(v));
  if (!m) return "";
  const y = Number(m[1]), i = Number(m[2]) - 1, far = (y - now.getFullYear()) * 12 + i - now.getMonth();
  if (far === 0) return "This month";
  if (far === 1) return "Next month";
  return new Date(y, i, 1).toLocaleDateString("en-GB", y === now.getFullYear() ? { month: "long" } : { month: "long", year: "numeric" });
}

/**
 * The day a payment arrived, as the database can take it. The database counts its days in UTC and refuses a day that has not begun there,
 * so in the first hours of a morning east of London "today" is still tomorrow for it: then nothing is sent and it writes its own today.
 */
export function dayForServer(d: string, now: Date = new Date()): string | null {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(d)) return null;
  const ahead = d > now.toISOString().slice(0, 10), y = now.getFullYear(), m = String(now.getMonth() + 1).padStart(2, "0"), t = String(now.getDate()).padStart(2, "0");
  return ahead && d === `${y}-${m}-${t}` ? null : d;
}
