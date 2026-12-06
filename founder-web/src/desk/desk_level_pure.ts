/** T1: the level line of the account menu. Pure rules only; the signed answer of POST /desk/v1/level/me is verified by the kernel (Ed25519 AND ML-DSA-65) before it reaches this file. */
export type LevelWord = "executive" | "executive_lead" | "chairman";
export interface LevelView { level: LevelWord; label: string; line: string }
export type LevelState = { k: "checking" } | { k: "ok"; v: LevelView } | { k: "no" };

/** Plain words, one sentence of what the level lets you do. The word and the sentence are ours; the door's own label is never drawn. */
export const LEVEL_WORDS: Record<LevelWord, { label: string; line: string }> = {
  chairman: { label: "Chairman", line: "Full access: the Security Vault, the connection window and your team." },
  executive_lead: { label: "Executive Lead", line: "Sees every queue, assigns cases and reads reports." },
  executive: { label: "Executive", line: "Works the cases of your own queue." },
};
export const LEVEL_NO = { title: "Level not shown", line: "We could not confirm your level just now.", retry: "Try again" } as const;
export const LEVEL_CHECKING = "Checking your level...";
export const LEVEL_TIP = "Confirmed by a signed answer from the Command Center OS";

/** Fails closed: anything but an exact ok answer with a known level word gives null and no level is shown. */
export function parseLevel(j: unknown): LevelView | null {
  const o = j as { why?: unknown; level?: unknown } | null;
  if (!o || typeof o !== "object" || o.why !== "ok" || typeof o.level !== "string") return null;
  if (!Object.prototype.hasOwnProperty.call(LEVEL_WORDS, o.level)) return null;
  const level = o.level as LevelWord;
  return { level, label: LEVEL_WORDS[level].label, line: LEVEL_WORDS[level].line };
}
export const LEVEL_CSS = `.dsk-lv{margin:8px 0 6px}.dsk-lv .lvc{display:inline-flex;align-items:center;gap:6px;padding:4px 12px;border-radius:999px;background:rgba(111,166,242,.2);font-size:13px;font-weight:600}.dsk-lv .lvc svg{width:14px;height:14px;fill:none;stroke:currentColor;stroke-width:2.4;stroke-linecap:round;stroke-linejoin:round}.dsk-lv .lvc.no{background:rgba(240,180,80,.16);color:#f0c27a}.dsk-lv .lvs{display:block;margin-top:6px;color:var(--mute);font-size:13px}.dsk-lv .sk{display:inline-block;width:150px;height:24px;border-radius:999px;background:linear-gradient(90deg,rgba(157,184,234,.12),rgba(157,184,234,.28),rgba(157,184,234,.12));background-size:200% 100%}@media (prefers-reduced-motion:no-preference){.dsk-lv .sk{animation:dsklv 1.6s ease-in-out infinite}}@keyframes dsklv{0%{background-position:0 0}100%{background-position:-200% 0}}`;
