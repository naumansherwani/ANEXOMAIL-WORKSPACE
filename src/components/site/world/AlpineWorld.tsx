import { useEffect, useRef, useState } from "react";

import { useFxTier } from "@/lib/fx";

import { liveNow } from "../sky/live-weather";
import { VIEW_EVENT, readView } from "../sky/view-choice";
import { isNewYearDay, keepNewYearStopped, newYearStopped, yearIsNear, yearOnEarth, type OnEarth } from "./new-year";
import { placeAt, stillScript, type View } from "./place";
import { SCENES, type SceneName } from "./scenes";
import type { World } from "./world-engine";
import "./world.css";

/** The page may ask the world to turn a light red when a changed answer is refused (the signed line on the landing page). */
export const WORLD_REFUSE = "anx-world-refuse";

/**
 * The show plays for this long, then the words have the page to themselves (his 31 Dec 2026 05:00 word), then it plays again: all through the day of the new year,
 * from the first country of the earth to the last and for the whole of the visitor's own 1 January (his 21:08 word: one day, 24 hours).
 */
const SHOW_MS = 16000;
const REST_MS = 34000;

/**
 * The living world behind a public page. It stands behind the words, takes no click and is hidden from a screen reader.
 * The page is complete without it: with graphics off, reduced motion or a saved-data phone one still picture is drawn.
 */
export function AlpineWorld({ scene }: { scene: SceneName }) {
  const gl = useRef<HTMLCanvasElement>(null);
  const fx = useRef<HTMLCanvasElement>(null);
  const world = useRef<World | null>(null);
  const [ready, setReady] = useState(false);
  const [mounted, setMounted] = useState(false);
  const tier = useFxTier();
  const [day, setDay] = useState(false);
  const [stopped, setStopped] = useState(false);
  const [mine, setMine] = useState("");
  const [earth, setEarth] = useState<OnEarth | null>(null);
  const [playing, setPlaying] = useState(true);
  const still = useRef<HTMLDivElement>(null);
  const season = day || !!earth;
  const yearOn = season && !stopped && playing;
  // the show begins again for each country that reaches the year, and for the visitor's own midnight
  const turn = `${day}${earth?.at ?? 0}`;
  // on the visitor's own day his country is named, unless another one has just reached the year
  const words = (day && (!earth || Date.now() - earth.at > 6e4) ? mine : (earth?.names ?? "")).toUpperCase();
  const first = SCENES[scene][0]!;

  // Opened from another page of the site there is no arriving page text, so the still picture is set here; a turned phone places it again.
  useEffect(() => {
    const put = () => {
      const e = still.current;
      if (!e) return;
      if (!e.style.backgroundImage) return;
      const b = placeAt(first[1] as View, window.innerWidth, window.innerHeight, e.closest(".aw")?.querySelector("header")?.getBoundingClientRect().bottom ?? 118);
      e.style.backgroundPosition = `${b[0]}px ${b[1]}px`;
      e.style.backgroundSize = `${b[2]}px ${b[3]}px`;
    };
    put();
    window.addEventListener("resize", put);
    return () => window.removeEventListener("resize", put);
  }, [first]);

  useEffect(() => {
    if (!season || stopped || !ready) return;
    const id = window.setTimeout(() => setPlaying(!playing), playing ? SHOW_MS : REST_MS);
    return () => window.clearTimeout(id);
  }, [season, stopped, playing, ready, turn]);

  useEffect(() => setPlaying(true), [turn]);

  useEffect(() => {
    setMounted(true);
    setStopped(newYearStopped());
    let gone = false;
    let id = 0;
    let table: typeof import("./new-year-earth") | null = null;
    const tick = async () => {
      const d = new Date();
      const now = d.getTime();
      const on = isNewYearDay(d);
      if (yearIsNear(now) || on) {
        // without the table the visitor's own day is still celebrated
        table ??= await import("./new-year-earth").catch(() => null);
        if (gone) return;
      }
      const e = table && yearOnEarth(now, table);
      setDay(on);
      setEarth(e);
      if (on && table) setMine(table.countryOf(Intl.DateTimeFormat().resolvedOptions().timeZone));
      // the last minute before a country is counted by the second, and its midnight is met on the second
      const left = e?.nextAt ? e.nextAt - now : 6e4;
      id = window.setTimeout(tick, left <= 61e3 ? 1000 - (now % 1000) : 5000);
    };
    void tick();
    return () => {
      gone = true;
      window.clearTimeout(id);
    };
  }, []);

  useEffect(() => {
    if (!mounted || !gl.current || !fx.current) return;
    const root = gl.current.closest<HTMLElement>(".aw");
    if (!root) return;
    let gone = false;
    const canvas = gl.current;
    const over = fx.current;
    // the words first: the scene starts when the browser has a free moment
    const begin = () => {
      void import("./world-engine")
        .then(({ startWorld }) => {
          if (gone) return;
          world.current = startWorld({
            root,
            gl: canvas,
            fx: over,
            stops: SCENES[scene],
            still: tier === "off",
            quality: tier === "full" ? 1.5 : 1,
            sky: { ...readView(), live: liveNow()?.kind },
            year: false,
            onReady: () => setReady(true),
          });
        })
        .catch(() => {
          /* the page stands without its picture */
        });
    };
    const idle = "requestIdleCallback" in window ? window.requestIdleCallback(begin, { timeout: 1200 }) : 0;
    if (!idle) begin();
    const onRefuse = (e: Event) => world.current?.refuse((e as CustomEvent<boolean>).detail === true);
    const onView = () => world.current?.sky({ ...readView(), live: liveNow()?.kind });
    window.addEventListener(WORLD_REFUSE, onRefuse);
    window.addEventListener(VIEW_EVENT, onView);
    return () => {
      gone = true;
      if (idle) window.cancelIdleCallback(idle);
      window.removeEventListener(WORLD_REFUSE, onRefuse);
      window.removeEventListener(VIEW_EVENT, onView);
      world.current?.stop();
      world.current = null;
    };
    // A new tier needs a new canvas: the key below gives one.
  }, [mounted, scene, tier]);

  useEffect(() => {
    world.current?.year(yearOn, words);
  }, [yearOn, ready, turn, words]);

  return (
    <>
      {/* there before any file of the site: the same picture in the same place, so the page never waits for its mountains */}
      <div aria-hidden="true" ref={still} className="aw-still" suppressHydrationWarning />
      <script dangerouslySetInnerHTML={{ __html: stillScript(first[1] as View, first[2] as string) }} />
      <div aria-hidden="true" className={ready ? "aw-sky aw-on" : "aw-sky"} key={`${scene}-${tier}`}>
        <canvas ref={gl} />
        <canvas ref={fx} />
      </div>
      {season && (
        <div className="aw-year">
          <span>
            {day ? `Happy New Year ${new Date().getFullYear()}${mine ? `, ${mine}` : ""}. ` : `Happy New Year, ${earth?.names}. `}
            {earth && <span className="aw-year-more">{day ? `Now: ${earth.names}. ` : ""}{`${earth.reached} of ${earth.total} countries and territories have reached ${earth.year}. ${earth.next}`}</span>}
          </span>
          <button
            type="button"
            onClick={() => {
              const stop = !stopped;
              keepNewYearStopped(stop);
              setStopped(stop);
              setPlaying(!stop);
            }}
          >
            {stopped ? "Play fireworks" : "Stop fireworks"}
          </button>
        </div>
      )}
    </>
  );
}
