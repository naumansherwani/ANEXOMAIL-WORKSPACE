/**
 * ORG-S3 (12 Dec 2026, checklist ORG-133): End access now, on a live emergency grant. The confirmation is on the page (no browser dialog).
 * The SQL door (E224 org_break_glass_revoke224) works even while writes are switched off, because ending access is a safety action; it writes a permanent ledger line.
 */
import { useState } from "react";

import { Button } from "@/components/ui/button";
import { notify } from "@/lib/notify";
import { useEndBreakGlass } from "@/lib/org";

const WORDS: Record<string, string> = {
  grant_not_active: "This emergency access has already ended.",
  grant_not_found: "This emergency access was not found. Refresh the page.",
  forbidden: "Only a workspace owner or admin can end emergency access. Ask your owner.",
};

export function EndAccessButton({ grantId }: { grantId: string }) {
  const [ask, setAsk] = useState(false);
  const [msg, setMsg] = useState("");
  const end = useEndBreakGlass();
  const yes = () =>
    end.mutate(
      { grant_id: grantId },
      {
        onSuccess: () => {
          setAsk(false);
          notify.done("Access ended", "The ledger has a permanent entry.");
        },
        onError: (e) => setMsg(WORDS[e.code ?? ""] ?? "We could not confirm the result. It may already be saved. Press Refresh to see the real state."),
      },
    );
  return (
    <div className="basis-full">
      {!ask ? (
        <Button variant="outline" className="ax-tap border-danger/50 text-danger" onClick={() => setAsk(true)}>
          End access now
        </Button>
      ) : (
        <div className="mt-ax-2 rounded-2xl border border-warning/40 bg-warning/5 p-ax-4" role="group" aria-label="End emergency access">
          <p className="text-[13px] font-bold text-foreground">End emergency access now?</p>
          <p className="ax-caption mt-1 text-muted-foreground">Everyone is notified and the ledger keeps a permanent entry. You can open it again later.</p>
          <div className="mt-ax-3 flex flex-wrap gap-2">
            <Button variant="destructive" className="ax-tap" disabled={end.isPending} onClick={yes}>
              {end.isPending ? "Ending…" : "End access"}
            </Button>
            <Button variant="secondary" className="ax-tap" disabled={end.isPending} onClick={() => setAsk(false)}>
              Keep it open
            </Button>
          </div>
        </div>
      )}
      {msg && (
        <p role="alert" className="ax-caption mt-ax-2 text-muted-foreground">
          {msg}
        </p>
      )}
    </div>
  );
}
