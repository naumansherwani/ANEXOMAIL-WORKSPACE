import { createFileRoute } from "@tanstack/react-router";

import { MaxFooterSettings } from "@/components/app/mail/max/MaxFooterSettings";
import { MaxMailKey } from "@/components/app/mailkey/MaxMailKey";
import { PremiumMailKey } from "@/components/app/mailkey/PremiumMailKey";
import { useAuth } from "@/lib/auth";
import { isMaxPlan, isPremiumPlan, surfaceFromSession } from "@/lib/plan-surface";

/** Settings > Mail security (SQL E260 + E261, his demo v2 approval 22 Dec 2026): each of the two packages gets its OWN screen file; every other package gets the one plain line. */
export const Route = createFileRoute("/app/settings/mailkey")({
  head: () => ({ meta: [{ title: "Settings · Mail security — ANEXOMAIL Workspace" }, { name: "robots", content: "noindex" }] }),
  component: MailKeyPage,
});

function MailKeyPage() {
  const { session, organisation } = useAuth();
  const { billed } = surfaceFromSession(session?.user, organisation?.slug);
  // his 23 Dec 2026 22:13 word: a decent gap on both sides, the Hub way (the other Settings pages use the same frame)
  const frame = "mx-auto grid w-full max-w-5xl gap-6 px-6 py-8 md:px-10";
  if (isMaxPlan(billed))
    return (
      <div className={frame}>
        <MaxMailKey />
        <MaxFooterSettings />
      </div>
    );
  if (isPremiumPlan(billed)) return <div className={frame}><PremiumMailKey /></div>;
  return <p className="px-6 py-8 text-[15px] font-semibold">This page is not part of your plan</p>;
}
