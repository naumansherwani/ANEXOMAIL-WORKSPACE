// S5 TWO-ID: the pure rules of the Account page section "Sign-in names" (no React, tested with bun).
import type { SignInNames } from "@/lib/account-doors";

export type SignInNameLine = { address: string; note: string; removable: boolean };
export type SignInNamesView = { rows: SignInNameLine[]; activeId: string | null; canAdd: boolean; candidates: string[]; hint: string | null };

export const NOTE_COMPANY = "Company address";
export const NOTE_PRIMARY = "Always on";

/** The lines of the section: the company address FIRST once it is added (his 15 Dec 2026 word), name@anexomail.com below it, always on. */
export function signInNamesView(data: SignInNames | null, sessionEmail: string): SignInNamesView {
  const primary = (data?.primary || sessionEmail || "").toLowerCase();
  const rows: SignInNameLine[] = [];
  const active = data?.active ? data.active.toLowerCase() : null;
  const activeRow = active ? (data?.names ?? []).find((n) => n.state === "active" && n.address.toLowerCase() === active) : undefined;
  if (active) rows.push({ address: active, note: NOTE_COMPANY, removable: Boolean(activeRow) });
  if (primary) rows.push({ address: primary, note: NOTE_PRIMARY, removable: false });
  const candidates = active ? [] : (data?.candidates ?? []).map((c) => c.toLowerCase());
  return {
    rows,
    activeId: activeRow?.id ?? null,
    canAdd: !active && Boolean(data?.can_add) && candidates.length > 0,
    candidates,
    hint: active ? null : (data?.add_hint ?? null),
  };
}
