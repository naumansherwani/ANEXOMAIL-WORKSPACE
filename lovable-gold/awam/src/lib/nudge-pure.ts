export type Nudge = { thread_id: string; subject: string; to?: string[] | null; sent_at: string; days: number };

export function nudgeWords(n: Nudge): string {
  const to = n.to?.[0] ?? "";
  const more = (n.to?.length ?? 0) > 1 ? ` and ${(n.to?.length ?? 1) - 1} more` : "";
  return `No reply for ${n.days} ${n.days === 1 ? "day" : "days"}${to ? ` from ${to}${more}` : ""}`;
}
