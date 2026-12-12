/**
 * ORG-S3 (12 Dec 2026, checklist ORG-134): Who was who. The people and their roles as they were on a past day, from the append-only member history (E224).
 * E232 (ORG-166): each line also says who set it, when an Organisation door made the change; otherwise it says it was not recorded. No name is ever invented.
 */
import { useState } from "react";

import { Chip, SectionTitle } from "@/components/app/org/OrgBits";
import { Button } from "@/components/ui/button";
import { useMembersAsOf } from "@/lib/org";
import { setByWords } from "@/lib/org-ledger-pure";

const today = () => {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
};

export function WhoWasWhoSection() {
  const [day, setDay] = useState(today());
  const asOf = useMembersAsOf();
  const show = () => {
    if (!day) return;
    asOf.mutate({ at: new Date(`${day}T23:59:59.999`).toISOString() });
  };
  const d = asOf.data;
  const before = d && (!d.known_since || new Date(d.as_of).getTime() < new Date(d.known_since).getTime());
  return (
    <section className="mt-10">
      <SectionTitle
        title="Who was who"
        hint="See your people and their roles as they were on any past day. Changes are recorded as they happen and can not be rewritten."
      />
      <div className="ax-plane rounded-2xl p-ax-5">
        <div className="flex flex-wrap items-center gap-3">
          <label htmlFor="who-day" className="text-[13px] font-semibold text-foreground">
            Day
          </label>
          <input
            id="who-day"
            type="date"
            value={day}
            max={today()}
            onChange={(e) => setDay(e.target.value)}
            className="ax-tap min-h-9 rounded-xl border border-border bg-card px-3 text-sm text-foreground"
          />
          <Button className="ax-tap" disabled={!day || asOf.isPending} onClick={show}>
            {asOf.isPending ? "Looking…" : "Show people"}
          </Button>
        </div>
        <div className="mt-ax-4" role="status">
          {!d && !asOf.error && <p className="ax-caption text-muted-foreground">Pick a day and press Show people.</p>}
          {asOf.error && (
            <p className="ax-caption text-muted-foreground">
              {asOf.error.status === 403 ? "Only a workspace owner or admin can see who was who. Ask your owner." : "We could not load that day. Try again."}
            </p>
          )}
          {d && before && <p className="ax-caption text-muted-foreground">Nobody was recorded on this day. Your organisation did not exist yet.</p>}
          {d && !before && (
            <>
              <p className="text-[13px] font-bold text-foreground">On {day}</p>
              {d.members.length === 0 ? (
                <p className="ax-caption mt-1 text-muted-foreground">Nobody was a member on this day.</p>
              ) : (
                <ul className="mt-ax-2 space-y-1.5">
                  {d.members.map((m) => (
                    <li key={m.user_id} className="flex flex-wrap items-center gap-2 rounded-xl border border-border px-ax-3 py-ax-2">
                      <span className="min-w-0 break-words text-[13px] font-semibold text-foreground">{m.email ?? m.user_id}</span>
                      {m.role && <Chip>{m.role}</Chip>}
                      <Chip tone={m.active ? "good" : "quiet"}>{m.active ? "active" : (m.status ?? "removed")}</Chip>
                      <span className="ax-caption ml-auto text-right text-muted-foreground">
                        since {new Date(m.since).toLocaleDateString()}
                        {setByWords(m) && <span className="block break-words">{setByWords(m)}</span>}
                      </span>
                    </li>
                  ))}
                </ul>
              )}
            </>
          )}
        </div>
      </div>
    </section>
  );
}
