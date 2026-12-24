import { Link } from "@tanstack/react-router";
import { useEffect, useMemo, useState, type ReactNode } from "react";

import { useLocale } from "@/lib/i18n";
import { useMaxDay } from "@/lib/max-day";
import {
  LINE_RULES,
  crestSize,
  crestTitle,
  daySentence,
  domainWords,
  dots,
  hourLabels,
  joinedScript,
  linePos,
  localHour,
  meetingBars,
  type CrestSize,
  type MaxDay,
} from "@/lib/max-day-pure";
import { MAX_CLOCK } from "@/lib/max-skin-pure";
import { use12h, useClockPref, zoneCity } from "@/lib/timeFormat";

/**
 * The top of the Business Max dashboard (demo v2 approved by his word 24 Dec 2026 00:17): the greeting and the approved clock, the company's own name in big letters,
 * and "Your day" on one line with real marks. Business Max only; no other package draws it.
 */
const FONT_URL = "https://fonts.googleapis.com/css2?family=Montserrat:wght@600&display=swap";
const WORK_GREEN = "#27B28A";
const LINE = "rgba(95,168,255,.18)";

const SIZE: Record<CrestSize, string> = {
  s: "text-[clamp(28px,4.6vw,56px)] tracking-[.18em]",
  m: "text-[clamp(24px,3.4vw,42px)] tracking-[.18em]",
  l: "text-[clamp(20px,2.6vw,32px)] tracking-[.14em]",
  x: "text-[clamp(17px,2vw,24px)] tracking-[.1em]",
};

const STARS = [
  ["12% 22%", "1px", "#cfe3ff"],
  ["38% 64%", "1px", "#cfe3ff"],
  ["54% 18%", "1.5px", "#9CCBFF"],
  ["71% 48%", "1px", "#cfe3ff"],
  ["24% 82%", "1px", "#9CCBFF"],
  ["86% 76%", "1px", "#cfe3ff"],
]
  .map(([at, r, c]) => `radial-gradient(${r} ${r} at ${at},${c} 50%,transparent 51%)`)
  .join(",");

function Crest({ title, domain }: { title: string; domain: string }) {
  const { t } = useLocale();
  const joined = joinedScript(title);
  return (
    <div className="mt-3.5 min-w-0" data-testid="max-crest">
      <link rel="stylesheet" href={FONT_URL} data-max-crest-font="1" />
      <p
        dir="auto"
        data-crest-size={crestSize(title)}
        className={`font-semibold uppercase leading-[1.12] [overflow-wrap:anywhere] ${SIZE[crestSize(title)]} ${joined ? "!leading-[1.5] !tracking-normal" : ""}`}
        style={{
          fontFamily: "Montserrat, Inter, system-ui, sans-serif",
          background: "linear-gradient(180deg,#F5F8FB,#9CCBFF 70%,#5FA8FF)",
          WebkitBackgroundClip: "text",
          backgroundClip: "text",
          color: "transparent",
          textShadow: "0 0 40px rgba(95,168,255,.25)",
        }}
      >
        {title}
      </p>
      <span aria-hidden className="mb-2.5 mt-3 block h-px" style={{ background: "linear-gradient(90deg,#5FA8FF,rgba(95,168,255,0))" }} />
      <p className="text-[12.5px] font-bold tracking-[.62em] text-[#C3CCD8] max-sm:tracking-[.4em]">BUSINESS MAX</p>
      <p className="mt-3 flex min-w-0 items-center gap-3 text-[18px] font-semibold text-foreground max-sm:text-[15px]">
        <span aria-hidden className="h-px w-[54px] shrink-0 max-sm:w-6" style={{ background: "linear-gradient(90deg,transparent,#E6EBF1)" }} />
        <span className="min-w-0 [overflow-wrap:anywhere]">{domain === "Domain not connected yet" ? t("Domain not connected yet") : domain}</span>
        <span aria-hidden className="h-px w-[54px] shrink-0 max-sm:w-6" style={{ background: "linear-gradient(90deg,#3A5F9A,transparent)" }} />
      </p>
    </div>
  );
}

function useMinute(): Date | null {
  const [now, setNow] = useState<Date | null>(null);
  useEffect(() => {
    setNow(new Date());
    const id = window.setInterval(() => setNow(new Date()), 20_000);
    return () => window.clearInterval(id);
  }, []);
  return now;
}

