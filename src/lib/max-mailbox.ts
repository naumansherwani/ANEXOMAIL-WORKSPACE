/**
 * Business Max mailbox (his 23 Dec 2026 00:05 word: demo v3 APPROVED; every older package feature stays intact).
 * Pure select rules plus the Rust doors of the Max-only parts. Never used on another package.
 */
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";

import { rpc } from "@/lib/rpc";
import type { MailLabel, ThreadListItem } from "@/lib/mail";

export type MaxSelect = "all" | "none" | "read" | "unread" | "starred" | "unstarred";

export const MAX_SELECT_OPTIONS: { id: MaxSelect; label: string }[] = [
  { id: "all", label: "All" },
  { id: "none", label: "None" },
  { id: "read", label: "Read" },
  { id: "unread", label: "Unread" },
  { id: "starred", label: "Starred" },
  { id: "unstarred", label: "Unstarred" },
];

/** Which rows a select-menu choice picks (pure). */
export function pickIds(threads: readonly ThreadListItem[], how: MaxSelect): string[] {
  const keep = (t: ThreadListItem): boolean => {
    switch (how) {
      case "all":
        return true;
      case "none":
        return false;
      case "read":
        return !t.unread;
      case "unread":
        return t.unread;
      case "starred":
        return t.starred;
      case "unstarred":
        return !t.starred;
    }
  };
  return threads.filter(keep).map((t) => t.id);
}

/** The state of the box above the list (pure). */
export function boxState(selected: number, total: number): "none" | "some" | "all" {
  if (selected <= 0 || total <= 0) return "none";
  return selected >= total ? "all" : "some";
}

export function selectedWords(n: number): string {
  return n === 1 ? "1 selected" : `${n} selected`;
}

/** New-mail count per category for the chips (pure). */
export function newByCategory(threads: readonly ThreadListItem[]): Record<string, number> {
  const out: Record<string, number> = {};
  for (const t of threads) {
    if (!t.unread) continue;
    const c = t.category ?? "primary";
    out[c] = (out[c] ?? 0) + 1;
  }
  return out;
}

/** The same label-name rule the server checks (pure); null = fine, else the plain reason. */
export function labelNameProblem(raw: string): string | null {
  const n = raw.trim().split(/\s+/).join(" ");
  if (!n) return "Please type a label name.";
  if ([...n].length > 40) return "A label name can be up to 40 characters.";
  if (/[\u0000-\u001f\u007f,()*"\\<>]/.test(n)) return "A label name can use letters, numbers, spaces and - _ . & only.";
  return null;
}

export function useMaxMarkRead() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (v: { ids: string[]; unread?: boolean }) =>
      rpc<{ ok: boolean; count: number }>("mail.max.read", { ids: v.ids.slice(0, 200), unread: Boolean(v.unread) }),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["mail"] }),
  });
}

export function useMaxLabelDoor() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (v: { op: "create" | "rename" | "delete"; id?: string; name?: string }) =>
      rpc<{ ok?: boolean; label?: MailLabel }>(`mail.max.labels.${v.op}`, { id: v.id, name: v.name }),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["mail"] }),
  });
}

/* ---------------------------------------------------------------------------------------------------------------------------
 * E263 (approved demo v3): Important and Purchases marks, the "N new" counts, Manage subscriptions. Rust doors only.
 * ------------------------------------------------------------------------------------------------------------------------ */
export type MaxCounts = {
  ok: boolean;
  new: { primary: number; promotions: number; updates: number; people: number };
  purchases: number;
  important: number;
  subscriptions: number;
};

export type MaxSubscription = { id: string; sender: string; name: string | null; mails: number; last_seen: string };

export function useMaxCounts(enabled: boolean) {
  return useQuery<MaxCounts, ApiError>({
    queryKey: ["mail", "max", "counts"],
    queryFn: () => rpc<MaxCounts>("mail.max.counts", {}),
    enabled,
    refetchInterval: 30_000,
    retry: 1,
  });
}

