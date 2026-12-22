/** AW-PQC N4: the ONE lock switch of New email (approved demo v3), Business Premium and Business Max only. Plain words, no technology word. */
import { Lock } from "lucide-react";
import { LOCK_CHOICES, type LockChoice } from "@/lib/compose-lock";

export function LockSwitch({ value, fixed, onChange }: { value: LockChoice; fixed: boolean; onChange: (v: LockChoice) => void }) {
  const hint = LOCK_CHOICES.find((c) => c.id === value)?.hint ?? "";
  return (
    <div className="flex flex-wrap items-center gap-2" data-testid="compose-lock">
      <Lock className="size-3 text-muted-foreground" aria-hidden="true" />
      <label htmlFor="compose-lock-pick" className="sr-only">Lock this mail</label>
      <select
        id="compose-lock-pick"
        value={value}
        disabled={fixed}
        onChange={(e) => onChange(e.target.value as LockChoice)}
        className="min-h-8 rounded-lg border border-border bg-background px-2 text-[11px] text-foreground"
      >
        {LOCK_CHOICES.map((c) => (
          <option key={c.id} value={c.id}>{c.label}</option>
        ))}
      </select>
      <span className="text-[11px] text-muted-foreground">{fixed ? "Your company locks every mail." : hint}</span>
    </div>
  );
}