function Moments({ list, top, color, kind, square }: { list: ReturnType<typeof dots>; top: number; color: string; kind: string; square?: boolean }) {
  return (
    <>
      {list.map((d) => {
        const many = d.titles.length > 1;
        return (
          <span
            key={d.key}
            data-mark={kind}
            title={d.titles.slice(0, 6).join("\n")}
            className={`absolute flex -translate-x-1/2 items-center justify-center text-[9px] font-bold leading-none text-[#06101F] ${square ? "rounded-[3px]" : "rounded-full"}`}
            style={{ left: `clamp(8px, ${d.pos}%, calc(100% - 8px))`, top: many ? top - 3 : top, width: many ? 15 : 9, height: many ? 15 : 9, background: color, boxShadow: `0 0 10px ${color}99` }}
          >
            {many ? (d.titles.length > 9 ? "9+" : d.titles.length) : null}
          </span>
        );
      })}
    </>
  );
}

function Chip({ to, color, label, value }: { to: "/app/calendar" | "/app/mail/inbox" | "/app/work"; color: string; label: string; value: number | null }) {
  const cls =
    "ax-press ax-tap flex min-h-9 max-lg:min-h-11 items-center gap-2 rounded-full border px-3 text-[12.5px] text-muted-foreground transition-colors hover:text-foreground focus-visible:outline focus-visible:outline-2 focus-visible:outline-[#5FA8FF]";
  const style = { borderColor: LINE, background: "rgba(10,23,48,.7)" };
  const body = (
    <>
      <i aria-hidden className="size-2 rounded-full" style={{ background: color }} />
      <span>{label}</span>
      {value === null ? null : <b className="font-semibold tabular-nums text-foreground">{value}</b>}
    </>
  );
  return to === "/app/mail/inbox" ? (
    <Link to="/app/mail/$folder" params={{ folder: "inbox" }} className={cls} style={style}>
      {body}
    </Link>
  ) : (
    <Link to={to} className={cls} style={style}>
      {body}
    </Link>
  );
}

