/**
 * The A of ANEXOMAIL goes with him: it glides to the line his cursor, his finger or his keyboard is on (his 1 Jan 2027 11:59 word). It stands at the end of the
 * line with the name of the field, so it never lies over a word or a box, takes no click, and stands still for everyone who asked his device for less motion.
 */
import { useRef, type ReactNode } from "react";

import { BrandMark } from "@/components/site/BrandMark";

export function FollowA({ children, className }: { children: ReactNode; className?: string }) {
  const box = useRef<HTMLDivElement>(null);
  const mark = useRef<HTMLSpanElement>(null);
  const go = (t: EventTarget | null) => {
    const line = t instanceof Element ? t.closest("[data-a]") : null;
    if (!line || !box.current || !mark.current) return;
    mark.current.style.transform = `translateY(${Math.round(line.getBoundingClientRect().top - box.current.getBoundingClientRect().top)}px)`;
    mark.current.dataset.on = "";
  };
  return (
    <div ref={box} className={`relative ${className ?? ""}`} onPointerOver={(e) => go(e.target)} onFocus={(e) => go(e.target)}>
      {children}
      <span ref={mark} className="ax-follow-a" aria-hidden="true">
        <BrandMark compact home={false} className="size-full [&_svg]:size-full" />
      </span>
    </div>
  );
}
