import { useEffect, useRef, type ReactNode } from "react";

import { moatGroups, PLAN_FOR, PLAN_PEOPLE } from "@/lib/plan-moat";
import { PLAN_TOP_FEATURES } from "@/lib/plan-top-features";

import { PlanFeatureList } from "@/components/site/PlanFeatureList";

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
/**
 * His 31 Dec 2026 06:57 words: the top features of a card are only the moat features, taken from the repo table (the Feature Matrix, made into
 * src/lib/plan-top-features.ts by docs/cursor-work/server/card-top-features.ts), folded behind one button; the card text is his old live text
 * (the tagline of plans.ts); the same card, small, stands on the Billing page with the same colours and moat lines.
 */
export const cardTopFeatures = (plan: string): readonly string[] => PLAN_TOP_FEATURES[plan] ?? [];

export function PriceCard({
  plan,
  name,
  price,
  note,
  tagline,
  mini = false,
  top,
  children,
}: {
  plan: string;
  name: string;
  price: { big: string; suffix: string };
  note: string;
  /** his old live text of the card: the tagline of plans.ts */
  tagline?: string | undefined;
  /** the small card of the Billing page: no picture, smaller letters, same colours and moat lines */
  mini?: boolean;
  /** something the page puts above the name, such as the Current badge of Billing */
  top?: ReactNode;
  children: ReactNode;
}) {
  return (
    <article className={mini ? "ax-pc mini h-full" : "ax-pc h-full"} data-plan={plan}>
      {!mini && <PlanScene plan={plan} />}
      <div className="in">
        {top}
        <div className="nm">
          <PlanMark plan={plan} />
          <h3 className="ax-cap">{name}</h3>
          <span className="ppl">{PLAN_PEOPLE[plan]}</span>
        </div>
        <p className="price">
          {price.big} <small>{price.suffix}</small>
        </p>
        <p className="note">{note}</p>
        <p className="tag">{tagline || PLAN_FOR[plan]}</p>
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
        {cardTopFeatures(plan).length > 0 && (
          <div className="all">
            <h4>Top features</h4>
            <PlanFeatureList
              features={[...cardTopFeatures(plan)]}
              limit={0}
              renderItem={(f, hidden) => (
                <li key={f} hidden={hidden}>
                  <span className="tick" aria-hidden="true">
                    ✓
                  </span>
                  <span>{f}</span>
                </li>
              )}
              toggleClassName="ax-focus"
            />
          </div>
        )}
        <div className="buy">{children}</div>
      </div>
    </article>
  );
}
