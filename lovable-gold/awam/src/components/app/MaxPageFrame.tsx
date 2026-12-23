import type { MaxFrame } from "@/lib/max-page-frame";

/**
 * Business Max page frame (approved demo v4, his 23 Dec 2026 22:41 word). Drawn above a sidebar folder's own page,
 * only on Business Max. The folder's own screens stay as they are; the Max text rules in max-skin-pure.ts give them Max's text.
 */
export function MaxPageFrame({ frame }: { frame: MaxFrame }) {
  return (
    <div data-ax-max-frame="" className="shrink-0 px-ax-5 pt-ax-5">
      <p data-ax-max-crumb="" className="text-[13px] font-medium">
        {frame.section} <span>/ {frame.tab}</span>
      </p>
      <p data-ax-max-title="" role="presentation">
        {frame.name}
      </p>
      <div data-ax-max-why="" className="mt-4 rounded-[14px] px-4 py-3">
        <b>What this is for</b>
        <span>{frame.purpose}</span>
      </div>
    </div>
  );
}
