import { useEffect, useState } from "react";

import { BASIC_PRO_LINE } from "@/lib/basic-pro-skin-pure";
import { dashClockParts } from "@/lib/dash-clock-pure";
import { use12h, useClockPref, zoneCity } from "@/lib/timeFormat";

/**
 * Dashboard clock of the Basic look (demo v3, approved by his word 16 Dec 2026 07:29).
 * The Founder idea (big time, date, city) in its OWN Basic design: one glass card, indigo side bar,
 * the red live dot of the calendar clock. No seconds and no line under the time (his 07:06 word).
 * It sits where the New email button was; New email stays in Quick actions and on the Mail page.
 * The calendar clock (TimeBar LiveClock) is a different component and is not touched.
 */
export function DashClock() {
  useClockPref(); // follow Auto / 12h / 24h at once
  const [now, setNow] = useState<Date | null>(null);
  useEffect(() => {
    setNow(new Date());
    // the minute changes at most once a minute; a 5 s tick keeps it true without a per-second redraw
    const id = window.setInterval(() => setNow(new Date()), 5_000);
    return () => window.clearInterval(id);
  }, []);
  if (!now) return <div className="h-[104px] w-[220px] shrink-0" aria-hidden />;
  const { city, iana } = zoneCity();
  const p = dashClockParts(now, use12h(), city);
  const line = BASIC_PRO_LINE.basic;
  return (
    <div
      role="timer"
      aria-label={`${p.time}${p.period ? ` ${p.period}` : ""}, ${p.date}, ${p.zone}`}
      title={iana}
      data-testid="dash-clock"
      className="relative flex min-w-0 shrink-0 flex-col gap-2 rounded-[18px] border py-3.5 pl-[22px] pr-[18px] text-foreground max-md:self-start"
      style={{
        borderColor: "color-mix(in srgb, var(--primary) 26%, transparent)",
        background: "linear-gradient(160deg, color-mix(in srgb, var(--primary) 14%, transparent), var(--card) 55%)",
        boxShadow: "inset 0 1px 0 rgba(255,255,255,.06), 0 18px 40px -22px color-mix(in srgb, var(--primary) 70%, transparent)",
      }}
    >
      <span
        aria-hidden
        className="absolute bottom-3.5 left-0 top-3.5 w-1 rounded-r"
        style={{ background: `linear-gradient(180deg, ${line.to}, ${line.from}, ${line.mid})` }}
      />
      <span className="flex items-baseline gap-1.5 font-light tabular-nums leading-none tracking-[-0.03em] text-[clamp(36px,4.8vw,56px)]">
        {p.time}
        {p.period ? (
          <span className="text-[0.24em] font-bold tracking-[0.16em] opacity-85" style={{ color: line.to }}>
            {p.period}
          </span>
        ) : null}
      </span>
      <span className="flex flex-wrap items-center gap-2.5 text-[12px] font-medium text-muted-foreground">
        <span className="size-[7px] rounded-full bg-red-500 motion-safe:animate-pulse" aria-hidden />
        <b className="font-semibold text-foreground">{p.date}</b>
        <span>{p.zone}</span>
      </span>
    </div>
  );
}
