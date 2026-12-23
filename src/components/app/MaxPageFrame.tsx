import type { MaxFrame } from "@/lib/max-page-frame";

/**
 * Business Max page frame (approved demo v4, his 23 Dec 2026 22:41 word; his 22:48 word: "EK LINE MAIN SAB AYE", clean like the
 * world's best sites). ONE line above a sidebar folder's own page, only on Business Max: the folder name in Max's Ice caps, the path,
 * and what this page is for. Live test 23 Dec: a tall block stayed on top of every page with its own scroller and ate the screen,
 * so it is one thin line now, aligned with the folder's own tabs (24 px), and the purpose wraps on a phone.
 */
export function MaxPageFrame({ frame }: { frame: MaxFrame }) {
  return (
    <div data-ax-max-frame="" className="flex shrink-0 flex-wrap items-center gap-x-4 gap-y-1 border-b border-border px-ax-5 py-3">
      <p data-ax-max-title="">{frame.name}</p>
      <p data-ax-max-crumb="">
        {frame.section} <span>/ {frame.tab}</span>
      </p>
      <p data-ax-max-why="" title={frame.purpose}>
        <span className="sr-only">What this is for: </span>
        {frame.purpose}
      </p>
    </div>
  );
}
