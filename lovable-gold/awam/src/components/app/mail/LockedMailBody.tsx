/**
 * AWAM AW-PQC N2: a locked mail opened ON THIS DEVICE (approved demo v3 words). The locked bytes never leave the browser; the secret key never leaves this
 * device; the opened words live only in this screen's memory (nothing is written to storage or sent to the server). Every package that receives a locked
 * mail sees this box; making a key on the device is Business Premium and Business Max (Settings, Mail security).
 */
import { useState } from "react";
import { Download, Lock, LockOpen } from "lucide-react";

import { type OpenedMail, openLockedMail } from "@/lib/mail-device-key";

function fileUrl(f: OpenedMail["files"][number]): string {
  return URL.createObjectURL(new Blob([f.bytes as BlobPart], { type: f.type || "application/octet-stream" }));
}

export function LockedMailBody({ body, addresses }: { body: string; addresses: string[] }) {
  const [state, setState] = useState<"locked" | "opening" | "opened" | "refused">("locked");
  const [mail, setMail] = useState<OpenedMail | null>(null);
  const [reason, setReason] = useState("");

  const open = async () => {
    setState("opening");
    const r = await openLockedMail(body, addresses);
    if (r.ok) {
      setMail(r.mail);
      setState("opened");
    } else {
      setReason(r.reason);
      setState("refused");
    }
  };

  if (state === "opened" && mail) {
    return (
      <div className="mt-ax-3 rounded-xl border border-border p-ax-3" data-testid="locked-mail-opened">
        <p className="mb-2 flex items-center gap-1.5 text-[12px] font-medium text-[var(--success,#16a34a)]">
          <LockOpen className="size-3.5" aria-hidden /> Opened on this device
        </p>
        {mail.subject ? <p className="mb-2 text-[14px] font-semibold text-foreground">{mail.subject}</p> : null}
        <p className="whitespace-pre-wrap text-[13px] leading-relaxed text-foreground">{mail.text}</p>
        {mail.files.length > 0 && (
          <ul className="mt-ax-3 flex flex-wrap gap-2">
            {mail.files.map((f, i) => (
              <li key={`${f.name}-${i}`}>
                <a
                  href={fileUrl(f)}
                  download={f.name}
                  className="flex min-h-9 items-center gap-1.5 rounded-lg border border-border px-2 py-1 text-[12px] text-foreground hover:bg-muted"
                >
                  <Download className="size-3.5" aria-hidden /> {f.name}
                </a>
              </li>
            ))}
          </ul>
        )}
      </div>
    );
  }

  return (
    <div className="mt-ax-3 rounded-xl border border-border p-ax-3" data-testid="locked-mail">
      <p className="flex items-center gap-1.5 text-[14px] font-semibold text-foreground">
        <Lock className="size-4" aria-hidden /> This mail is locked
      </p>
      <p className="mt-1 text-[13px] text-muted-foreground">Only you can open it, here on this device.</p>
      {state === "refused" ? <p className="mt-2 text-[12px] text-destructive" role="alert">{reason}</p> : null}
      <button
        type="button"
        onClick={() => void open()}
        disabled={state === "opening"}
        className="mt-ax-3 inline-flex min-h-11 items-center gap-2 rounded-lg bg-primary px-4 text-[13px] font-medium text-primary-foreground disabled:opacity-60"
      >
        <LockOpen className="size-4" aria-hidden /> {state === "opening" ? "Opening..." : "Open this mail"}
      </button>
    </div>
  );
}
