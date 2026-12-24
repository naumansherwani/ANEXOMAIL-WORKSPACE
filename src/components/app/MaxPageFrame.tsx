import { useEffect, useRef } from "react";
import type { MaxFrame } from "@/lib/max-page-frame";
import { isRepeatOfFrame } from "@/lib/max-page-frame";

/**
 * Business Max page frame (approved demo v4, his 23 Dec 2026 22:41 word; 22:48 "EK LINE MAIN SAB AYE"; 22:54 "REPETIVE BHI KAHIN
 * NAHI HO ... EK JAGA PE LIKHO SIRF"). ONE line above a sidebar folder's own page, only on Business Max: the folder name in Max's
 * Ice caps and what this page is for. The path line is gone (the name and the open tab already say where you are), and a label or
 * heading inside the page that only repeats the folder name or the open tab is marked and hidden, so each word is written once.
 */
export function MaxPageFrame({ frame }: { frame: MaxFrame }) {
  const ref = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const page = ref.current?.parentElement;
    if (!page) return;
    const mark = () => {
      page.querySelectorAll<HTMLElement>("h1,h2,h3,p,span,div").forEach((el) => {
        if (el.closest("[data-ax-max-frame]") || el.closest("nav") || el.children.length > 1) return;
        const dup = isRepeatOfFrame(el.textContent ?? "", frame);
        if (dup) el.setAttribute("data-ax-max-dup", "");
        else if (el.hasAttribute("data-ax-max-dup")) el.removeAttribute("data-ax-max-dup");
      });
    };
    mark();
    const mo = new MutationObserver(mark);
    mo.observe(page, { childList: true, subtree: true });
    return () => mo.disconnect();
  }, [frame]);
  return (
    <div ref={ref} data-ax-max-frame="" className="flex shrink-0 flex-wrap items-center gap-x-4 gap-y-1 border-b border-border px-ax-5 py-3">
      {/* the Ice caps face loads here too, so a folder opened directly never falls back to another font */}
      <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Montserrat:wght@600&display=swap" precedence="default" />
      <p data-ax-max-title="">{frame.name}</p>
      <p data-ax-max-why="" title={frame.purpose}>
        <span className="sr-only">What this is for: </span>
        {frame.purpose}
      </p>
    </div>
  );
}
