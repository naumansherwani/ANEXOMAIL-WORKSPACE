import { useEffect, useRef, useState } from "react";

import { SIX, WX, dial } from "./dial";
import { FRESH_S, LIVE_WORDS, askLiveWeather, liveNow } from "./live-weather";
import { readNow } from "./read-now";
import { startSnow } from "./snow";
import { AUTO_VIEW, VIEW_EVENT, VIEW_ROWS, type ViewChoice, readView, saveView } from "./view-choice";
import "./sky-clock.css";

/** The time in the way the visitor chose; "auto" keeps the way of his own device. */
export function clockWords(d: Date, zone: string, time: ViewChoice["time"]) {
  const n = readNow(d, zone);
  const h = d.getHours();
  const mm = String(d.getMinutes()).padStart(2, "0");
  if (time === "24") return { ...n, text: `${String(h).padStart(2, "0")}:${mm}`, period: "" };
  if (time === "12") return { ...n, text: `${h % 12 || 12}:${mm}`, period: h < 12 ? "AM" : "PM" };
  return { ...n, text: `${n.hour}:${n.minute}` };
}

/**
 * The clock at the top right of every public page (approved by his 31 Dec 2026 05:33 word). It stays in the header while the page scrolls.
 * It wakes once a second, not on every frame, and sleeps in a hidden tab, so a phone hardly notices it. Reduced motion: no moving snow, no gliding hand.
 */
