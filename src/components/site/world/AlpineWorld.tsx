import { useEffect, useRef, useState } from "react";

import { useFxTier } from "@/lib/fx";

import { isNewYearDay, keepNewYearStopped, newYearStopped, whereTheYearIs } from "./new-year";
import { SCENES, type SceneName } from "./scenes";
import type { World } from "./world-engine";
import "./world.css";

/** The page may ask the world to turn a light red when a changed answer is refused (the signed line on the landing page). */
export const WORLD_REFUSE = "anx-world-refuse";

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
  const yearOn = day && !stopped;

  useEffect(() => {
    setMounted(true);
    setStopped(newYearStopped());
    const tick = () => {
      const d = new Date();
      const on = isNewYearDay(d);
      setDay(on);
      if (on) setLine(whereTheYearIs(d.getFullYear(), d.getTime()));
    };
    tick();
    const id = window.setInterval(tick, 20000);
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
            year: isNewYearDay(new Date()) && !newYearStopped(),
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
    window.addEventListener(WORLD_REFUSE, onRefuse);
    return () => {
      gone = true;
      if (idle) window.cancelIdleCallback(idle);
      window.removeEventListener(WORLD_REFUSE, onRefuse);
      world.current?.stop();
      world.current = null;
    };
    // A new tier needs a new canvas: the key below gives one.
  }, [mounted, scene, tier]);

  useEffect(() => {
    world.current?.year(yearOn);
  }, [yearOn]);

  return (
    <>
      <div aria-hidden="true" className={ready ? "aw-sky aw-on" : "aw-sky"} key={`${scene}-${tier}`}>
        <canvas ref={gl} />
        <canvas ref={fx} />
      </div>
      {day && (
        <div className="aw-year">
          <span>
            {stopped ? "" : `Happy New Year ${new Date().getFullYear()}. `}
            <span className="aw-year-more">{line}</span>
          </span>
          <button
            type="button"
            onClick={() => {
              keepNewYearStopped(!stopped);
              setStopped(!stopped);
            }}
          >
            {stopped ? "Start fireworks" : "Stop fireworks"}
          </button>
        </div>
      )}
    </>
  );
}
