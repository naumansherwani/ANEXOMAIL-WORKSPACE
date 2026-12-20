/**
 * Payment receipts on the Billing page (AWAM, every package; SQL E250 section 7c). The list comes from the engine door billing.receipts; each receipt is
 * checked with the kernel against the Polar engine's own key before a tick is shown (payment-receipt.ts). No receipt yet = this section is not shown.
 * One build for phone, tablet and computer: every control is at least 44 px high, no technology word on the screen.
 */
import { useState } from "react";

import {
  checkPayment, fetchPaymentReceipt, paymentCheckWords, paymentReceiptFile, paymentRowWords, paymentRowsUsable, usePaymentReceipts,
  type PaymentCheck, type PaymentRow,
} from "@/lib/payment-receipt";

const BTN = "ax-press ax-tap min-h-11 rounded-lg border px-3 text-sm font-medium disabled:opacity-60";

function dayWords(at: string): string {
  const d = new Date(at);
  if (Number.isNaN(d.getTime())) return at;
  return d.toLocaleString(undefined, { day: "numeric", month: "short", year: "numeric", hour: "2-digit", minute: "2-digit" });
}

function amountWords(r: PaymentRow): string | null {
  if (r.kind !== "confirm" || r.amount === null || r.amount === undefined) return null;
  const n = Number(r.amount);
  if (!Number.isFinite(n)) return null;
  try {
    return new Intl.NumberFormat(undefined, { style: "currency", currency: (r.currency || "GBP").toUpperCase() }).format(n);
  } catch {
    return `${n.toFixed(2)} ${r.currency ?? ""}`.trim();
  }
}

export function PaymentReceipts() {
  const q = usePaymentReceipts();
  if (q.isLoading || q.isError || !paymentRowsUsable(q.data)) return null;
  const rows = q.data.receipts;
  if (rows.length === 0) return null;
  return (
    <section aria-label="Payment receipts" className="mt-ax-8 space-y-3 rounded-xl border p-4">
      <h3 className="ax-heading text-foreground">Payment receipts</h3>
      <p className="text-sm text-muted-foreground">Every payment gets a signed receipt from our payment system. Your device checks each one before it shows a tick.</p>
      <ol className="space-y-2">
        {rows.map((r) => (
          <PaymentRowItem key={r.seq} row={r} />
        ))}
      </ol>
    </section>
  );
}

function PaymentRowItem({ row }: { row: PaymentRow }) {
  const [check, setCheck] = useState<PaymentCheck | null>(null);
  const [busy, setBusy] = useState(false);
  const amount = amountWords(row);

  const run = async () => {
    setBusy(true);
    setCheck(null);
    setCheck((await checkPayment(row)).check);
    setBusy(false);
  };

  const download = async () => {
    try {
      const r = await fetchPaymentReceipt(row.intent, row.seq);
      const blob = new Blob([paymentReceiptFile(r)], { type: "application/json" });
      const url = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = url;
      a.download = `payment-receipt-${row.seq}.json`;
      a.click();
      URL.revokeObjectURL(url);
    } catch {
      setCheck({ ok: false, reason: "unreachable" });
    }
  };

  return (
    <li className="flex flex-wrap items-center gap-3 rounded-lg border p-3">
      <div className="min-w-0 flex-1">
        <p className="text-sm font-medium">{paymentRowWords(row)}{amount ? ` · ${amount}` : ""}</p>
        <p className="text-xs text-muted-foreground">{dayWords(row.at)}</p>
        {(check || busy) && (
          <p role="status" className={`mt-1 text-xs ${check?.ok ? "text-emerald-600 dark:text-emerald-400" : "text-muted-foreground"}`}>
            {check?.ok ? "✓ " : ""}
            {paymentCheckWords(busy ? null : check)}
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
