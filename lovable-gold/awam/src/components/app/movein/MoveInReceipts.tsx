/**
 * Move-In M4 on the customer page (AWAM only, every package): a signed receipt of every step of the move, checked on this device.
 * The list comes from the engine door movein.receipts (SQL E253); each receipt is checked with the kernel before a tick is shown (movein-receipt.ts).
 * One build for phone, tablet and computer: every control is at least 44 px high, no technology word on the screen.
 */
import { useState } from "react";

import {
  checkStage, fetchStageReceipt, receiptWords, stageLineWords, stageListUsable, stageReceiptFile, useMoveInReceipts,
  type ReceiptCheck, type StageLine,
} from "@/lib/movein-receipt";

const BTN = "ax-press ax-tap min-h-11 rounded-lg border px-3 text-sm font-medium disabled:opacity-60";

function dayWords(at: string): string {
  const d = new Date(at);
  if (Number.isNaN(d.getTime())) return at;
  return d.toLocaleString(undefined, { day: "numeric", month: "short", year: "numeric", hour: "2-digit", minute: "2-digit" });
}

export function MoveInReceipts({ dealId }: { dealId: string }) {
  const q = useMoveInReceipts(dealId);
  if (q.isLoading) return null;
  if (q.isError || !stageListUsable(q.data)) return null;
  const lines = q.data.lines;
  if (lines.length === 0) return null;
  return (
    <section aria-label="Signed receipts of your move" className="space-y-3 rounded-xl border p-4">
      <h2 className="text-base font-semibold">Signed receipts</h2>
      <p className="text-sm text-muted-foreground">Every step of your move gets a signed receipt. Your device checks each one before it shows a tick.</p>
      <ol className="space-y-2">
        {lines.map((l) => (
          <ReceiptRow key={l.seq} dealId={dealId} line={l} />
        ))}
      </ol>
    </section>
  );
}

function ReceiptRow({ dealId, line }: { dealId: string; line: StageLine }) {
  const [check, setCheck] = useState<ReceiptCheck | null>(null);
  const [busy, setBusy] = useState(false);

  const run = async () => {
    setBusy(true);
    setCheck(null);
    setCheck(await checkStage(dealId, line));
    setBusy(false);
  };

  const download = async () => {
    try {
      const r = await fetchStageReceipt(dealId, line.seq);
      const blob = new Blob([stageReceiptFile(dealId, line, r)], { type: "application/json" });
      const url = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = url;
      a.download = `move-in-receipt-step-${line.step}-${line.seq}.json`;
      a.click();
      URL.revokeObjectURL(url);
    } catch {
      setCheck({ ok: false, reason: "unreachable" });
    }
  };

  return (
    <li className="flex flex-wrap items-center gap-3 rounded-lg border p-3">
      <div className="min-w-0 flex-1">
        <p className="text-sm font-medium">{stageLineWords(line)}</p>
        <p className="text-xs text-muted-foreground">{dayWords(line.at)}</p>
        {(check || busy) && (
          <p role="status" className={`mt-1 text-xs ${check?.ok ? "text-emerald-600 dark:text-emerald-400" : "text-muted-foreground"}`}>
            {check?.ok ? "✓ " : ""}
            {receiptWords(busy ? null : check)}
          </p>
        )}
      </div>
      <div className="flex gap-2">
        <button type="button" className={BTN} onClick={run} disabled={busy}>
          Check receipt
        </button>
        <button type="button" className={BTN} onClick={download}>
          Download
        </button>
      </div>
    </li>
  );
}
