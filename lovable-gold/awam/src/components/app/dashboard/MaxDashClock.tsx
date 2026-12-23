import { useEffect, useState } from "react";

import { dashClockParts } from "@/lib/dash-clock-pure";
import { MAX_CLOCK, MAX_CLOCK_FONT_URL } from "@/lib/max-skin-pure";
import { use12h, useClockPref, zoneCity } from "@/lib/timeFormat";

/**
 * Dashboard clock of the Business Max look (demo approved by his word 23 Dec 2026 05:02): glass card, sapphire, ice and amber side bar,
 * big hour and minute with AM or PM, a pulsing sky dot, date, city and GMT; no seconds. Its own design, shared with no other package.
 * It sits where the New email button was; New email stays in Quick actions and on the Mail page.
 */
export function MaxDashClock({ compact = false }: { compact?: boolean }) {
  useClockPref(); // follow Auto / 12h / 24h at once
  const [now, setNow] = useState<Date | null>(null);
  useEffect(() => {
    setNow(new Date());
    const id = window.setInterval(() => setNow(new Date()), 5_000);
    return () => window.clearInterval(id);
  }, []);
  if (!now) return <div className={compact ? "h-[44px] w-[260px] shrink-0" : "h-[104px] w-[220px] shrink-0"} aria-hidden />;
  const { city, iana } = zoneCity();
  const p = dashClockParts(now, use12h(), city);
  const c = MAX_CLOCK;
  if (compact) {
    // Business Max dashboard (his 23:08 word "EK LINE MAIN"): time, date and city on one short row beside the greeting.
    return (
      <div
        role="timer"
        aria-label={`${p.time}${p.period ? ` ${p.period}` : ""}, ${p.date}, ${p.zone}`}
        title={iana}
        data-testid="max-dash-clock"
        data-ax-clock-compact=""
        className="flex min-w-0 shrink-0 items-center gap-3 rounded-full border px-4 py-2 text-foreground"
        style={{ borderColor: "rgba(95,168,255,.30)", background: "rgba(7,14,32,.55)" }}
      >
        <link rel="stylesheet" href={MAX_CLOCK_FONT_URL} data-max-clock-font="1" />
        <span data-ax-clock-dot="" className="size-[7px] rounded-full" style={{ background: c.sky }} aria-hidden />
        <span
          className="flex items-baseline gap-1 tabular-nums text-[20px] leading-none tracking-[-0.01em]"
          style={{ fontFamily: '"Space Grotesk", Inter, system-ui, sans-serif', fontWeight: 600, color: "#F2F7FF" }}
        >
          {p.time}
          {p.period ? <span className="font-sans text-[10px] font-bold tracking-[0.16em]" style={{ color: c.ice }}>{p.period}</span> : null}
        </span>
        <span className="h-4 w-px bg-border" aria-hidden />
        <span className="whitespace-nowrap text-[12.5px] text-muted-foreground"><b className="font-semibold text-foreground">{p.date}</b> · {p.zone}</span>
      </div>
    );
  }
  return (
    <div
      role="timer"
      aria-label={`${p.time}${p.period ? ` ${p.period}` : ""}, ${p.date}, ${p.zone}`}
      title={iana}
      data-testid="max-dash-clock"
      className="relative flex min-w-0 shrink-0 flex-col gap-2 rounded-[18px] border py-3.5 pl-[26px] pr-[22px] text-foreground max-md:self-start"
      style={{
        borderColor: "rgba(95,168,255,.34)",
        background: "linear-gradient(160deg, rgba(47,111,208,.20), rgba(7,14,32,.90) 58%)",
        boxShadow: "inset 0 1px 0 rgba(255,255,255,.07), 0 18px 40px -22px rgba(95,168,255,.75)",
      }}
    >
      {/* the numerals of the approved demo; loaded only where the Max clock is drawn */}
      <link rel="stylesheet" href={MAX_CLOCK_FONT_URL} data-max-clock-font="1" />
      <span
        aria-hidden
        className="absolute bottom-3.5 left-0 top-3.5 w-[3px] rounded-r"
        style={{ background: `linear-gradient(180deg, ${c.ice}, ${c.core}, ${c.amber})` }}
      />
      <span
        className="flex items-baseline gap-2 tabular-nums leading-[.9] tracking-[-0.02em] text-[clamp(44px,5.4vw,62px)]"
        style={{ fontFamily: '"Space Grotesk", Inter, system-ui, sans-serif', fontWeight: 600, color: "#F2F7FF" }}
      >
        {p.time}
        {p.period ? (
          <span className="font-sans text-[11px] font-bold tracking-[0.18em]" style={{ color: c.ice }}>
            {p.period}
          </span>
        ) : null}
      </span>
      <span className="flex flex-wrap items-center gap-2.5 text-[12px] font-medium text-muted-foreground">
        <span data-ax-clock-dot="" className="size-[7px] rounded-full" style={{ background: c.sky }} aria-hidden />
        <b className="font-semibold text-foreground">{p.date}</b>
        <span>{p.zone}</span>
      </span>
    </div>
  );
}
