// Business Max: the company footer (legal words). Owner or admin writes it; the server adds it to every mail (SQL E264).
// Save = dry run first (the database answers whether it is allowed), then apply. Plain text only.
import { useEffect, useState } from "react";

import { rpc } from "@/lib/rpc";
import { notify } from "@/lib/notify";
import { fetchCompanyFooter } from "@/components/app/mail/max/MaxComposeGuards";

export const FOOTER_MAX = 2000;

export function MaxFooterSettings() {
  const [text, setText] = useState("");
  const [locked, setLocked] = useState(true);
  const [state, setState] = useState<"loading" | "ready" | "failed">("loading");
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    fetchCompanyFooter()
      .then((f) => {
        if (!f.ok) return setState("failed");
        setText(f.text ?? "");
        if (f.text) setLocked(Boolean(f.locked));
        setState("ready");
      })
      .catch(() => setState("failed"));
  }, []);

  const save = async () => {
    setBusy(true);
    try {
      await rpc("mail.footer.set", { text, locked, apply: false });
      await rpc("mail.footer.set", { text, locked, apply: true });
      notify.done(text.trim() ? "Footer saved" : "Footer removed", text.trim() ? "It is added to every mail your company sends." : "Mail leaves without a footer.");
    } catch (e) {
      notify.failed("Not saved", { description: (e as { message?: string })?.message });
    } finally {
      setBusy(false);
    }
  };

  return (
    <section className="mx-6 my-6 max-w-2xl rounded-xl border border-border bg-popover p-5">
      <h2 className="text-[16px] font-semibold leading-snug">Company footer</h2>
      <p className="mt-2 text-[13px] leading-relaxed text-muted-foreground">
        The legal words under every mail your company sends. The server adds them, so a sender cannot remove them. Only an owner or admin can change this.
      </p>
      {state === "failed" ? (
        <p className="mt-3 text-[13px]">The footer could not be loaded. Please try again in a moment.</p>
      ) : (
        <>
          <textarea
            aria-label="Company footer text"
            className="mt-3 min-h-32 w-full rounded-lg border border-border bg-background p-3 text-[14px] leading-relaxed"
            maxLength={FOOTER_MAX}
            disabled={state !== "ready" || busy}
            value={text}
            onChange={(e) => setText(e.target.value)}
          />
          <p className="mt-1 text-[12px] text-muted-foreground">{text.length} of {FOOTER_MAX} characters. Plain text.</p>
          <label className="mt-3 flex min-h-11 items-center gap-2 text-[13px]">
            <input type="checkbox" checked={locked} onChange={(e) => setLocked(e.target.checked)} />
            Locked: senders cannot remove it
          </label>
          <button type="button" className="mt-3 min-h-11 rounded-lg bg-primary px-5 text-[14px] font-semibold text-primary-foreground disabled:opacity-50" disabled={state !== "ready" || busy} onClick={save}>
            {busy ? "Saving…" : "Save footer"}
          </button>
        </>
      )}
    </section>
  );
}
