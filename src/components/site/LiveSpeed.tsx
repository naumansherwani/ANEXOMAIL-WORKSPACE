import { useEffect, useRef, useState, type ReactNode } from "react";
import { Link } from "@tanstack/react-router";

import { feels, firstWordsMs, isStale, measure, needle, plainMs, type Measure } from "@/lib/live-speed";

const EVERY_S = 60;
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
  AMBER = "#ffc46b",
  BLUE = "#6fb0ff",
  GREEN = "#63e2a8";
const TIME_ZONES: Zone[] = [
  { a: 0, b: needle(1000, SLOW, FAST), colour: RED },
  { a: needle(1000, SLOW, FAST), b: needle(100, SLOW, FAST), colour: BLUE },
  { a: needle(100, SLOW, FAST), b: 1, colour: GREEN },
];
const POWER_MARKS: Mark[] = [0, 50, 100].map((n) => ({ p: n / 100, label: String(n) }));
const POWER_ZONES: Zone[] = [
  { a: 0, b: 0.1, colour: RED },
  { a: 0.1, b: 0.3, colour: AMBER },
  { a: 0.3, b: 1, colour: GREEN },
];

/** Live Web App Performance Monitor (his 31 Dec 2026 22:17 word): the speed and the reserve of the server and the database for this visitor, now and every minute. No answer, no number. */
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
      before = "",
      seen: { at: string | null; since: number } = { at: null, since: 0 };
    const ask = async () => {
      // a person who presses quickly does not ask the server more than once in three seconds
      if (busy || Date.now() - last < 3000) return;
      busy = true;
      last = Date.now();
      setAsking(true);
      try {
        const r = await measure(before);
        before = r.proof.sha256;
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
    return () => {
      gone = true;
      window.clearInterval(t);
    };
  }, [near]);

  const db = m?.parts.find((p) => p.name === "Storage") ?? null;
  const dbMs = db && db.state !== "down" ? db.ms : null;
  const power = m?.power.processor ?? null;
  const top = Math.max(1, ...road);
  const wait = away ? "No answer" : "Asking";
  const quic = typeof window !== "undefined" && "WebTransport" in window;
  const steps: [string, string, string][] = [
    ["Built into your browser", "A Rust WebAssembly kernel checks Ed25519 and ML-DSA-65", m ? `Both genuine, ${plainMs(m.checkMs)}` : wait],
    ["The road", m && quic ? "Your browser also opens WebTransport, the first road of the workspace" : "WebTransport first, HTTP/3 beside it", m ? (m.road ?? "Your browser does not name it") : wait],
    ["Our engine", "Rust, Tokio and Axum on our own server", m ? "Signed this answer" : wait],
    ["Database", "PostgreSQL 17, asked by the engine", dbMs == null ? (db ? "No answer" : wait) : dbMs < 1 ? "Under 1 ms" : `${dbMs} ms`],
    ["Cryptographic proof", "SHA-256 and SHA-512, joined to the answer before", m ? `Both made in ${plainMs(m.proof.ms)}` : wait],
  ];
  return (
    <div ref={box} className="aw-live" data-asking={asking}>
      <div className="aw-dials">
        <Dial
          big
          name="Your road to our server"
          p={m ? needle(m.roadMs, SLOW, FAST) : null}
          value={m ? plainMs(m.roadMs) : "\u2013"}
          says={m ? feels(m.roadMs) : away ? "No answer" : "Asking"}
          marks={TIME_MARKS}
          zones={TIME_ZONES}
          words="Your question, our signed answer, and both signatures checked on your device"
        />
        <Dial
          name="Database"
          p={dbMs == null ? null : needle(dbMs, SLOW, FAST)}
          value={dbMs == null ? "\u2013" : dbMs < 1 ? "under 1 ms" : `${dbMs} ms`}
          says={dbMs == null ? (db ? "No answer" : "Asking") : feels(dbMs)}
          marks={TIME_MARKS.filter((x) => ["1s", "100", "10"].includes(x.label))}
          zones={TIME_ZONES}
          words={m?.database.p50 != null ? `Last hour: half under ${m.database.p50} ms${m.database.p95 != null ? `, 95 of 100 under ${m.database.p95} ms` : ""}` : "One read-only question from our server to our database"}
        />
        <Dial
          name="Server power in reserve"
          p={power == null ? null : power / 100}
          value={power == null ? "\u2013" : `${power}%`}
          says={power == null ? "Asking" : power >= 30 ? "Plenty free" : power >= 10 ? "Busy" : "Full"}
          marks={POWER_MARKS}
          zones={POWER_ZONES}
          words={m?.power.memory != null ? `Free processor power. Free memory: ${m.power.memory}%` : "Free processor power, ready for your work"}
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
        {m && (
          <div className="aw-prints">
            <p>The fingerprints of this answer, worked out on your device. Each one also carries the answer before it, so a number that somebody swaps later no longer fits.</p>
            <p>
              <span>SHA-256</span>
              <code>{m.proof.sha256}</code>
            </p>
            <p>
              <span>SHA-512</span>
              <code>{m.proof.sha512}</code>
            </p>
          </div>
        )}
      </div>

      <dl>
        <div>
          <dt>Your first words</dt>
          <dd>{first == null ? "\u2013" : plainMs(first)}</dd>
          <p>Until the first words of this visit stood on your screen</p>
        </div>
        <div>
          <dt>Your browser&apos;s own check</dt>
          <dd>{m ? plainMs(m.checkMs) : "\u2013"}</dd>
          <p>{m ? `Your device can check ${m.checksPerSecond.toLocaleString("en-GB")} signed answers a second` : "Two signatures on every answer"}</p>
        </div>
      </dl>

      {m && m.parts.length > 0 && (
        <ul aria-label="What each part of our server answered">
          {m.parts.map((p) => (
            <li key={p.name} data-state={p.state}>
              <i aria-hidden="true" />
              <span>{p.name}</span>
              <b>{p.state === "down" ? "no answer" : p.ms ? `${p.ms} ms` : "answered"}</b>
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
            ? `The engine did not answer just now, so no number stands here. Asked again in ${left} s`
            : m
              ? `Last checked ${m.at.toLocaleString("en-GB")} · asked again in ${left} s`
              : "Asking our engine"}
        </p>
        {m && (
          <p data-stale={stale}>
            {stale
              ? "Stale: the server repeats an old reading, so do not trust these numbers."
              : `Server reading ${m.serverAt?.slice(11, 19)} UTC, at most 30 seconds old. The shares of the database cover the last 60 minutes.`}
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
