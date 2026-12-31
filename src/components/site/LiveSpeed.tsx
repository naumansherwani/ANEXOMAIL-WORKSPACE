import { useEffect, useRef, useState, type ReactNode } from "react";
import { Link } from "@tanstack/react-router";

import { feels, firstWordsMs, isStale, measure, needle, openLiveLine, plainMs, type Measure } from "@/lib/live-speed";

/** again and again by itself while a person looks at it (his 23:21 word); the server answers from the same reading for half a minute, so this costs it nothing */
const EVERY_S = 10;
/** opening the connection is a new handshake, so it is tried again once a minute */
const LINE_EVERY = 6;
/** the dial runs from lower left (slow) over the top to lower right (fast) */
const FROM = 150;
const SWEEP = 240;
const at = (p: number, r: number): [number, number] => {
  const a = ((FROM + SWEEP * p) * Math.PI) / 180;
  return [Math.round((100 + r * Math.cos(a)) * 100) / 100, Math.round((100 + r * Math.sin(a)) * 100) / 100];
};
const arc = (a: number, b: number, r: number) => `M${at(a, r).join(" ")}A${r} ${r} 0 ${(b - a) * SWEEP > 180 ? 1 : 0} 1 ${at(b, r).join(" ")}`;

type Mark = { p: number; label: string };
type Zone = { a: number; b: number; colour: string };

/** One dial: a needle, its marks and the number under it. Without an answer the needle rests and no number stands there. */
function Dial({ name, p, value, says, marks, zones, big, words }: { name: string; p: number | null; value: string; says: string; marks: Mark[]; zones: Zone[]; big?: boolean; words: ReactNode }) {
  const on = p ?? 0; // a mark on the border belongs to the better side
  const zone = zones.find((z) => on < z.b) ?? zones[zones.length - 1]!;
  return (
    <figure className="aw-dial" data-big={big} style={{ ["--z" as string]: p == null ? "#8295b5" : zone.colour }}>
      <svg viewBox="0 0 200 172" role="img" aria-label={`${name}: ${p == null ? "no answer yet" : `${value}, ${says}`}`}>
        <path d={arc(0, 1, 84)} className="aw-dial-back" />
        {zones.map((z) => (
          <path key={z.a} d={arc(z.a + 0.006, z.b - 0.006, 92)} stroke={z.colour} className="aw-dial-zone" />
        ))}
        <path d={arc(0, 1, 84)} pathLength={1} className="aw-dial-run" style={{ strokeDashoffset: 1 - on }} />
        {marks.map((m) => {
          const [x1, y1] = at(m.p, 77),
            [x2, y2] = at(m.p, 71),
            [tx, ty] = at(m.p, 59);
          return (
            <g key={m.label} className="aw-dial-mark">
              <line x1={x1} y1={y1} x2={x2} y2={y2} />
              <text x={tx} y={ty + 3}>
                {m.label}
              </text>
            </g>
          );
        })}
        <g className="aw-dial-needle" style={{ transform: `rotate(${FROM + SWEEP * on}deg)` }}>
          <path d="M96 97.6 L172 100 L96 102.4Z" />
          <circle cx="100" cy="100" r="6" />
        </g>
        <text x="100" y="142" className="aw-dial-value">
          {value}
        </text>
        <text x="100" y="159" className="aw-dial-says">
          {says}
        </text>
      </svg>
      <figcaption>
        <b>{name}</b>
        <span>{words}</span>
      </figcaption>
    </figure>
  );
}

const SLOW = 2000,
  FAST = 10;
const T = (ms: number, label: string): Mark => ({ p: needle(ms, SLOW, FAST), label });
const TIME_MARKS = [T(2000, "2s"), T(1000, "1s"), T(300, "300"), T(100, "100"), T(30, "30"), T(10, "10")];
const RED = "#ff6b57",
  BLUE = "#6fb0ff",
  GREEN = "#63e2a8";
const TIME_ZONES: Zone[] = [
  { a: 0, b: needle(1000, SLOW, FAST), colour: RED },
  { a: needle(1000, SLOW, FAST), b: needle(100, SLOW, FAST), colour: BLUE },
  { a: needle(100, SLOW, FAST), b: 1, colour: GREEN },
];
/** the first words of a page: good up to 1.8 s, poor above 3 s (web.dev, First Contentful Paint) */
const PAGE_MARKS: Mark[] = [[3000, "3s"], [1000, "1s"], [400, "0.4s"]].map(([ms, label]) => ({ p: needle(ms as number, 4000, 100), label: label as string }));
const PAGE_ZONES: Zone[] = [
  { a: 0, b: needle(3000, 4000, 100), colour: RED },
  { a: needle(3000, 4000, 100), b: needle(1800, 4000, 100), colour: BLUE },
  { a: needle(1800, 4000, 100), b: 1, colour: GREEN },
];