export function SkyClock() {
  const box = useRef<HTMLDivElement>(null);
  const face = useRef<HTMLDivElement>(null);
  const [view, setView] = useState<ViewChoice | null>(null);
  const [open, setOpen] = useState(false);
  const [scene, setScene] = useState(false);
  const [words, setWords] = useState<ReturnType<typeof clockWords> | null>(null);
  const [live, setLive] = useState<ReturnType<typeof liveNow>>(null);
  const opener = useRef<HTMLButtonElement>(null);
  const openNow = useRef(false);
  const snow = useRef<{ measure(): void; stop(): void } | null>(null);

  useEffect(() => setView(readView()), []);

  const change = (v: ViewChoice) => {
    saveView(v);
    setView(readView());
  };
  // what really falls in the picture at this moment, so the switch never says off while it snows
  const [falling, setFalling] = useState(false);
  useEffect(() => {
    if (!open) return;
    const look = () => setFalling(document.querySelector<HTMLElement>(".aw-sky [data-falling]")?.dataset.falling === "1");
    look();
    const id = window.setInterval(look, 250);
    return () => window.clearInterval(id);
  }, [open]);
  const flakesOn = view?.fall === "on" || (view?.fall === "auto" && falling);

  useEffect(() => {
    if (!view) return;
    const zone = Intl.DateTimeFormat().resolvedOptions().timeZone || "";
    let id = 0;
    let was = "";
    const tick = () => {
      const d = new Date();
      const el = face.current;
      if (el) {
        const day = d.getHours() * 3600 + d.getMinutes() * 60 + d.getSeconds();
        el.style.setProperty("--turn", `${day * 6}deg`);
        el.style.setProperty("--run", String(-day));
        el.style.setProperty("--day", `${(day / 864).toFixed(2)}%`);
        const now = Math.floor(d.getSeconds() / 10);
        el.style.setProperty("--lit", SIX[now]![1]);
        el.querySelectorAll(".sk-arc").forEach((x, k) => x.classList.toggle("sk-on", k === now));
      }
      const key = `${d.getHours()}:${d.getMinutes()}`;
      if (key !== was) {
        was = key;
        setWords(clockWords(d, zone, view.time));
      }
      id = window.setTimeout(tick, 1000 - d.getMilliseconds() + 4);
    };
    const wake = () => {
      window.clearTimeout(id);
      if (!document.hidden) tick();
    };
    wake();
    document.addEventListener("visibilitychange", wake);
    return () => {
      window.clearTimeout(id);
      document.removeEventListener("visibilitychange", wake);
    };
  }, [view]);

  // the live weather of the visitor's city: asked in a free moment, again every half hour, never in a hidden tab
  const auto = view?.weather === "auto";
  useEffect(() => {
    if (!auto) return;
    const show = () => setLive(liveNow());
    const ask = () => {
      if (!document.hidden) void askLiveWeather();
    };
    window.addEventListener(VIEW_EVENT, show);
    document.addEventListener("visibilitychange", ask);
    const first = window.setTimeout(ask, 900);
    const id = window.setInterval(ask, FRESH_S * 1000);
    return () => {
      window.clearTimeout(first);
      window.clearInterval(id);
      window.removeEventListener(VIEW_EVENT, show);
      document.removeEventListener("visibilitychange", ask);
    };
  }, [auto]);

  // what the clock and the buttons live with now: the visitor's choice, or the live weather of his city; without an answer nothing is made up
  const wx = !view ? null : view.weather === "auto" ? (live?.kind ?? null) : view.weather;
  const dark = words ? new Date().getHours() < 6 || new Date().getHours() >= 19 : false;

  // The snow of the clock and the buttons, in every weather, thrown down by the cursor (approved 05:33; taken away by a wrong reading at 20:58 and put back by his 31 Dec 2026 21:15 word).
  // It has its own sheet over the page: the header is a frame of its own, so the sheet cannot live inside it
  useEffect(() => {
    if (!view?.snow || !face.current) return;
    const cv = document.createElement("canvas");
    if (!cv.getContext("2d")) return;
    cv.className = "sk-snow";
    cv.setAttribute("aria-hidden", "true");
    document.body.appendChild(cv);
    const calm = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const header = face.current.closest("header");
    const list: [Element, number][] = [...document.querySelectorAll("[data-snow]")].map((e) => [e, 7]);
    // the logo of the header: its A, ANEXOMAIL and WORKSPACE each carry their own snow (his 31 Dec 2026 21:27 word); nothing of the logo is changed
    const logo = face.current.closest("header")?.querySelector("svg[aria-label='ANEXOMAIL Workspace']");
    const names = logo?.nextElementSibling?.children;
    for (const [e, max] of [[logo, 5.5], [names?.[0], 2.7], [names?.[1], 1]] as [Element | undefined, number][])
      if (e) {
        e.setAttribute("data-ink", max === 2.7 ? "word" : "");
        list.push([e, max]);
      }
    if (view.look !== "simple") list.unshift([face.current, 6.5]);
    const s = startSnow(cv, list, calm, () => header?.getBoundingClientRect().bottom ?? 0, () => openNow.current);
    snow.current = s;
    const late = window.setTimeout(() => s.measure(), 1200);
    void document.fonts?.ready.then(() => s.measure());
    return () => {
      window.clearTimeout(late);
      s.stop();
      cv.remove();
      snow.current = null;
    };
  }, [view?.snow, view?.look]);

  useEffect(() => {
    openNow.current = open;
    snow.current?.measure();
  }, [open, words]);

  useEffect(() => {
    if (!open) return;
    setScene(!!document.querySelector(".aw-sky"));
    const out = (e: PointerEvent) => {
      if (!box.current?.contains(e.target as Node)) setOpen(false);
    };
    const key = (e: KeyboardEvent) => {
      if (e.key !== "Escape") return;
      setOpen(false);
      opener.current?.focus();
    };
    document.addEventListener("pointerdown", out);
    document.addEventListener("keydown", key);
    return () => {
      document.removeEventListener("pointerdown", out);
      document.removeEventListener("keydown", key);
    };
  }, [open]);

  const time = (
    <>
      {words?.text ?? "00:00"}
      {words?.period ? <small>{words.period}</small> : null}
    </>
  );
  return (
    <div className="sk" ref={box}>
      <div ref={face} className={`sk-face sk-${view?.look ?? "rings"}`} data-wx={wx ?? undefined} data-dark={dark || undefined} style={words ? undefined : { visibility: "hidden" }}>
        {view && (view.look === "rings" || view.look === "a") ? <span className="sk-dial" dangerouslySetInnerHTML={{ __html: dial(view.look) }} /> : null}
        <span className="sk-time">
          <b>{time}</b>
          <i>
            {wx ? <span className={`sk-wx sk-wx-${wx}`} title={LIVE_WORDS[wx]} dangerouslySetInnerHTML={{ __html: WX(wx, dark) }} /> : null}
            {words ? words.place.split(",")[0] || words.offset : "GMT"}
          </i>
        </span>
        {view?.look === "day" ? (
          <span className="sk-line">
            {SIX.map((s) => (
              <u key={s[0]} style={{ background: s[1] }} />
            ))}
            <em />
          </span>
        ) : null}
        {/* only the arrow opens the settings: a touch on the time never does (his 31 Dec 2026 20:58 word) */}
        <button type="button" ref={opener} className="sk-open" aria-expanded={open} aria-haspopup="dialog" aria-label="Clock and view settings" onClick={() => setOpen((v) => !v)}>
          <svg className="sk-more" viewBox="0 0 12 12" aria-hidden="true">
            <path d="M2.5 4.5 6 8l3.5-3.5" />
          </svg>
        </button>
      </div>
      {open && view ? (
        <div className="sk-panel" role="dialog" aria-label="Clock and view">
          <div className="sk-now">
            <b>{time}</b>
            <p>{words?.date}</p>
            <p>{words ? [words.place, words.offset].filter(Boolean).join(", ") : ""}</p>
            {auto && live ? <p>{`${live.city} now: ${LIVE_WORDS[live.kind]}, ${live.degrees}°C`}</p> : null}
          </div>
          {VIEW_ROWS.filter((r) => scene || !r.scene).map((r) => (
            <div className="sk-row" role="group" aria-label={r.name} key={r.key}>
              <span>{r.name}</span>
              <div>
                {r.options.map(([v, name]) => (
                  <button type="button" key={v} aria-pressed={view[r.key] === v} onClick={() => change({ ...view, [r.key]: v, ...(v === "snow" ? { fall: "auto" } : {}) } as ViewChoice)}>
                    {name}
                  </button>
                ))}
              </div>
            </div>
          ))}
          {(
            [
              ["snow", "Snow on the page"],
              ["flakes", "Snowflakes"],
              ["remember", "Remember my choice"],
            ] as const
          )
            .filter(([k]) => scene || k !== "flakes")
            .map(([k, name]) => (
            <div className="sk-row sk-flip" key={k}>
              <span>{name}</span>
              <button type="button" role="switch" aria-checked={k === "flakes" ? flakesOn : view[k]} aria-label={name} className="sk-switch" onClick={() => change(k === "flakes" ? { ...view, fall: flakesOn ? "off" : "on" } : { ...view, [k]: !view[k] })}>
                <i />
              </button>
            </div>
          ))}
          <div className="sk-foot">
            <p>
              {scene ? "Now follows your own hour, city and country." : "Your own time, city and country."}
              {auto && live ? " Anexomail Clock." : null}
            </p>
            <button type="button" onClick={() => change({ ...AUTO_VIEW })}>
              Back to auto
            </button>
          </div>
        </div>
      ) : null}
    </div>
  );
}
