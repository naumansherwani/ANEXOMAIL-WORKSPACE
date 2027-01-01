/**
 * The two questions of Create your workspace (SQL E303, his 1 Jan 2027 11:59 word), kept easy by his 13:34 word: one is answered already, the other may stay empty, and none of them
 * stops the payment. The steps of the people and the packages that hold them come out of the database, nothing is typed here.
 */
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { fitsBetter, peopleWords, type PeopleStep } from "@/lib/signup-flow";

const CHOICE = "flex min-h-11 cursor-pointer items-start gap-3 rounded-lg border p-3.5 transition-colors focus-within:ring-2 focus-within:ring-primary";
const on = (yes: boolean) => (yes ? "border-primary bg-primary/5" : "border-border hover:border-primary/60");

export function DomainQuestion({ own, onOwn, domain, onDomain, problem }: { own: boolean; onOwn: (v: boolean) => void; domain: string; onDomain: (v: string) => void; problem: string | null }) {
  return (
    <fieldset data-a className="space-y-2">
      <legend className="pb-1 text-[13px] font-semibold text-foreground">Does your company have its own domain?</legend>
      <label className={`${CHOICE} ${on(!own)}`}>
        <input type="radio" name="cw-domain-way" className="mt-0.5 size-4 accent-[#2563eb]" checked={!own} onChange={() => onOwn(false)} />
        <span className="min-w-0 text-sm text-foreground">
          Not now, start with an @anexomail.com address
          <span className="mt-0.5 block text-[12px] text-muted-foreground">You can add your own domain any day.</span>
        </span>
      </label>
      <label className={`${CHOICE} ${on(own)}`}>
        <input type="radio" name="cw-domain-way" className="mt-0.5 size-4 accent-[#2563eb]" checked={own} onChange={() => onOwn(true)} />
        <span className="min-w-0 text-sm text-foreground">
          Yes, we have one
          <span className="mt-0.5 block text-[12px] text-muted-foreground">We show you step by step how to connect it, right after your account opens.</span>
        </span>
      </label>
      {own ? (
        <div className="space-y-1.5 pt-1">
          <Label htmlFor="cw-domain" className="text-[13px] font-semibold">Your domain</Label>
          <Input id="cw-domain" className="h-11" required maxLength={300} autoComplete="off" autoCapitalize="none" spellCheck={false} inputMode="url" placeholder="yourcompany.com" value={domain} onChange={(e) => onDomain(e.target.value)} aria-invalid={problem ? true : undefined} aria-describedby="cw-domain-why" />
          <p id="cw-domain-why" role={problem ? "alert" : undefined} className={`text-[12px] ${problem ? "text-destructive" : "text-muted-foreground"}`}>
            {problem ?? "The name behind the @ of your company. Nothing changes there until you connect it yourself."}
          </p>
        </div>
      ) : (
        <p className="text-[12px] text-muted-foreground">We do not sell domains. You can buy one from any domain company, for example Namecheap, and connect it here.</p>
      )}
    </fieldset>
  );
}

export function PeopleQuestion({ steps, plan, planLabel, value, onValue, onPlan }: { steps: readonly PeopleStep[]; plan: string; planLabel: string; value: number | null; onValue: (n: number | null) => void; onPlan: (plan: string) => void }) {
  if (steps.length === 0) return null;
  const hint = fitsBetter(steps, plan, value);
  return (
    <fieldset data-a>
      <legend className="pb-2 text-[13px] font-semibold text-foreground">
        How many people will use it? <span className="font-normal text-muted-foreground">(optional)</span>
      </legend>
      <div className="flex flex-wrap gap-2">
        {steps.map((s) => (
          <button key={s.plan} type="button" aria-pressed={value === s.people} onClick={() => onValue(value === s.people ? null : s.people)} className={`min-h-11 rounded-full border px-4 text-sm text-foreground ${on(value === s.people)}`}>
            {peopleWords(s)}
          </button>
        ))}
      </div>
      <div aria-live="polite">
        {hint && (
          <div className="mt-3 flex flex-wrap items-center gap-x-4 gap-y-2 rounded-lg border border-border p-3.5">
            <p className="min-w-0 flex-1 basis-56 text-[13px] text-foreground">
              {planLabel} holds up to {hint.holds.toLocaleString("en-GB")} people. For your team, {hint.better.label} fits.
            </p>
            <button type="button" onClick={() => onPlan(hint.better.plan)} className="min-h-11 text-sm font-semibold text-foreground underline underline-offset-4">
              Change to {hint.better.label}
            </button>
          </div>
        )}
      </div>
    </fieldset>
  );
}