export function useMaxSubs(enabled: boolean) {
  return useQuery<{ ok: boolean; subscriptions: MaxSubscription[] }, ApiError>({
    queryKey: ["mail", "max", "subs"],
    queryFn: () => rpc<{ ok: boolean; subscriptions: MaxSubscription[] }>("mail.max.subs", {}),
    enabled,
    retry: 1,
  });
}

export function useMaxUnsubscribe() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (id: string) => rpc<{ ok: boolean; link?: string; sender?: string }>("mail.max.unsubscribe", { id }),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["mail"] }),
  });
}

export function useMaxFlag() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (v: { ids: string[]; flag: "important" | "purchase"; on: boolean }) =>
      rpc<{ ok: boolean; count: number }>("mail.max.flag", { ids: v.ids.slice(0, 200), flag: v.flag, on: v.on }),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["mail"] }),
  });
}

/** An unsubscribe link may only ever be an https address (the same rule E263 keeps); anything else is never opened. */
export function safeUnsubLink(link: string | undefined | null): string | null {
  if (!link) return null;
  try {
    const u = new URL(link);
    return u.protocol === "https:" && !u.username && !u.password ? u.toString() : null;
  } catch {
    return null;
  }
}

/** "38 new" on a section tab (pure): nothing below 1, "99+" above 99. */
export function newWords(n: number | undefined): string | null {
  if (!n || n < 1) return null;
  return n > 99 ? "99+ new" : `${n} new`;
}

/** A row is a locked mail when its preview is the start of a locked block (pure). */
export function isLockedPreview(snippet: string | null | undefined): boolean {
  return /-----BEGIN PGP MESSAGE-----/.test(snippet ?? "");
}

/** Demo v3 rail tile colours (Max palette), one pair per folder. */
export const MAX_TILE: Record<string, [string, string]> = {
  inbox: ["#F0654D", "#C23B2A"],
  starred: ["#E8A23A", "#BD7A12"],
  snoozed: ["#E89A3A", "#B5701A"],
  sent: ["#2FA6C9", "#1B7491"],
  drafts: ["#B35CE0", "#8036B0"],
  purchases: ["#27B28A", "#17806B"],
  important: ["#F0A04D", "#C2702A"],
  scheduled: ["#2BB5B0", "#1B827E"],
  allmail: ["#6C7BF2", "#4651C4"],
  assigned: ["#27B28A", "#17806B"],
  waiting: ["#6C7BF2", "#4651C4"],
  archive: ["#5BBF5A", "#3B8D3A"],
  spam: ["#E2557B", "#B02F55"],
  trash: ["#7A68F0", "#5143C2"],
};

/** Demo v3 tabs above the list: All, Unread, Locked, With files (pure). */
export type MaxTab = "all" | "unread" | "locked" | "files";

export const MAX_TABS: { id: MaxTab; label: string }[] = [
  { id: "all", label: "All" },
  { id: "unread", label: "Unread" },
  { id: "locked", label: "Locked" },
  { id: "files", label: "With files" },
];

export function filterMaxTab(threads: ThreadListItem[] | undefined, tab: MaxTab): ThreadListItem[] | undefined {
  if (!threads || tab === "all") return threads;
  if (tab === "unread") return threads.filter((t) => t.unread);
  if (tab === "locked") return threads.filter((t) => isLockedPreview(t.snippet));
  return threads.filter((t) => t.has_attachments);
}

/** Demo v3 pool words: what the company used out of its 250 TB (pure). The bar never shows more than full. */
export const MAX_POOL_BYTES = 250e12;
/** One step of the storage bar: 1 percent of the 250 TB pool = 2.5 TB (decimal, like the card). */
export const POOL_STEP_BYTES = MAX_POOL_BYTES / 100;

export function poolPercent(usedBytes: number | undefined): number {
  // his 23 Dec 04:36 word: the bar moves only in whole steps of 1 percent; 1 percent = 2.5 TB of the 250 TB pool
  if (typeof usedBytes !== "number" || !Number.isFinite(usedBytes) || usedBytes <= 0) return 0;
  return Math.min(100, Math.floor(usedBytes / POOL_STEP_BYTES));
}
