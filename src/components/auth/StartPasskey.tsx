import { useState } from "react";

import { FingerMark } from "@/components/auth/FingerMark";
import { BrandSpinner } from "@/components/state/BrandLoader";
import { Button } from "@/components/ui/button";
import { makeStartPasskey, READER_WORDS, type KeyReader } from "@/lib/start-passkey";

/** Step two of Create your workspace: his passkey, before the payment. He may leave it for later; the payment never waits for it. */
export function StartPasskey({ visit, ready, paying, onPay, onBack, onForget }: { visit: string; ready: KeyReader | null; paying: boolean; onPay: () => void; onBack: () => void; onForget: () => void }) {
  const [made, setMade] = useState<KeyReader | null>(ready);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const make = async () => {
    setError(null);
    setBusy(true);
    try {
      setMade(await makeStartPasskey(visit));
    } catch (e) {
      setError(e instanceof Error ? e.message : "The passkey could not be made. Please try again.");
    } finally {
      setBusy(false);
    }
  };
  return (
    <section className="min-w-0 max-w-xl" aria-labelledby="sp-title" data-testid="start-passkey">
      <p className="text-[13px] font-semibold text-muted-foreground">ANEXOMAIL Authentication</p>
      <h1 id="sp-title" className="mt-1 text-3xl text-foreground md:text-4xl">{made ? "Your passkey is ready" : "Make your passkey"}</h1>
      <p className="mt-3 text-base leading-relaxed text-muted-foreground">
        {made ? `${READER_WORDS[made]}. It opens your account after the payment.` : "You sign in with your finger, your face or the PIN of your device. There is no password to type."}
      </p>
      <div className="mt-7 rounded-xl border border-border p-5">
        <FingerMark className={made ? "size-14 text-primary" : "size-14 text-muted-foreground"} />
        {!made && (
          <ul className="mt-4 space-y-1.5 text-sm leading-relaxed text-muted-foreground">
            <li>Use this laptop, your phone, or a fingerprint key on a cable.</li>
            <li>Your fingerprint stays on your device. We never see it.</li>
            <li>If you do not pay, what you made here is removed.</li>
          </ul>
        )}
        {error && (
          <p role="alert" className="mt-4 text-sm text-destructive">
            {error}
          </p>
        )}
        <div className="mt-5 flex flex-wrap gap-3">
          {made ? (
            <Button type="button" className="min-h-12 w-full sm:w-auto sm:px-9" onClick={onPay} disabled={paying}>
              {paying && <BrandSpinner className="size-4" />}
              {paying ? "Opening the payment…" : "Continue to payment"}
            </Button>
          ) : (
            <>
              <Button type="button" className="min-h-12 w-full sm:w-auto sm:px-9" onClick={() => void make()} disabled={busy || paying}>
                {busy ? <BrandSpinner className="size-4" /> : <FingerMark className="size-5" />}
                {busy ? "Look at your device…" : "Make my passkey"}
              </Button>
              <Button type="button" variant="outline" className="min-h-12 w-full sm:w-auto" onClick={onPay} disabled={busy || paying}>
                {paying ? "Opening the payment…" : "I will make it after the payment"}
              </Button>
            </>
          )}
        </div>
      </div>
      <p className="mt-4 flex flex-wrap gap-x-6 text-sm">
        <button type="button" className="min-h-11 font-semibold text-foreground underline-offset-4 hover:underline" onClick={onBack} disabled={busy || paying}>
          Change my details
        </button>
        <button type="button" className="min-h-11 text-muted-foreground underline-offset-4 hover:underline" onClick={onForget} disabled={busy || paying}>
          I changed my mind, remove this
        </button>
      </p>
      <p className="text-[12px] text-muted-foreground">Nothing is charged on this page.</p>
    </section>
  );
}
