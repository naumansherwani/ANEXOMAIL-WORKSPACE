import { useEffect, useState } from "react";

import { detectPlace } from "@/lib/max-time-place";

type Now = { hour: string; minute: string; period: string; date: string; place: string; offset: string };

/** The visitor's own time, date, city and country, from the visitor's own device. Nothing is asked and nothing is sent. */
export function readNow(d: Date, zone: string): Now {
  const p = new Intl.DateTimeFormat(undefined, { hour: "numeric", minute: "2-digit" }).formatToParts(d);
  const v = (k: string) => p.find((x) => x.type === k)?.value ?? "";
  const o = -d.getTimezoneOffset();
  const a = Math.abs(o);
  const at = detectPlace(zone, null);
  return {
    hour: v("hour"),
    minute: v("minute"),
    period: v("dayPeriod").toUpperCase(),
    date: d.toLocaleDateString("en-GB", { weekday: "long", day: "numeric", month: "long" }),
    place: [at.city, at.area].filter((x, i, all) => x && all.indexOf(x) === i).join(", "),
    offset: `GMT${o < 0 ? "-" : "+"}${Math.floor(a / 60)}${a % 60 ? `:${String(a % 60).padStart(2, "0")}` : ""}`,
  };
}

export function VisitorClock() {
  const [now, setNow] = useState<Now | null>(null);
  useEffect(() => {
    const tick = () => setNow(readNow(new Date(), Intl.DateTimeFormat().resolvedOptions().timeZone || ""));
    tick();
    const id = window.setInterval(tick, 5000);
    return () => window.clearInterval(id);
  }, []);
  return (
    <div className="aw-clock" role="timer" aria-label="Your local time" style={now ? undefined : { visibility: "hidden" }}>
      <b>
        {now ? `${now.hour}:${now.minute}` : "0:00"}
        {now?.period ? <small>{now.period}</small> : null}
      </b>
      <span>{now?.date ?? "Today"}</span>
      <span>{now ? [now.place, now.offset].filter(Boolean).join(", ") : "GMT"}</span>
    </div>
  );
}
