import { useEffect, useState } from "react";

import { dashClockParts } from "@/lib/dash-clock-pure";
import { PREMIUM_COPPER, PREMIUM_HEADING_FAMILY } from "@/lib/premium-skin-pure";
import { use12h, useClockPref, zoneCity } from "@/lib/timeFormat";

/**
 * Dashboard clock of the Business Premium look (demo v5, approved by his word 17 Dec 2026 04:07).
 * The structure of the approved Basic clock (glass card, side bar, big hour and minute with AM or PM, live dot, date, city and GMT;
 * no seconds, no line under the time) in its OWN Premium design: copper side bar, serif numerals, copper AM or PM, a pulsing copper
 * dot, a copper glow under the card. It sits where the New email button was; New email stays in Quick actions and on the Mail page.
 */
export function PremiumDashClock() {
  useClockPref(); // follow Auto / 12h / 24h at once
  const [now, setNow] = useState<Date | null>(null);
  useEffect(() => {
    setNow(new Date());
    const id = window.setInterval(() => setNow(new Date()), 5_000);
    return () => window.clearInterval(id);
  }, []);
  if (!now) return <div className="h-[104px] w-[220px] shrink-0" aria-hidden />;
  const { city, iana } = zoneCity();
  const p = dashClockParts(now, use12h(), city);
  const c = PREMIUM_COPPER;
  return (
    <div
      role="timer"
      aria-label={`${p.time}${p.period ? ` ${p.period}` : ""}, ${p.date}, ${p.zone}`}
      title={iana}
      data-testid="premium-dash-clock"
      className="relative flex min-w-0 shrink-0 flex-col gap-2 rounded-[18px] border py-3.5 pl-[26px] pr-[22px] text-foreground max-md:self-start"
      style={{
        borderColor: "rgba(207,122,69,.32)",
        background: "linear-gradient(160deg, rgba(207,122,69,.13), rgba(19,21,23,.92) 55%)",
        boxShadow: "inset 0 1px 0 rgba(255,255,255,.06), 0 18px 40px -22px rgba(207,122,69,.7)",
      }}
    >
      <span
        aria-hidden
        className="absolute bottom-3.5 left-0 top-3.5 w-[3px] rounded-r"
        style={{ background: `linear-gradient(180deg, ${c.light}, ${c.core}, ${c.deep})` }}
      />
      <span
        className="flex items-baseline gap-2 tabular-nums leading-[.9] tracking-[-0.01em] text-[clamp(44px,5.4vw,64px)]"
        style={{ fontFamily: PREMIUM_HEADING_FAMILY, fontWeight: 500, color: "#F7F2EC" }}
      >
        {p.time}
        {p.period ? (
          <span className="font-sans text-[11px] font-bold tracking-[0.18em]" style={{ color: c.light }}>
            {p.period}
          </span>
        ) : null}
      </span>
      <span className="flex flex-wrap items-center gap-2.5 text-[12px] font-medium text-muted-foreground">
        <span className="axpm-dot size-[7px] rounded-full" style={{ background: c.core }} aria-hidden />
        <b className="font-semibold text-foreground">{p.date}</b>
        <span>{p.zone}</span>
      </span>
    </div>
  );
}
