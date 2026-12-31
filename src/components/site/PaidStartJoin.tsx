import { useQueryClient } from "@tanstack/react-query";
import { useEffect } from "react";

import { useAuth } from "@/lib/auth";
import { notify } from "@/lib/notify";
import { joinPaidStart } from "@/lib/signup-flow";

/** After any sign-in, on any page: a plan paid before the account existed is switched on for it. Without such a payment nothing is asked. */
export function PaidStartJoin() {
  const { status, session } = useAuth();
  const client = useQueryClient();
  const user = status === "signed-in" ? session?.user.id : undefined;
  useEffect(() => {
    if (!user) return;
    let live = true;
    void joinPaidStart().then((r) => {
      if (!live) return;
      if (r.joined) {
        notify.done("Your plan is on", "Everything of your package is open now.");
        void client.invalidateQueries();
      } else if (r.problem) notify.failed("Your new payment needs a look", { description: r.problem });
    });
    return () => {
      live = false;
    };
  }, [user, client]);
  return null;
}
