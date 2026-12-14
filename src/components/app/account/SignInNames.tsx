// S5 TWO-ID (15 Dec 2026, SQL E242): the Account page section "Sign-in names". One account, two names: the company address (shown FIRST once it is
// added, his 15 Dec word) and name@anexomail.com (always on). Every rule lives in the database doors; this section shows their plain words.
import { useEffect, useState } from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";

import { Button } from "@/components/ui/button";
import { addSignInName, removeSignInName, signInNames, type SignInNames as Names } from "@/lib/account-doors";
import { ApiError } from "@/lib/api";
import { notify } from "@/lib/notify";
import { signalPasskeyName } from "@/lib/passkey-signal";
import { signInNamesView } from "@/lib/signin-names-pure";

export const SIGNIN_NAMES_KEY = ["auth", "signin-names"] as const;

export function SignInNamesSection({ accountId, email }: { accountId: string; email: string }) {
  const queryClient = useQueryClient();
  const [pick, setPick] = useState("");
  const [confirmRemove, setConfirmRemove] = useState(false);
  const names = useQuery<Names, ApiError>({ queryKey: SIGNIN_NAMES_KEY, queryFn: () => signInNames(), retry: false });
  const view = signInNamesView(names.data ?? null, email);

  // the passkey manager shows the name the person signs in with (Chrome, Edge, Safari; Firefox keeps its old label)
  useEffect(() => {
    if (names.data?.display_name) void signalPasskeyName(accountId, names.data.display_name);
  }, [accountId, names.data?.display_name]);

  const add = useMutation({
    mutationFn: (address: string) => addSignInName(address),
    onSuccess: (a) => {
      notify.done("Company address added", `You can now sign in with ${a.address} too.`);
      setPick("");
      void queryClient.invalidateQueries({ queryKey: SIGNIN_NAMES_KEY });
    },
    onError: (e: ApiError) => notify.failed("Could not add that address", { description: e.message || "Try again in a minute." }),
  });
  const remove = useMutation({
    mutationFn: (id: string) => removeSignInName(id),
    onSuccess: () => {
      notify.done("Company address removed", "Your @anexomail.com name keeps working.");
      setConfirmRemove(false);
      void queryClient.invalidateQueries({ queryKey: SIGNIN_NAMES_KEY });
    },
    onError: (e: ApiError) => notify.failed("Could not remove that address", { description: e.message || "Try again in a minute." }),
  });

  // an engine that does not have these doors yet: the section is not shown at all (nothing is faked)
  if (names.isError || (!names.isLoading && !names.data)) return null;
  const chosen = pick || view.candidates[0] || "";

  return (
    <section className="rounded-xl border border-border bg-card p-ax-4" data-ax-signin-names>
      <h2 className="ax-label text-foreground">Sign-in names</h2>
      <p className="mt-1 text-sm text-muted-foreground">You can sign in with either name. Both open the same account.</p>
      {names.isLoading ? (
        <p className="mt-ax-3 text-sm text-muted-foreground">Loading…</p>
      ) : (
        <ul className="mt-ax-3 divide-y divide-border rounded-lg border border-border">
          {view.rows.map((r) => (
            <li key={r.address} className="flex flex-wrap items-center justify-between gap-ax-2 px-ax-3 py-ax-2">
              <div className="min-w-0">
                <p className="truncate text-sm font-semibold text-foreground">{r.address}</p>
                <p className="text-xs text-muted-foreground">{r.note}</p>
              </div>
              {r.removable && view.activeId ? (
                confirmRemove ? (
                  <div className="flex flex-wrap items-center gap-ax-2">
                    <span className="text-xs text-muted-foreground">Your @anexomail.com name keeps working.</span>
                    <Button variant="destructive" className="min-h-11 sm:min-h-9" disabled={remove.isPending} onClick={() => remove.mutate(view.activeId as string)}>
                      Remove
                    </Button>
                    <Button variant="outline" className="min-h-11 sm:min-h-9" onClick={() => setConfirmRemove(false)}>
                      Keep
                    </Button>
                  </div>
                ) : (
                  <Button variant="outline" className="min-h-11 sm:min-h-9" onClick={() => setConfirmRemove(true)}>
                    Remove
                  </Button>
                )
              ) : null}
            </li>
          ))}
        </ul>
      )}
      {view.canAdd ? (
        <div className="mt-ax-3 flex flex-wrap items-center gap-ax-2">
          {view.candidates.length > 1 ? (
            <select
              aria-label="Your company address"
              className="h-11 min-w-0 flex-1 rounded-md border border-border bg-background px-3 text-sm text-foreground sm:h-9"
              value={chosen}
              onChange={(e) => setPick(e.target.value)}
            >
              {view.candidates.map((c) => (
                <option key={c} value={c}>
                  {c}
                </option>
              ))}
            </select>
          ) : (
            <span className="min-w-0 flex-1 truncate text-sm text-foreground">{chosen}</span>
          )}
          <Button className="min-h-11 sm:min-h-9" disabled={add.isPending || !chosen} onClick={() => add.mutate(chosen)}>
            Add company address
          </Button>
        </div>
      ) : view.hint ? (
        <p className="mt-ax-3 text-sm text-muted-foreground">{view.hint}</p>
      ) : null}
    </section>
  );
}
