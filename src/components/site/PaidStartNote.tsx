import { useState } from "react";
import { Activated } from "@/components/site/Activated";

import { carryLink, startKey, type StartState } from "@/lib/signup-flow";

/** Above the sign-up form of a visitor who has paid: what is paid, and a link to go on from another device. */
export function PaidStartNote({ paid }: { paid: StartState }) {
  const [copied, setCopied] = useState<"" | "yes" | "no">("");
  const here = paid.step === "paid";
  return (
    <div role="status" className="rounded-xl border border-border bg-muted/40 p-4 text-left">
      {here ? (
        <Activated plan={paid.plan} name={paid.label ?? "Your plan"}>
          {paid.passkey?.ready ? "Your passkey is ready." : null}
        </Activated>
      ) : (
        <p className="text-sm font-semibold text-foreground">Your payment is being checked. It is safe.</p>
      )}
      <p className="mt-1 text-[13px] leading-relaxed text-muted-foreground">
        {here ? "Choose your address and your password for recovery. Then you sign in with your passkey." : "Create your account now. The plan opens by itself when the check is done."}{" "}
        <button
          type="button"
          className="mt-1 block min-h-8 text-left font-semibold text-cyan-accent underline-offset-2 hover:underline"
          onClick={() => {
            const k = startKey();
            if (!k) return;
            navigator.clipboard.writeText(carryLink(window.location.origin, k)).then(
              () => setCopied("yes"),
              () => setCopied("no"),
            );
          }}
        >
          {copied === "yes" ? "Link copied. Keep it to yourself." : copied === "no" ? "The link could not be copied here." : "Use another device? Copy your private link"}
        </button>
      </p>
    </div>
  );
}
