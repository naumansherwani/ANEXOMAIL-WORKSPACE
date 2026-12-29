/**
 * A note written without internet waits on this device and goes to the company the moment the connection is back.
 * Each note keeps its own name (client_id), so a note sent twice is written once. Only the person who wrote it sends it.
 */
import { useCallback, useEffect, useRef, useState } from "react";
import { useQueryClient } from "@tanstack/react-query";

import { ApiError } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { rpc } from "@/lib/rpc";

export type WaitingNote = { client_id: string; email: string; body: string; written_at: string };
const MAX = 100;
const keyOf = (who: string) => `anexo.crm.waiting-notes.${who}`;

export function readWaiting(who: string): WaitingNote[] {
  try {
    const v: unknown = JSON.parse(localStorage.getItem(keyOf(who)) ?? "[]");
    return Array.isArray(v) ? v.filter((x): x is WaitingNote => !!x && typeof x.client_id === "string" && typeof x.email === "string" && typeof x.body === "string") : [];
  } catch {
    return [];
  }
}
/** false = this device could not keep it, so the screen must not say it is kept. */
export function writeWaiting(who: string, notes: WaitingNote[]): boolean {
  try {
    if (notes.length) localStorage.setItem(keyOf(who), JSON.stringify(notes));
    else localStorage.removeItem(keyOf(who));
    return true;
  } catch {
    return false;
  }
}
/** Only a lost connection makes a note wait. A refusal of the engine is said at once. */
export const isOffline = (e: unknown) => e instanceof ApiError ? e.status === 0 || e.code === "rust_unreachable" || e.code === "network" : e instanceof TypeError;

/** Which notes stay after an answer: the written ones leave, a refused one stays with its reason. */
export function afterSync(sent: WaitingNote[], answer: { notes?: { client_id?: string; ok?: boolean; error?: string; message?: string }[] }) {
  const ok = new Set((answer.notes ?? []).filter((n) => n.ok).map((n) => n.client_id));
  return sent.filter((n) => !ok.has(n.client_id));
}

export function useWaitingNotes(onSent: (n: number) => void) {
  const told = useRef(onSent);
  told.current = onSent;
  const { session } = useAuth(), who = session?.user.id ?? "", qc = useQueryClient();
  const [notes, setNotes] = useState<WaitingNote[]>([]);
  useEffect(() => setNotes(who ? readWaiting(who) : []), [who]);
  const send = useCallback(async () => {
    const now = who ? readWaiting(who) : [];
    if (!now.length) return;
    try {
      const left = afterSync(now, await rpc("crm.notes.sync", { notes: now }));
      const names = new Set(now.map((n) => n.client_id));
      const next = [...left, ...readWaiting(who).filter((n) => !names.has(n.client_id))];
      writeWaiting(who, next); setNotes(next);
      if (left.length < now.length) told.current(now.length - left.length);
      if (left.length < now.length) void qc.invalidateQueries({ queryKey: ["tools"] });
    } catch { /* still without a connection: the notes wait */ }
  }, [who, qc]);
  useEffect(() => {
    void send();
    const on = () => void send();
    window.addEventListener("online", on);
    return () => window.removeEventListener("online", on);
  }, [send]);
  return {
    notes,
    send,
    keep: (n: WaitingNote) => { const next = [...readWaiting(who), n]; if (!who || next.length > MAX || !writeWaiting(who, next)) return false; setNotes(next); return true; },
    drop: (id: string) => { const next = readWaiting(who).filter((n) => n.client_id !== id); writeWaiting(who, next); setNotes(next); },
  };
}