function DayLine({ data, failed }: { data: MaxDay | undefined; failed: boolean }) {
  const { t } = useLocale();
  useClockPref(); // follow Auto / 12h / 24h at once
  const now = useMinute();
  const rules = data?.day ?? LINE_RULES;
  const labels = hourLabels(rules, now ? use12h() : true);
  const marks = useMemo(
    () => (data ? { bars: meetingBars(data.meetings.items, data.day), mail: dots(data.mail.items, data.day), work: dots(data.work.items, data.day) } : null),
    [data],
  );
  const at = now ? linePos(localHour(now, data?.day.tz ?? zoneCity().iana), rules) : null;
  const words = data ? daySentence(data) : failed ? "Your day could not be read just now. It tries again by itself." : "";
  const workFrom = linePos(rules.work_start_hour, rules);
  return (
    <section aria-label={t("Your day")} className="mt-6" data-testid="max-day-line">
      <div className="flex flex-wrap items-baseline justify-between gap-x-3 gap-y-1">
        <h3 className="text-[13px] font-semibold tracking-normal text-foreground">{t("Your day")}</h3>
        <span className="text-[12px] text-[#8CA0C2]">{t("Meetings, mail waiting for you and work due, on one line")}</span>
      </div>
      <div
        aria-hidden
        className="relative mt-3 h-[72px] overflow-hidden rounded-[14px] border"
        style={{ borderColor: LINE, background: "linear-gradient(90deg,rgba(13,39,86,.45),rgba(10,23,48,.6) 45%,rgba(26,74,153,.35) 70%,rgba(13,39,86,.45))" }}
      >
        {/* his 24 Dec 2026 06:43 word: every hour word sits exactly under the point where the line and the light pass at that hour, for every hour;
            the day runs inside a 26 px inner margin, so 6 AM and 12 AM are no longer pushed in from the edge */}
        <div className="absolute inset-y-0 left-[26px] right-[26px]">
        {labels.map((l) => (
          <span key={l.pos} className="absolute inset-y-0 w-px" style={{ left: `${l.pos}%`, background: "rgba(156,203,255,.08)" }} />
        ))}
        <span
          className="absolute bottom-[24px] top-[10px] rounded-lg border border-dashed"
          style={{ left: `${workFrom}%`, width: `${linePos(rules.work_end_hour, rules) - workFrom}%`, background: "rgba(95,168,255,.08)", borderColor: "rgba(156,203,255,.18)" }}
        />
        {labels.map((l) => (
          <span
            key={l.text + l.pos}
            className={`absolute bottom-1.5 -translate-x-1/2 whitespace-nowrap text-[10.5px] font-medium leading-none text-[#8CA0C2] ${l.edge ? "max-sm:hidden" : ""}`}
            style={{ left: `${l.pos}%` }}
          >
            {l.text}
          </span>
        ))}
        {marks?.bars.map((b) => (
          <span
            key={b.id}
            data-mark="meeting"
            title={b.title}
            className="absolute top-[20px] h-[8px] min-w-[8px] rounded-full"
            style={{ left: `${b.left}%`, width: `${b.width}%`, background: `linear-gradient(90deg,${MAX_CLOCK.sky},${MAX_CLOCK.ice})`, boxShadow: "0 0 12px rgba(95,168,255,.55)" }}
          />
        ))}
        {marks ? <Moments list={marks.mail} top={31} color={MAX_CLOCK.amber} kind="mail" /> : null}
        {marks ? <Moments list={marks.work} top={43} color={WORK_GREEN} kind="work" square /> : null}
        {at === null ? null : (
          <>
            {/* his 24 Dec 2026 06:36 word: the line no longer cuts the hour label; it ends above the hours and a soft light falls where it ends.
                The place across the track is unchanged (calc(at% - 1px)), only its lower end moved up. */}
            <span
              data-mark="now"
              className="absolute top-0 bottom-[22px] w-0.5"
              style={{ left: `calc(${at}% - 1px)`, background: "linear-gradient(180deg,#FFAA46,rgba(255,170,70,.55))", boxShadow: "0 0 14px rgba(255,170,70,.6)" }}
            />
            <span
              data-mark="now-glow"
              className="pointer-events-none absolute bottom-[10px] h-[18px] w-[34px] -translate-x-1/2"
              style={{ left: `${at}%`, background: "radial-gradient(ellipse 50% 50% at 50% 30%, rgba(255,170,70,.45), rgba(255,170,70,.12) 55%, transparent 75%)" }}
            />
          </>
        )}
        {/* the yellow line stays where it always was; only the NOW word keeps its place inside the track (his 24 Dec 2026 01:31 word) */}
        {at === null ? null : (
          <b
            data-mark="now-label"
            className="absolute top-2 whitespace-nowrap text-[10px] font-bold leading-none tracking-[.1em] text-[#FFAA46]"
            style={at > 85 ? { right: `calc(100% - clamp(10px, calc(${at}% - 1px), calc(100% - 12px)) + 7px)` } : { left: `calc(clamp(10px, calc(${at}% - 1px), calc(100% - 12px)) + 7px)` }}
          >
            {t("NOW")}
          </b>
        )}
        </div>
      </div>
      {/* the same day for a screen reader */}
      {data ? (
        <ul className="sr-only">
          {data.meetings.items.map((m) => (
            <li key={`m${m.id}${m.from}`}>{`${t("Meeting")}: ${m.title}`}</li>
          ))}
          {data.mail.items.map((m) => (
            <li key={`w${m.id}`}>{`${t("Mail waiting")}: ${m.title}${m.who ? `, ${m.who}` : ""}`}</li>
          ))}
          {data.work.items.map((m) => (
            <li key={`k${m.id}`}>{`${t("Work due")}: ${m.title}`}</li>
          ))}
        </ul>
      ) : null}
      {words ? (
        <p role="status" className="mt-2.5 text-[13px] text-muted-foreground">
          {t(words)}
        </p>
      ) : null}
      <div className="mt-3 flex flex-wrap gap-2">
        <Chip to="/app/calendar" color={MAX_CLOCK.sky} label={t("Meetings")} value={data ? data.meetings.total : null} />
        <Chip to="/app/mail/inbox" color={MAX_CLOCK.amber} label={t("Mail waiting")} value={data ? data.mail.total : null} />
        <Chip to="/app/work" color={WORK_GREEN} label={t("Work due")} value={data ? data.work.total : null} />
      </div>
    </section>
  );
}

export function MaxDashTop({ enabled, greeting, clock, name, domain }: { enabled: boolean; greeting: ReactNode; clock: ReactNode; name?: string | null; domain?: string | null }) {
  const day = useMaxDay(enabled);
  const company = day.data?.company;
  return (
    <header
      data-ax-max-greeting=""
      data-testid="max-dash-top"
      className="relative overflow-hidden rounded-[22px] border px-[clamp(16px,3vw,34px)] pb-7 pt-6"
      style={{ borderColor: LINE, background: "linear-gradient(180deg,rgba(15,35,71,.55),rgba(6,11,25,.4))" }}
    >
      <span aria-hidden className="pointer-events-none absolute inset-0 opacity-55" style={{ backgroundImage: STARS }} />
      <div className="relative">
        <div className="flex items-start justify-between gap-x-7 gap-y-5 max-lg:flex-col">
          <div className="w-full min-w-0 flex-1">
            {greeting}
            <Crest title={company?.title ?? crestTitle(name, domain)} domain={domainWords(company, domain)} />
          </div>
          {clock}
        </div>
        <DayLine data={day.data} failed={day.isError} />
      </div>
    </header>
  );
}
