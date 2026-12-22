// Business Max compose guards (his 23 Dec 2026 02:18 list, P0 and P1).
// 1 outside-company banner, 2 look-alike (spoof) warning, 3 lock state per recipient
// (post-quantum key found or not; the "always lock" company never sends without it),
// 4 the same draft open in another tab of this browser, 5 internal notes are removed on send,
// 6 the company footer that is added by the server and cannot be edited.
// Plain words only, no technology word on the screen. Every answer comes from the server or the pure rules.
import { useEffect, useMemo, useRef, useState } from "react";
import { useQuery } from "@tanstack/react-query";
import { fetchFreshKey } from "@/lib/mail-key-watch";
import { rpc } from "@/lib/rpc";
import { recipientsOf, outsideRecipients, lookalikeOf, domainOf, hasNotes } from "@/lib/compose-checks";

type Props = {
  to: string;
  cc: string;
  bcc: string;
  from: string;
  body: string;
  draftId?: string;
  lockOn: boolean;
  alwaysLock: boolean;
};

export type FooterAnswer = { ok: boolean; text?: string | null; locked?: boolean };
export const fetchCompanyFooter = () => rpc<FooterAnswer>("mail.footer.get", {});

const MAX_LOOKUPS = 20;

export function MaxComposeGuards({ to, cc, bcc, from, body, draftId, lockOn, alwaysLock }: Props) {
  const list = useMemo(() => recipientsOf(to, cc, bcc), [to, cc, bcc]);
  const own = from.includes("@") ? domainOf(from) : "";
  const outside = outsideRecipients(list, own);
  const trusted = useMemo(() => [own, "anexomail.com"].filter(Boolean), [own]);
  const spoof = list
    .map((a) => ({ a, like: lookalikeOf(domainOf(a), trusted) }))
    .filter((x) => x.like);

  // lock state per recipient, asked once per address, at most 20 addresses
  const [locks, setLocks] = useState<Record<string, "yes" | "no" | "wait">>({});
  const asked = useRef(new Set<string>());
  useEffect(() => {
    if (!lockOn) return;
    const t = setTimeout(() => {
      for (const a of list.slice(0, MAX_LOOKUPS)) {
        if (asked.current.has(a)) continue;
        asked.current.add(a);
        setLocks((m) => ({ ...m, [a]: "wait" }));
        fetchFreshKey(a)
          .then((r) => setLocks((m) => ({ ...m, [a]: r?.ok && r.key ? "yes" : "no" })))
          .catch(() => setLocks((m) => ({ ...m, [a]: "no" })));
      }
    }, 600);
    return () => clearTimeout(t);
  }, [list, lockOn]);

  // the same draft open in another tab of this browser
  const [otherTab, setOtherTab] = useState(false);
  useEffect(() => {
    if (!draftId || typeof BroadcastChannel === "undefined") return;
    const me = Math.random().toString(36).slice(2);
    const ch = new BroadcastChannel(`ax-draft-${draftId}`);
    ch.onmessage = (e) => {
      if (e.data?.from === me) return;
      if (e.data?.kind === "here") { setOtherTab(true); ch.postMessage({ kind: "also", from: me }); }
      if (e.data?.kind === "also") setOtherTab(true);
      if (e.data?.kind === "gone") setOtherTab(false);
    };
    ch.postMessage({ kind: "here", from: me });
    return () => { ch.postMessage({ kind: "gone", from: me }); ch.close(); };
  }, [draftId]);

  const footer = useQuery({ queryKey: ["mail", "company-footer"], queryFn: fetchCompanyFooter, retry: false, staleTime: 300_000 });
  const missing = list.filter((a) => locks[a] === "no");

  return (
    <div data-ax-guards="" className="flex flex-col gap-1.5">
      {otherTab ? (
        <p data-ax-guard="warn" role="status">This draft is also open in another tab. Changes made there may overwrite this one.</p>
      ) : null}
      {spoof.length ? (
        <p data-ax-guard="danger" role="alert">
          {spoof.map((s) => `${s.a} looks like ${s.like}, but it is a different address.`).join(" ")} Check it before you send.
        </p>
      ) : null}
      {outside.length ? (
        <p data-ax-guard="info">
          {outside.length === 1 ? `${outside[0]} is outside your company.` : `${outside.length} people are outside your company.`}
        </p>
      ) : null}
      {lockOn && list.length ? (
        <ul data-ax-lockchips="" aria-label="Lock for each person">
          {list.slice(0, MAX_LOOKUPS).map((a) => (
            <li key={a} data-ax-lockchip={locks[a] ?? "wait"}>
              {a} · {locks[a] === "yes" ? "Locked for this person" : locks[a] === "no" ? "No key" : "Checking"}
            </li>
          ))}
        </ul>
      ) : null}
      {lockOn && missing.length ? (
        <p data-ax-guard={alwaysLock ? "danger" : "warn"}>
          {alwaysLock
            ? "Your company locks every mail. It will not be sent while someone has no key."
            : "Someone has no key, so this mail will be sent without the lock."}
        </p>
      ) : null}
      {hasNotes(body) ? (
        <p data-ax-guard="info">Notes written as [[note: …]] stay with you. They are removed when the mail is sent.</p>
      ) : null}
      {footer.data?.ok && footer.data.text ? (
        <div data-ax-footer="" aria-label="Company footer">
          <small>Added by your company{footer.data.locked ? ", can not be changed" : ""}</small>
          <pre>{footer.data.text}</pre>
        </div>
      ) : null}
    </div>
  );
}