/** Live Web App Performance Monitor (his 31 Dec 2026 22:17 and 23:07 words): how fast this visit is, now and every ten seconds by itself. His 23:27 word: the speed meter stays as it is, the list of what works stands under it; no hashes and no storage. No answer, no number. */
export function LiveSpeed() {
  const box = useRef<HTMLDivElement>(null);
  const [near, setNear] = useState(false);
  const [m, setM] = useState<Measure | null>(null);
  const [away, setAway] = useState(false);
  const [asking, setAsking] = useState(false);
  const [left, setLeft] = useState(EVERY_S);
  const [road, setRoad] = useState<number[]>([]);
  const [first, setFirst] = useState<number | null>(null);
  const [stale, setStale] = useState(false);
  const [line, setLine] = useState<number | null | undefined>(undefined);
  const again = useRef<() => void>(() => {});

  useEffect(() => {
    const el = box.current;
    if (!el) return;
    const see = new IntersectionObserver(([e]) => setNear(Boolean(e?.isIntersecting)), { rootMargin: "60px" });
    see.observe(el);
    return () => see.disconnect();
  }, []);

  useEffect(() => {
    if (!near) return;
    let gone = false,
      busy = false,
      due = 0,
      last = 0,
      round = 0,
      seen: { at: string | null; since: number } = { at: null, since: 0 };
    const ask = async () => {
      // a person who presses quickly does not ask the server more than once in three seconds
      if (busy || Date.now() - last < 3000) return;
      busy = true;
      last = Date.now();
      setAsking(true);
      try {
        // its own answer, so a network that keeps it shut does not hold up the numbers
        if (round++ % LINE_EVERY === 0) void openLiveLine().then((x) => !gone && setLine(x));
        // an answer that never comes must not stop the next question
        let late: ReturnType<typeof setTimeout> | undefined;
        const r = await Promise.race([measure(), new Promise<never>((_, no) => (late = setTimeout(() => no(new Error("late")), 8000)))]).finally(() => clearTimeout(late));
        if (gone) return;
        if (r.serverAt !== seen.at) seen = { at: r.serverAt, since: Date.now() };
        setStale(isStale(seen.at, Date.now() - seen.since));
        setM(r);
        setRoad((l) => [...l, r.roadMs].slice(-30));
        setAway(false);
      } catch {
        if (!gone) {
          setAway(true);
          setM(null);
        }
      }
      if (gone) return;
      setAsking(false);
      busy = false;
      due = Date.now() + EVERY_S * 1000;
      setLeft(EVERY_S);
    };
    again.current = () => void ask();
    setFirst(firstWordsMs());
    void ask();
    const t = window.setInterval(() => {
      if (document.hidden || !due) return;
      const s = Math.ceil((due - Date.now()) / 1000);
      setLeft(Math.max(0, s));
      if (s <= 0) {
        due = 0;
        void ask();
      }
    }, 1000);
    // back on this tab: a fresh reading at once, not the old one
    const back = () => {
      if (!document.hidden) void ask();
    };
    document.addEventListener("visibilitychange", back);
    return () => {
      gone = true;
      document.removeEventListener("visibilitychange", back);
      window.clearInterval(t);
    };
  }, [near]);

  const work = m?.parts.find((p) => p.name === "Workspace") ?? null;
  const workMs = work && work.state !== "down" ? work.ms : null;
  const virus = m?.parts.find((p) => p.name === "Virus check") ?? null;
  const top = Math.max(1, ...road);
  const few = TIME_MARKS.filter((x) => ["1s", "100", "10"].includes(x.label));
  const wait = away ? "No answer" : "Asking";
  // his 23:27 word: this list was right, only the hashes had to go; none stands here and none is worked out
  const steps: [string, string, string][] = [
    ["Built into your browser", "A Rust WebAssembly kernel checks Ed25519 and ML-DSA-65", m ? `Both genuine, ${plainMs(m.checkMs)}` : wait],
    ["The road", "WebTransport first, HTTP/3 beside it", line === undefined ? wait : line === null ? "HTTP/3 answers you here" : `Connected in ${plainMs(line)}`],
    ["Our engine", "Rust, Tokio and Axum on our own server", m ? "Signed this answer" : wait],
    ["Database", "PostgreSQL 17, asked by the engine", workMs == null ? (work ? "No answer" : wait) : workMs < 1 ? "Under 1 ms" : `${workMs} ms`],
    ["Virus check", "ClamAV looks at every attachment first", m ? (virus && virus.state !== "down" ? "On guard" : "No answer") : wait],
  ];
  return (
    <div ref={box} className="aw-live" data-asking={asking}>
      <div className="aw-dials">
        <Dial
          big
          name="Your speed right now"
          p={m ? needle(m.roadMs, SLOW, FAST) : null}
          value={m ? plainMs(m.roadMs) : "\u2013"}
          says={m ? feels(m.roadMs) : away ? "No answer" : "Asking"}
          marks={TIME_MARKS}
          zones={TIME_ZONES}
          words="From your device to Anexomail and back again"
        />
        <Dial
          name="The workspace"
          p={workMs == null ? null : needle(workMs, SLOW, FAST)}
          value={workMs == null ? "\u2013" : workMs < 1 ? "< 1 ms" : `${workMs} ms`}
          says={workMs == null ? (work || away ? "No answer" : "Asking") : feels(workMs)}
          marks={few}
          zones={TIME_ZONES}
          words={m?.hour.p50 != null ? `Last hour: half under ${m.hour.p50} ms${m.hour.p95 != null ? `, 95 of 100 under ${m.hour.p95} ms` : ""}` : "How quickly it finds what you ask for"}
        />
        <Dial
          name="This page"
          p={first == null ? null : needle(first, 4000, 100)}
          value={first == null ? "\u2013" : plainMs(first)}
          says={first == null ? "Not measured" : first <= 1800 ? "Fast" : first <= 3000 ? "Fair" : "Slow"}
          marks={PAGE_MARKS}
          zones={PAGE_ZONES}
          words="Until its first words stood on your screen"
        />
      </div>

      <div className="aw-chain">
        <h3>What works for you at this moment</h3>
        <ol>
          {steps.map(([name, tech, live]) => (
            <li key={name}>
              <i aria-hidden="true" />
              <p>
                <b>{name}</b>
                <span>{tech}</span>
              </p>
              <strong>{live}</strong>
            </li>
          ))}
        </ol>
      </div>

      {m && m.parts.length > 0 && (
        <ul aria-label="What each part answered">
          {m.parts.map((p) => (
            <li key={p.name} data-state={p.state}>
              <i aria-hidden="true" />
              <span>{p.name}</span>
              <b>{p.state === "down" ? "no answer" : p.ms ? `${p.ms} ms` : "under 1 ms"}</b>
            </li>
          ))}
        </ul>
      )}
      {road.length > 2 && (
        <div className="aw-live-road" role="img" aria-label={`Your last ${road.length} answers took ${plainMs(Math.min(...road))} to ${plainMs(top)}`}>
          {road.map((v, i) => (
            <i key={i} style={{ height: `${Math.max(8, (v / top) * 100)}%` }} />
          ))}
        </div>
      )}
      <div className="aw-live-foot">
        <p>
          {away
            ? `No answer just now, so no number stands here. Asked again in ${left} s`
            : m
              ? `Last checked ${m.at.toLocaleString("en-GB")} · asked again in ${left} s`
              : "Measuring"}
        </p>
        {m && (
          <p data-stale={stale}>
            {stale
              ? "Stale: this is an old reading, so do not trust these numbers."
              : `Reading of ${m.serverAt?.slice(11, 19)} UTC, at most 30 seconds old.${m.hour.p50 != null ? " The last hour means the last 60 minutes." : ""}`}
          </p>
        )}
        <span aria-hidden="true" className="aw-live-bar">
          <i style={{ transform: `scaleX(${m ? (EVERY_S - left) / EVERY_S : 0})` }} />
        </span>
      </div>
      <div className="aw-live-ways">
        <button type="button" disabled={asking} onClick={() => again.current()}>
          {asking ? "Measuring" : "Measure again"}
        </button>
        <Link to="/status">See every part of the service</Link>
      </div>
    </div>
  );
}
