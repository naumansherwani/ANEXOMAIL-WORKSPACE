import { createFileRoute } from "@tanstack/react-router";

import { ParkedPage } from "@/components/app/ParkedPage";
import { CheckCircle2, Clock, Database } from "lucide-react";

import { gbp, stateLabel, useMyMoveIn, RESULT_TONE } from "@/lib/movein";
import { MoveInM3Panel } from "@/components/app/movein/MoveInM3Panel";
import { MoveInReceipts } from "@/components/app/movein/MoveInReceipts";
import { m3Usable } from "@/lib/movein-m3";
import { paymentLines, slotLine, stageHeading, stageSegments, stageUsable } from "@/lib/movein-stage";

export const Route = createFileRoute("/app/movein")({
  // Parked until after the awam launch (his 21 Dec 2026 22:42 word): Coming soon; MyMoveIn stays below, unmounted
  component: () => <ParkedPage product="managed_move_in" heading="Managed Migration to Anexomail" />,
  head: () => ({
    meta: [
      { title: "My move-in · ANEXOMAIL" },
      { name: "description", content: "Track your Managed Migration to Anexomail: progress, proof and payments." },
      { property: "og:title", content: "My move-in · ANEXOMAIL" },
      {
        property: "og:description",
        content: "Live progress, verified mailboxes and delivery proof for your move.",
      },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary" },
    ],
  }),
});

function MyMoveIn() {
  const q = useMyMoveIn();
  const d = q.data?.deal;

  return (
    <div className="space-y-8">
      <header className="space-y-2">
        <div className="inline-flex items-center gap-2 rounded-full border px-3 py-1 text-xs text-muted-foreground">
          <Database className="h-3.5 w-3.5" /> Live status, straight from our records
        </div>
        <h2 className="text-xl font-semibold tracking-tight">Your move-in</h2>
        <p className="text-sm text-muted-foreground">
          Every mailbox we verify and every delivery record we prove shows up here — nothing hidden.
        </p>
      </header>

      {q.isLoading && (
        <p role="status" className="text-sm text-muted-foreground">
          Loading your move…
        </p>
      )}
      {q.isError && (
        <div role="alert" className="flex flex-wrap items-center gap-3 text-sm text-muted-foreground">
          <span className="min-w-0 flex-1">
            We could not reach the move-in service just now.
          </span>
          <button
            type="button"
            onClick={() => void q.refetch()}
            className="ax-press ax-tap rounded-lg border border-border px-3 py-2 text-xs font-semibold text-foreground"
          >
            Try again
          </button>
        </div>
      )}
      {q.data && !d && (
        <p className="text-sm text-muted-foreground">
          No move-in is running on your account yet. Ask us about Managed Migration to Anexomail and it will
          appear here.
        </p>
      )}

      {d && (
        <>
          {stageUsable(d.stage) && (
            <section aria-label="Where your move is" className="space-y-3 rounded-xl border p-4">
              <div className="flex flex-wrap items-baseline justify-between gap-2">
                <h3 className="text-base font-semibold tracking-tight">{stageHeading(d.stage)}</h3>
                {d.stage.waiting_text && (
                  <span className="text-xs text-muted-foreground">{d.stage.waiting_text}</span>
                )}
              </div>
              <ol className="grid grid-cols-11 gap-1" aria-label="Eleven steps">
                {stageSegments(d.stage).map((s, i) => (
                  <li
                    key={i}
                    aria-current={s === "current" ? "step" : undefined}
                    className={`h-2 rounded-full ${s === "done" ? "bg-success" : s === "current" ? "bg-primary" : "bg-muted"}`}
                  />
                ))}
              </ol>
              {d.stage.step > 0 && <p className="text-sm font-medium">{d.stage.title}</p>}
              <p className="text-sm text-muted-foreground">{d.stage.next}</p>
              {slotLine(d.stage) && <p className="text-sm">{slotLine(d.stage)}</p>}
            </section>
          )}

          {d.id && m3Usable(d.m3) && <MoveInM3Panel dealId={d.id} m3={d.m3} />}
          {d.id && <MoveInReceipts dealId={d.id} />}

          <section className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            <Stat label="Reference" value={d.reference} />
            <Stat label="Stage" value={stateLabel(d.state)} />
            <Stat label="Progress" value={`${d.progress ?? 0}%`} />
            <Stat
              label="Mailboxes verified"
              value={`${d.mailboxes_verified}/${d.mailboxes_total}`}
            />
          </section>

          <section className="space-y-2">
            <h3 className="text-sm font-medium">Cut-over</h3>
            <p className="inline-flex items-center gap-2 text-sm text-muted-foreground">
              <Clock className="h-4 w-4" />
              {d.cutover_window.start
                ? `Scheduled ${new Date(d.cutover_window.start).toLocaleString("en-GB")}`
                : "Cut-over not scheduled yet"}
            </p>
            <p className="text-xs text-muted-foreground">{d.cutover_note}</p>
          </section>

          <section className="space-y-2">
            <h3 className="text-sm font-medium">Payments</h3>
            <ul className="space-y-1 text-sm">
              {paymentLines(d.stage, d.payments).map((p) => (
                <li
                  key={p.label}
                  className="flex items-center justify-between gap-3 rounded-lg border px-3 py-2"
                >
                  <span>{p.label}</span>
                  <span className={p.paid ? "text-success" : "text-muted-foreground"}>
                    {gbp(p.amount_gbp)} · {p.paid ? "paid" : "not paid yet"}
                  </span>
                </li>
              ))}
            </ul>
          </section>

          <section className="space-y-2">
            <h3 className="text-sm font-medium">Delivery proof</h3>
            {d.dns_proof.length === 0 ? (
              <p className="text-sm text-muted-foreground">
                Proof records appear as soon as checks run.
              </p>
            ) : (
              <ul className="space-y-1 text-sm">
                {d.dns_proof.map((p) => (
                  <li
                    key={`${p.phase}-${p.record}`}
                    className="flex items-center justify-between gap-3 rounded-lg border px-3 py-2"
                  >
                    <span className="min-w-0 break-all">
                      {p.phase === "POST" ? "After cut-over" : "Before cut-over"} · {p.record}
                    </span>
                    <span className={RESULT_TONE[p.result] ?? ""}>{p.result}</span>
                  </li>
                ))}
              </ul>
            )}
          </section>

          {d.customer_action.length > 0 ? (
            <section className="space-y-2">
              <h3 className="text-sm font-medium">We need one thing from you</h3>
              <ul className="space-y-2">
                {d.customer_action.map((a, i) => (
                  <li
                    key={i}
                    className="rounded-xl border border-warning/30 bg-warning/5 p-3 text-sm"
                  >
                    {a.reason}
                    {a.required_action ? ` — ${a.required_action}` : ""}
                  </li>
                ))}
              </ul>
            </section>
          ) : (
            <p className="inline-flex items-center gap-2 text-sm text-success">
              <CheckCircle2 className="h-4 w-4" /> Nothing is waiting on you right now.
            </p>
          )}
        </>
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

// kept intact for the day the product comes back (his word)
void MyMoveIn;
