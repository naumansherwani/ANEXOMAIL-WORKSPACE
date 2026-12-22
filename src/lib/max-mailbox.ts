/**
 * Business Max mailbox (his 23 Dec 2026 00:05 word: demo v3 APPROVED; every older package feature stays intact).
 * Pure select rules plus the Rust doors of the Max-only parts. Never used on another package.
 */
import { useMutation, useQueryClient } from "@tanstack/react-query";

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
