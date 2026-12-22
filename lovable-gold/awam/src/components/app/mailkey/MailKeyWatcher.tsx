/**
 * KEY WATCH AT EVERY SIGN-IN (his approved demo v2, 22 Dec 2026, card "Key watch": "Har sign-in par device dekhta hai ke duniya ko wahi key mil rahi hai;
 * farq ho to laal alert aur Revoke"). Business Premium and Business Max only (the server answers entitled; no other package asks anything).
 * Once per sign-in on this device it runs the same check as the Mail security page (checkMailKey: key watch + the five checks with the Rust WASM kernel) for the
 * person's OWN mailboxes, and shows a red alert with one link to Settings > Mail security, where Revoke and "It was me" are. A failed look shows nothing (never a guess).
 */
import { Link, useRouterState } from "@tanstack/react-router";
import { useQuery } from "@tanstack/react-query";
import { ShieldAlert } from "lucide-react";

import { useAuth } from "@/lib/auth";
import { checkMailKey, fetchKeyList, watchNeedsOwner } from "@/lib/mail-key-watch";
import { isMaxPlan, isPremiumPlan, surfaceFromSession } from "@/lib/plan-surface";

export const KEY_WATCH_ALERT = "Your mail key changed without you, or its record failed a check on this device. Open Mail security now.";

async function lookAll(): Promise<string[]> {
  const list = await fetchKeyList();
  if (!list?.ok || !list.entitled) return [];
  const mine = list.mailboxes.filter((b) => b.mine).slice(0, 10);
  const looks = await Promise.all(mine.map((b) => checkMailKey(b.address_id, b.address).then((l) => (watchNeedsOwner(l) ? b.address : null)).catch(() => null)));
  return looks.filter((a): a is string => Boolean(a));
}

export function MailKeyWatcher() {
  const { session, organisation } = useAuth();
  const { billed } = surfaceFromSession(session?.user, organisation?.slug);
  const entitled = isMaxPlan(billed) || isPremiumPlan(billed);
  const pathname = useRouterState({ select: (s) => s.location.pathname });
  // once per sign-in: the key carries the signed-in person, so the next person on this device is looked at again
  const q = useQuery({ queryKey: ["mailkey", "signin-watch", session?.user?.id ?? ""], queryFn: lookAll, enabled: entitled && Boolean(session?.user?.id), retry: false, staleTime: Infinity, gcTime: Infinity });
  const hit = q.data ?? [];
  if (!entitled || hit.length === 0 || pathname.startsWith("/app/settings/mailkey")) return null;
  return (
    <div role="alert" data-testid="mail-key-watch-alert" className="fixed inset-x-3 top-3 z-50 mx-auto flex max-w-xl items-start gap-2 rounded-xl border border-red-500/60 bg-red-950/90 px-3 py-2.5 text-[13px] leading-snug text-red-50 shadow-elev-1">
      <ShieldAlert className="mt-0.5 size-4 shrink-0" aria-hidden="true" />
      <p className="flex-1">
        {KEY_WATCH_ALERT} <span className="font-semibold">{hit.join(", ")}</span>{" "}
        <Link to="/app/settings/mailkey" className="inline-flex min-h-[44px] items-center font-semibold underline underline-offset-2">
          Open Mail security
        </Link>
      </p>
    </div>
  );
}
