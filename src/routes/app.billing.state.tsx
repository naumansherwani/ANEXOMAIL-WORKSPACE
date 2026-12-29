import { createFileRoute } from "@tanstack/react-router";
import { useQuery } from "@tanstack/react-query";
import { CheckCircle2, Database, RefreshCw } from "lucide-react";

import { rpc } from "@/lib/rpc";
import { relativeTime } from "@/lib/mail";

export const Route = createFileRoute("/app/billing/state")({
  head: () => ({
    meta: [
      { title: "Billing · State — ANEXOMAIL Workspace" },
      {
        name: "description",
        content:
          "Billing · State · Workspace in ANEXOMAIL Workspace — real data from your own workspace, with proof of where every number came from.",
      },
      { property: "og:title", content: "Billing · State — ANEXOMAIL Workspace" },
      {
        property: "og:description",
        content: "Billing · State · Workspace in ANEXOMAIL Workspace.",
      },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary_large_image" },
    ],
  }),
  component: BillingStatePage,
});

type Intent = {
  id: string;
  kind: string;
  plan: string | null;
  band: string | null;
  seats: number;
  state: "open" | "paid" | "entitled" | "stuck" | "abandoned";
  amount_expected: number | null;
  amount_paid: number | null;
  currency: string;
  paid_at: string | null;
  created_at: string;
  last_error: string | null;
};

type StatePayload = {
  source_of_truth: string;
  entitlement: {
    plan: string | null;
    seats: number;
    movein_band: string | null;
    support_active: boolean;
    active_until: string | null;
    revision: number;
  };
  intents: Intent[];
  log: { to_state: string; reason: string | null; source: string | null; created_at: string }[];
};

type HealthPayload = {
  health: Record<string, number | string | null> | null;
  gaps: { gap: string; ref: string; state: string; at: string | null; detail: string | null }[];
};

const STATE_TONE: Record<string, string> = {
  entitled: "text-green-600 bg-green-500/10 border-green-500/20",
  paid: "text-blue-600 bg-blue-500/10 border-blue-500/20",
  open: "text-amber-600 bg-amber-500/10 border-amber-500/20",
  stuck: "text-red-600 bg-red-500/10 border-red-500/20",
  abandoned: "text-muted-foreground bg-muted border-border",
};

/** What the person bought and where each payment stands, read from the database. The inner health of the payment road is not a customer matter and is not shown here. */
function BillingStatePage() {
  const state = useQuery({
    queryKey: ["billing-state"],
    queryFn: () => rpc<StatePayload>("billing.state", {}),
    refetchInterval: 15000,
  });
  // The Lovable health panel is kept as data; the customer sees one plain line, never inside names.
  const health = useQuery({
    queryKey: ["billing-state-health"],
    queryFn: () => rpc<HealthPayload>("billing.stateHealth", {}),
    refetchInterval: 30000,
    retry: false,
  });
  const checking = health.data?.gaps?.length ?? 0;

  const ent = state.data?.entitlement;

  return (
    <div className="space-y-8">
      <header className="space-y-2">
        <div className="inline-flex items-center gap-2 rounded-full border px-3 py-1 text-xs text-muted-foreground">
          <Database className="h-3.5 w-3.5" /> Your payment record
        </div>
        <h2 className="text-xl font-semibold tracking-tight">Payments and what they opened</h2>
        <p className="text-sm text-muted-foreground">
          Every purchase you start is written down here before you pay, and your plan opens as soon as the
          payment is confirmed.
        </p>
      </header>

      <section className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <Stat label="Plan" value={ent?.plan ? ent.plan.toUpperCase() : "—"} />
        <Stat label="Seats" value={ent ? String(ent.seats) : "—"} />
        <Stat label="Move-in band" value={ent?.movein_band ?? "—"} />
        <Stat label="Priority Support" value={ent?.support_active ? "Active" : "Off"} />
      </section>

      <section className="space-y-3">
        <h3 className="text-sm font-medium">Your purchases</h3>
        {state.isLoading && <p className="text-sm text-muted-foreground">Loading…</p>}
        {state.isError && (
          <p className="text-sm text-muted-foreground">
            Your payments could not be read right now. We keep trying.
          </p>
        )}
        {state.data?.intents.length === 0 && (
          <p className="text-sm text-muted-foreground">No purchases yet.</p>
        )}
        <ul className="space-y-2">
          {(state.data?.intents ?? []).map((i) => (
            <li key={i.id} className="rounded-xl border p-4 text-sm">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <span className="font-medium">
                  {i.kind === "plan"
                    ? `Plan · ${i.plan ?? "—"} · ${i.seats} seat${i.seats > 1 ? "s" : ""}`
                    : i.kind === "movein"
                      ? `Managed Migration to Anexomail · ${i.band ?? "—"}`
                      : "Priority Support"}
                </span>
                <span
                  className={`rounded-full border px-2 py-0.5 text-xs ${STATE_TONE[i.state] ?? STATE_TONE["open"]}`}
                >
                  {i.state}
                </span>
              </div>
              <div className="mt-1 text-xs text-muted-foreground">
                Opened {relativeTime(i.created_at)}
                {i.paid_at ? ` · paid ${relativeTime(i.paid_at)}` : ""}
                {i.amount_paid != null ? ` · £${i.amount_paid}` : ""}
              </div>
              {i.last_error && (
                <div className="mt-2 flex items-start gap-2 text-xs text-amber-600">
                  <RefreshCw className="mt-0.5 h-3.5 w-3.5" />
                  <span>We are checking this payment again. You do not need to pay twice.</span>
                </div>
              )}
            </li>
          ))}
        </ul>
      </section>

      {health.data?.health && (
        <p className="inline-flex items-center gap-2 text-sm text-muted-foreground" data-pay-health>
          <CheckCircle2 className="h-4 w-4" />
          {checking === 0
            ? "Every confirmed payment has opened what it paid for."
            : `${checking} payment${checking === 1 ? " is" : "s are"} still being checked. Nothing is lost and you do not need to pay again.`}
        </p>
      )}
    </div>
  );
}

function Stat({ label, value }: { label: string; value: string }) {
  return (
    <div className="rounded-xl border p-4">
      <div className="text-xs text-muted-foreground">{label}</div>
      <div className="mt-1 text-lg font-semibold tracking-tight">{value}</div>
    </div>
  );
}
