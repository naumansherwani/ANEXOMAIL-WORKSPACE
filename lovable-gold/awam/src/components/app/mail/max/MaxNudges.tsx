// Business Max: mails you sent that got no answer for 3 days or more (door mail.max.nudges, SQL E264 mail_nudges264).
import { Link } from "@tanstack/react-router";
import { useQuery } from "@tanstack/react-query";
import { useState } from "react";

import { rpc } from "@/lib/rpc";
import { nudgeWords, type Nudge } from "@/lib/nudge-pure";

export function MaxNudges() {
  const [open, setOpen] = useState(false);
  const q = useQuery({
    queryKey: ["mail", "nudges"],
    queryFn: () => rpc<{ ok: boolean; nudges?: Nudge[] }>("mail.max.nudges", { days: 3 }),
    staleTime: 5 * 60_000,
    retry: false,
  });
  const list = q.data?.ok ? (q.data.nudges ?? []) : [];
  if (list.length === 0) return null;
  return (
    <div className="mx-3 my-2 rounded-lg border border-border bg-popover text-[13px]">
      <button type="button" aria-expanded={open} className="flex min-h-11 w-full items-center px-3 text-left font-semibold" onClick={() => setOpen((v) => !v)}>
        {list.length === 1 ? "1 mail is waiting for an answer" : `${list.length} mails are waiting for an answer`}
      </button>
      {open && (
        <ul className="max-h-56 overflow-y-auto border-t border-border">
          {list.map((n) => (
            <li key={n.thread_id}>
              <Link to="/app/mail/$folder/$threadId" params={{ folder: "sent", threadId: n.thread_id }} className="block px-3 py-2">
                <span className="block truncate font-medium">{n.subject}</span>
                <span className="block truncate text-[12px] text-muted-foreground">{nudgeWords(n)}</span>
              </Link>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
