import type { ReactNode } from "react";

import { PlanMark } from "@/components/site/price/PlanMark";

/** The sign of his package after the payment (his 1 Jan 2027 05:23 word: "USE KE PACKAGE KA LOGO AYE GA BASIC IS ACTIVATED"). */
export function Activated({ plan, name, children }: { plan: string; name: string; children?: ReactNode }) {
  return (
    <div role="status" className="text-center" data-testid="activated">
      <span className="mx-auto block size-16 [&>svg]:size-full">
        <PlanMark plan={plan} />
      </span>
      <p className="mt-3 text-xl font-semibold text-foreground">{name} is activated.</p>
      {children && <div className="mt-1 text-sm leading-relaxed text-muted-foreground">{children}</div>}
    </div>
  );
}
