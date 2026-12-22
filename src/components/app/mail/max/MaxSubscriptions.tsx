/**
 * Business Max, demo v3 "Manage subscriptions": senders who mail often, one press stops their mail.
 * The server records the choice and gives back the sender's own https unsubscribe address; the person's browser opens it.
 * Anexomail's server never visits that address.
 */
import { X } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { createPortal } from "react-dom";

import { safeUnsubLink, useMaxSubs, useMaxUnsubscribe } from "@/lib/max-mailbox";

export function MaxSubscriptions({ onClose }: { onClose: () => void }) {
  const subs = useMaxSubs(true);
  const stop = useMaxUnsubscribe();
  const [done, setDone] = useState<Record<string, { name: string; link: string | null }>>({});
  const [note, setNote] = useState<string | null>(null);
  const close = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    close.current?.focus();
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") onClose();
    };
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  }, [onClose]);

  const rows = subs.data?.subscriptions ?? [];
  const stopped = Object.entries(done);

  if (typeof document === "undefined") return null;
  return createPortal(
    <>
      <div className="mxv3-scrim" onClick={onClose} aria-hidden="true" />
      <div className="mxv3-sheet" role="dialog" aria-modal="true" aria-label="Manage subscriptions" data-max-subs>
        <header>
          <h2>Manage subscriptions</h2>
          <button ref={close} type="button" aria-label="Close" onClick={onClose}>
            <X size={16} aria-hidden="true" />
          </button>
        </header>
        <div className="mxv3-sb">
          <p>Senders who mail you often. One press stops their mail.</p>
          {note && <p role="alert">{note}</p>}
          {subs.isPending ? (
            <p>Loading…</p>
          ) : subs.error ? (
            <p role="alert">{subs.error.message}</p>
          ) : rows.length === 0 && stopped.length === 0 ? (
            <p>No subscriptions found yet. A sender appears here when a mail carries an unsubscribe link.</p>
          ) : (
            <ul>
              {stopped.map(([id, v]) => (
                <li key={id}>
                  <span>{v.name}</span>
                  {v.link && (
                    <a href={v.link} target="_blank" rel="noopener noreferrer">
                      Open their page
                    </a>
                  )}
                  <button type="button" disabled>
                    Unsubscribed
                  </button>
                </li>
              ))}
              {rows
                .filter((r) => !done[r.id])
                .map((r) => (
                  <li key={r.id}>
                    <span title={r.sender}>
                      {r.name || r.sender}
                      <br />
                      <small>
                        {r.sender} · {r.mails} {r.mails === 1 ? "mail" : "mails"}
                      </small>
                    </span>
                    <button
                      type="button"
                      disabled={stop.isPending}
                      onClick={() => {
                        setNote(null);
                        stop.mutate(r.id, {
                          onSuccess: (a) => {
                            const link = safeUnsubLink(a.link);
                            setDone((d) => ({ ...d, [r.id]: { name: r.name || r.sender, link } }));
                            // A blocked pop-up is fine: the same address stays on the row as a link.
                            if (link) window.open(link, "_blank", "noopener,noreferrer");
                          },
                          onError: (e) => setNote((e as Error).message || "That did not work. Please try again."),
                        });
                      }}
                    >
                      Unsubscribe
                    </button>
                  </li>
                ))}
            </ul>
          )}
        </div>
      </div>
    </>,
    document.body,
  );
}
