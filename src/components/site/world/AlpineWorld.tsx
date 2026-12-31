import { useEffect, useRef, useState } from "react";

import { useFxTier } from "@/lib/fx";

import { liveNow } from "../sky/live-weather";
import { VIEW_EVENT, readView } from "../sky/view-choice";
import { isNewYearDay, keepNewYearStopped, newYearStopped, whereTheYearIs, yearOnEarth } from "./new-year";
import { placeAt, stillScript, type View } from "./place";
import { SCENES, type SceneName } from "./scenes";
import type { World } from "./world-engine";
import "./world.css";

/** The page may ask the world to turn a light red when a changed answer is refused (the signed line on the landing page). */
export const WORLD_REFUSE = "anx-world-refuse";

/** The New Year show plays once for this long, then the page is calm again (his 31 Dec 2026 05:00 word: it must not disturb the words). */
const SHOW_MS = 16000;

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
  const [line, setLine] = useState("");
  const [earth, setEarth] = useState<ReturnType<typeof yearOnEarth>>(null);
  const [playing, setPlaying] = useState(true);
  const still = useRef<HTMLDivElement>(null);
  const season = day || !!earth;
  const yearOn = season && !stopped && playing;
  // the show begins again for each country that reaches the year, and for the visitor's own midnight
  const turn = day ? "own" : (earth?.at ?? 0);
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
    if (!season || stopped || !playing || !ready) return;
    const id = window.setTimeout(() => setPlaying(false), SHOW_MS);
    return () => window.clearTimeout(id);
  }, [season, stopped, playing, ready, turn]);

  useEffect(() => setPlaying(true), [turn]);

  useEffect(() => {
    setMounted(true);
    setStopped(newYearStopped());
    const tick = () => {
      const d = new Date();
      const on = isNewYearDay(d);
      setDay(on);
      setEarth(yearOnEarth(d.getTime()));
      if (on) setLine(whereTheYearIs(d.getFullYear(), d.getTime()));
    };
    tick();
    const id = window.setInterval(tick, 5000);
    return () => window.clearInterval(id);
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
    world.current?.year(yearOn, day ? "" : (earth?.short.toUpperCase() ?? ""));
  }, [yearOn, ready, turn, day, earth?.short]);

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
            {day ? `Happy New Year ${new Date().getFullYear()}. ` : `Happy New Year, ${earth?.names}. `}
            <span className="aw-year-more">{day ? line : earth?.next}</span>
          </span>
          <button
            type="button"
            onClick={() => {
              const stop = yearOn;
              keepNewYearStopped(stop);
              setStopped(stop);
              setPlaying(!stop);
            }}
          >
            {yearOn ? "Stop fireworks" : "Play fireworks"}
          </button>
        </div>
      )}
    </>
  );
}
