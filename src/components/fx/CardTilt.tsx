/** The one engine that lets the cards of the public pages lean under the cursor (his 30 Dec 2026 12:54 word). Mounted once; no page needs its own code. */
import { useEffect } from "react";

import { TILT_CARD, TILT_STILL, tiltFor, tiltsOn, tiltView } from "@/lib/card-tilt";
import { useFxTier } from "@/lib/fx";

/** The outermost card under the pointer. */
function cardAt(t: EventTarget | null): HTMLElement | null {
  let el = t instanceof Element ? t.closest<HTMLElement>(TILT_CARD) : null;
  for (let up = el?.parentElement?.closest<HTMLElement>(TILT_CARD); up; up = up.parentElement?.closest<HTMLElement>(TILT_CARD)) el = up;
  return el && !el.querySelector(TILT_STILL) ? el : null;
}

export function CardTilt({ path }: { path: string }) {
  const tier = useFxTier();
  const on = tier !== "off" && tiltsOn(path);
  useEffect(() => {
    if (!on) return;
    const strength = tier === "full" ? 1 : 0.7;
    type Lean = { rx: number; ry: number; tx: number; ty: number; far: number };
    const cards = new Map<HTMLElement, Lean>();
    let now: HTMLElement | null = null;
    let frame = 0;
    const step = () => {
      frame = 0;
      for (const [el, l] of cards) {
        l.rx += (l.tx - l.rx) * 0.1;
        l.ry += (l.ty - l.ry) * 0.1;
        if (!el.isConnected || (el !== now && Math.abs(l.rx) + Math.abs(l.ry) < 0.02)) {
          el.style.transform = "";
          cards.delete(el);
        } else el.style.transform = `perspective(${l.far}px) rotateX(${l.rx.toFixed(3)}deg) rotateY(${l.ry.toFixed(3)}deg)`;
      }
      const moving = [...cards.values()].some((l) => Math.abs(l.tx - l.rx) + Math.abs(l.ty - l.ry) > 0.01);
      if (moving || [...cards.keys()].some((el) => el !== now)) frame = requestAnimationFrame(step);
    };
    const wake = () => {
      frame ||= requestAnimationFrame(step);
    };
    const leave = () => {
      const l = now && cards.get(now);
      if (l) l.tx = l.ty = 0;
      now = null;
      wake();
    };
    const move = (e: PointerEvent) => {
      const el = cardAt(e.target);
      if (el !== now) leave();
      if (!el) return;
      now = el;
      const l = cards.get(el) ?? { rx: 0, ry: 0, tx: 0, ty: 0, far: tiltView(el.offsetWidth, el.offsetHeight) };
      const r = el.getBoundingClientRect();
      const t = tiltFor(e.clientX - r.left, e.clientY - r.top, r.width, r.height, strength);
      l.tx = t.rx;
      l.ty = t.ry;
      cards.set(el, l);
      wake();
    };
    const end = (e: PointerEvent) => {
      if (e.pointerType !== "mouse") leave();
    };
    document.addEventListener("pointermove", move, { passive: true });
    document.addEventListener("pointerup", end);
    document.addEventListener("pointercancel", leave);
    document.documentElement.addEventListener("pointerleave", leave);
    return () => {
      document.removeEventListener("pointermove", move);
      document.removeEventListener("pointerup", end);
      document.removeEventListener("pointercancel", leave);
      document.documentElement.removeEventListener("pointerleave", leave);
      cancelAnimationFrame(frame);
      for (const el of cards.keys()) el.style.transform = "";
    };
  }, [on, tier, path]);
  return null;
}
