import { useEffect, useRef, type ReactNode } from "react";

import { moatGroups, PLAN_FOR, PLAN_PEOPLE } from "@/lib/plan-moat";

import { drawPlanScene, PLAN_SCENE_WORDS } from "./plan-scene";
import { PlanMark } from "./PlanMark";
import "./price-cards.css";

/** The picture of the package. Drawn when the card comes near the screen and again when its width changes. */
function PlanScene({ plan }: { plan: string }) {
  const ref = useRef<HTMLCanvasElement>(null);
  useEffect(() => {
    const cv = ref.current;
    if (!cv) return;
    let width = 0;
    let near = false;
    const draw = () => {
      if (!near || cv.clientWidth === width) return;
      width = cv.clientWidth;
      drawPlanScene(cv, plan);
    };
    const see = new IntersectionObserver(
      ([e]) => {
        if (!e?.isIntersecting) return;
        near = true;
        see.disconnect();
        draw();
      },
      { rootMargin: "500px" },
    );
    see.observe(cv);
    const wide = new ResizeObserver(draw);
    wide.observe(cv);
    return () => {
      see.disconnect();
      wide.disconnect();
    };
  }, [plan]);
  return <canvas ref={ref} data-still-scene role="img" aria-label={(PLAN_SCENE_WORDS as Record<string, string>)[plan]} />;
}

/**
 * The approved price card (V3). It only draws: the price comes from plans.ts, and the button, the Max billing period and the policy link are the page's own
 * parts, handed in as children, so the checkout stays connected exactly as it was.
 */
export function PriceCard({ plan, name, price, note, children }: { plan: string; name: string; price: { big: string; suffix: string }; note: string; children: ReactNode }) {
  return (
    <article className="ax-pc h-full" data-plan={plan}>
      <PlanScene plan={plan} />
      <div className="in">
        <div className="nm">
          <PlanMark plan={plan} />
          <h3 className="ax-cap">{name}</h3>
          <span className="ppl">{PLAN_PEOPLE[plan]}</span>
        </div>
        <p className="price">
          {price.big} <small>{price.suffix}</small>
        </p>
        <p className="note">{note}</p>
        <p className="tag">{PLAN_FOR[plan]}</p>
        {moatGroups(plan).map((g) => (
          <div className="grp" key={g.group}>
            <h4>{g.group}</h4>
            <ul>
              {g.lines.map((l) => (
                <li key={l}>
                  <span className="tick" aria-hidden="true">
                    ✓
                  </span>
                  <span>{l}</span>
                </li>
              ))}
            </ul>
          </div>
        ))}
        <div className="buy">{children}</div>
      </div>
    </article>
  );
}
