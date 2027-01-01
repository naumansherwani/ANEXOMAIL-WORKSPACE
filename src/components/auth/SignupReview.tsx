import { signUpAppeal } from "@/lib/account-doors";
import { useState } from "react";

import { Button } from "@/components/ui/button";
import { ApiError } from "@/lib/api";
import { collectDeviceSignals } from "@/lib/chat-safety";
import { deviceKeyProof } from "@/lib/device-key";

/**
 * Shown only after a sign-up is refused because this identity was blocked earlier.
 * One short request; a person on the ANEXOMAIL team reads it. No account is needed to ask.
 */
export function SignupReview({
  mailbox,
  recoveryEmail,
  held = false,
}: {
  mailbox: string;
  recoveryEmail: string;
  /** the account exists and waits on hold, or its hold ended: he asks from the sign-in page (SQL E299) */
  held?: boolean;
}) {
  const [statement, setStatement] = useState("");
  const [contact, setContact] = useState(recoveryEmail);
  const [state, setState] = useState<"idle" | "busy" | "sent">("idle");
  const [msg, setMsg] = useState<string | null>(null);

  const send = async () => {
    setState("busy");
    setMsg(null);
    try {
      await signUpAppeal({
        email: mailbox,
        recovery_email: recoveryEmail,
        contact,
        statement,
        signals: collectDeviceSignals(),
        device_proof: await deviceKeyProof(mailbox),
      });
      setState("sent");
    } catch (e) {
      setState("idle");
      setMsg(e instanceof ApiError ? e.message : "We could not send it. Try again in a minute.");
    }
  };

  if (state === "sent") {
    return (
      <p className="ax-caption text-muted-foreground" role="status">
        {held ? "Request received. A person will read it. If it is accepted, we write to your recovery address and you can sign in." : "Request received. A person will read it. If it is approved, just try signing up again."}
      </p>
    );
  }
  return (
    <div className="grid gap-2 rounded-lg border border-border p-3">
      <p className="ax-caption text-muted-foreground">
        {held ? "Ask a person to look at your account. Write the recovery address of this account and what happened (20+ characters)." : "Think this is a mistake? Tell us what happened (20+ characters). We keep your address only to answer you."}
      </p>
      <input
        value={contact}
        onChange={(e) => setContact(e.target.value)}
        placeholder={held ? "Your recovery address" : "An email we can reach you on"}
        aria-label={held ? "Your recovery address" : "An email we can reach you on"}
        autoComplete="off"
        className="h-11 rounded-md border border-input bg-background px-3 text-sm"
      />
      <textarea
        value={statement}
        onChange={(e) => setStatement(e.target.value.slice(0, 20000))}
        rows={5}
        placeholder="What happened?"
        aria-label="What happened?"
        className="rounded-md border border-input bg-background px-3 py-2 text-sm"
      />
      {held && !mailbox && <p className="ax-caption text-foreground">Write your ANEXOMAIL address above first.</p>}
      {msg && (
        <p role="alert" className="ax-caption text-destructive">
          {msg}
        </p>
      )}
      <Button
        type="button"
        variant="outline"
        disabled={state === "busy" || !mailbox || statement.trim().length < 20 || !contact.includes("@")}
        onClick={send}
      >
        {state === "busy" ? "Sending…" : "Ask for a review"}
      </Button>
    </div>
  );
}
