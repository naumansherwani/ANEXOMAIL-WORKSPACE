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
