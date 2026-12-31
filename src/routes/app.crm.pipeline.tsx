import { createFileRoute, Link } from "@tanstack/react-router";
import { FirstState } from "@/components/app/FirstState";
import { ArrowRight, ChevronDown, Mail, Plus } from "lucide-react";
import { Component, useRef, useState, type ReactNode } from "react";

import { OpenDealForm } from "@/components/app/crm/CrmCapture";
import { PipelineBoard } from "@/components/app/crm/PipelineBoard";
import { Chip, SectionTitle } from "@/components/app/crm/CrmBits";
import { CardBody, StatSkeleton } from "@/components/app/dashboard/DashboardCard";
import { Button } from "@/components/ui/button";
import { LostReason, asksReason, type LostAsk, type WithReason } from "@/components/app/crm/LostReason";
import {
  Sheet,
  SheetContent,
  SheetHeader,
  SheetTitle,
  SheetDescription,
} from "@/components/ui/sheet";
import { notify } from "@/lib/notify";
import { useLocale } from "@/lib/i18n";
import {
  STAGE_LABEL,
  STAGE_ORDER,
  money,
  probabilityPercent,
  useCrmDeals,
  useDealToWork,
  moneyTotal,
  useMoveDeal,
  useAttachDealThread,
  type Deal,
  type DealStage,
} from "@/lib/crm";

export const Route = createFileRoute("/app/crm/pipeline")({
  head: () => ({
    meta: [
      { title: "Pipeline — ANEXOMAIL CRM" },
      {
        name: "description",
        content:
          "A stage board where every deal keeps its email thread. Move a deal and the server rewrites its probability and writes the audit line.",
      },
      { property: "og:title", content: "Pipeline — ANEXOMAIL CRM" },
      { property: "og:description", content: "Deal stages that never lose the email thread." },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: PipelinePage,
});

/**
 * Server-driven board first (own pipelines + stages, custom fields). If the server has no CRM setup yet
 * (SQL E92 / Rust crmx not installed: 404/501/502/503) the classic six-stage board below keeps working unchanged.
 */
class BoardGuard extends Component<{ fallback: ReactNode; children: ReactNode }, { failed: boolean }> {
  override state = { failed: false };
  static getDerivedStateFromError() {
    return { failed: true };
  }
  override render() {
    return this.state.failed ? this.props.fallback : this.props.children;
  }
}

function PipelinePage() {
  const [pipelineId, setPipelineId] = useState<string | undefined>(undefined);
  const [drawer, setDrawer] = useState(false);
  const { t } = useLocale();
  return (
    <BoardGuard fallback={<ClassicPipeline />}>
      <div className="w-full px-ax-4 py-ax-5 md:px-ax-5 md:py-ax-6">
        <div className="flex items-start justify-between gap-3">
          <SectionTitle title={t("Pipeline")} hint={t("Thread stays attached when a deal has mail. Columns stay empty until a real deal lands.")} />
          <Button onClick={() => setDrawer(true)} className="ax-press shrink-0">
            <Plus className="size-4" aria-hidden="true" /> {t("New deal")}
          </Button>
        </div>
        <Sheet open={drawer} onOpenChange={setDrawer}>
          <SheetContent side="right" className="w-full sm:max-w-md">
            <SheetHeader>
              <SheetTitle>{t("Open a deal")}</SheetTitle>
              <SheetDescription>{t("Name it. Attach the mail thread later — the board fills from real deals only.")}</SheetDescription>
            </SheetHeader>
            <div className="mt-6">
              <OpenDealForm onDone={() => setDrawer(false)} />
            </div>
          </SheetContent>
        </Sheet>
        <PipelineBoard pipelineId={pipelineId} onPipeline={setPipelineId} onNewDeal={() => setDrawer(true)} />
      </div>
    </BoardGuard>
  );
}

function ClassicPipeline() {
  const { t } = useLocale();
  const deals = useCrmDeals();
  const move = useMoveDeal();
  const toWork = useDealToWork();
  const attach = useAttachDealThread();
  const [drawer, setDrawer] = useState(false);

  const boardRef = useRef<HTMLDivElement>(null);
  /** Phone: tap a stage chip to bring that column into view (columns are 18rem wide; only one fits). */
  const jumpTo = (stage: DealStage) =>
    boardRef.current
      ?.querySelector<HTMLElement>(`[data-stage="${stage}"]`)
      ?.scrollIntoView({ behavior: "smooth", inline: "start", block: "nearest" });

  /**
   * One mover for every path. The server (/crm/deals/stage) accepts any of the six stages, so a deal can be
   * advanced, marked Lost, or reopened — before M6 only "advance one step" existed, so Lost could never be set.
   */
  const [lost, setLost] = useState<LostAsk | null>(null);
  const moveTo = (deal: { id: string; title: string; stage: string }, next: DealStage, why: WithReason = {}) => {
    if (next === deal.stage) return;
    move.mutate(
      { id: deal.id, stage: next, ...why },
      {
        onSuccess: () => { setLost(null); notify.done("Deal moved", `${deal.title} → ${STAGE_LABEL[next]}`); },
        onError: (e) =>
          asksReason(e)
            ? setLost({ id: deal.id, title: deal.title, stage: next })
            : notify.failed("Could not move deal", {
                description: e.message,
              }),
      },
    );
  };
  const advance = (deal: Deal) => {
    const next = STAGE_ORDER[Math.min(STAGE_ORDER.indexOf(deal.stage) + 1, STAGE_ORDER.length - 1)];
    if (next) moveTo(deal, next);
  };

  return (
    <div className="w-full px-ax-4 py-ax-5 md:px-ax-5 md:py-ax-6">
      <LostReason ask={lost} busy={move.isPending} close={() => setLost(null)} send={(a, why) => moveTo({ id: a.id, title: a.title, stage: "" }, a.stage as DealStage, why)} />
      <div className="flex items-start justify-between gap-3">
        <SectionTitle
          title={t("Pipeline")}
          hint={t("Thread stays attached when a deal has mail. Columns stay empty until a real deal lands.")}
        />
        <Button onClick={() => setDrawer(true)} className="ax-press shrink-0">
          <Plus className="size-4" aria-hidden="true" /> {t("New deal")}
        </Button>
      </div>

      <Sheet open={drawer} onOpenChange={setDrawer}>
        <SheetContent side="right" className="w-full sm:max-w-md">
          <SheetHeader>
            <SheetTitle>{t("Open a deal")}</SheetTitle>
            <SheetDescription>
              {t("Name it. Attach the mail thread later — the board fills from real deals only.")}
            </SheetDescription>
          </SheetHeader>
          <div className="mt-6">
            <OpenDealForm onDone={() => setDrawer(false)} />
          </div>
        </SheetContent>
      </Sheet>

      <CardBody
        query={{
          data: deals.data,
          isPending: deals.isPending,
          error: deals.error ?? null,
          refetch: () => void deals.refetch(),
        }}
        endpoint="crm.deals"
        skeleton={<StatSkeleton rows={6} />}
      >
        {(data) => (
          <>
            {data.deals.length === 0 ? <FirstState title={t("Your first deal will appear here")} hint={t("Open one here, or capture one from mail.")} primaryCta={{ label: t("Create your first deal"), action: () => setDrawer(true) }} /> : null}
            {/* Phone: the whole pipeline at a glance; tap a stage to jump to its column. */}
            <nav
              aria-label={t("Pipeline stages")}
              className="-mx-ax-4 mb-ax-3 flex gap-1.5 overflow-x-auto px-ax-4 [scrollbar-width:none] md:hidden"
            >
              {STAGE_ORDER.map((stage) => (
                <button
                  key={stage}
                  type="button"
                  onClick={() => jumpTo(stage)}
                  className="ax-press ax-tap inline-flex shrink-0 items-center gap-1.5 rounded-full border border-border px-3 py-1 text-[12px] font-semibold text-foreground"
                >
                  {t(STAGE_LABEL[stage])}
                  <span className="tabular-nums text-muted-foreground">
                    {data.deals.filter((d) => d.stage === stage).length}
                  </span>
                </button>
              ))}
            </nav>
          <div
            ref={boardRef}
            className="flex snap-x snap-mandatory gap-ax-3 overflow-x-auto pb-ax-4 md:snap-none"
          >
            {STAGE_ORDER.map((stage) => {
              const items = data.deals.filter((d) => d.stage === stage);
              return (
                <Column
                  key={stage}
                  stage={stage}
                  count={items.length}
                  total={moneyTotal(items)}
                >
                  {items.length === 0 ? (
                    stage === "new" ? (
                      <button
                        type="button"
                        onClick={() => setDrawer(true)}
                        className="ax-press flex w-full flex-col items-start gap-1 rounded-lg border border-dashed border-border px-2.5 py-3 text-start transition-colors hover:border-foreground/30"
                      >
                        <span className="text-[12px] font-semibold text-foreground">
                          {t("No deals yet")}
                        </span>
                        <span className="ax-caption text-muted-foreground">
                          {t("Capture one from mail or open a deal here.")}
                        </span>
                      </button>
                    ) : (
                      <p className="ax-caption text-muted-foreground">{t("No deals in this stage")}</p>
                    )
                  ) : (
                    items.map((d) => (
                      <article
                        key={d.id}
                        className="rounded-xl border border-border bg-card p-ax-3"
                      >
                        <p className="break-words text-[13px] font-semibold text-foreground">{d.title}</p>
                        <p className="ax-caption mt-0.5 text-muted-foreground">
                          {d.company ?? d.contact_email ?? t("No company yet")}
                        </p>
                        <div className="mt-1.5 flex flex-wrap items-center gap-2">
                          <span className="text-[13px] font-semibold text-foreground">
                            {money(d.value, d.currency)}
                          </span>
                          {probabilityPercent(d.probability) !== null && (
                            <Chip>{probabilityPercent(d.probability)}% {t("likely")}</Chip>
                          )}
                          {d.stale_days !== null && d.stale_days > 7 && (
                            <Chip tone="warn">{d.stale_days}d {t("quiet")}</Chip>
                          )}
                        </div>
                        {d.next_step && (
                          <p className="ax-caption mt-1.5 text-muted-foreground">
                            {t("Next")}: {d.next_step}
                            {d.next_step_due ? ` · ${d.next_step_due}` : ""}
                          </p>
                        )}
                        <div className="mt-ax-2 flex flex-wrap items-center gap-2">
                          {d.thread_id && (
                            <Link
                              to="/app/mail/$folder/$threadId"
                              params={{ folder: "inbox", threadId: d.thread_id }}
                              className="ax-press ax-hit ax-caption inline-flex items-center gap-1 rounded-full border border-border px-2 py-0.5 font-semibold text-foreground"
                            >
                              <Mail className="size-3" aria-hidden="true" /> {t("Thread")}
                            </Link>
                          )}
                          {!d.thread_id && d.contact_email ? (
                            <button
                              type="button"
                              onClick={() =>
                                attach.mutate(
                                  { id: d.id },
                                  {
                                    onSuccess: () => notify.done(t("Mail attached from this address"), d.contact_email || ""),
                                    onError: (e) =>
                                      notify.failed(
                                        e.status === 404 ? t("No mail thread on this address yet") : t("Could not attach mail"),
                                        { description: e.message },
                                      ),
                                  },
                                )
                              }
                              disabled={attach.isPending}
                              className="ax-press ax-hit ax-caption rounded-full border border-border px-2 py-0.5 font-semibold text-foreground"
                            >
                              {t("Attach mail")}
                            </button>
                          ) : null}
                          {stage !== "won" && stage !== "lost" && (
                            <button
                              type="button"
                              onClick={() => advance(d)}
                              disabled={move.isPending}
                              className="ax-press ax-hit ax-caption inline-flex items-center gap-1 rounded-full border border-cyan-accent/50 px-2 py-0.5 font-semibold text-foreground"
                            >
                              {t("Advance")} <ArrowRight className="size-3" aria-hidden="true" />
                            </button>
                          )}
                          <button
                            type="button"
                            onClick={() =>
                              toWork.mutate(
                                { id: d.id },
                                {
                                  onSuccess: () => notify.done("Work opened", "The deal is a task on Work."),
                                  onError: (e) =>
                                    notify.failed("Could not open work", {
                                      description: e.message,
                                    }),
                                },
                              )
                            }
                            disabled={toWork.isPending}
                            className="ax-press ax-hit ax-caption rounded-full border border-border px-2 py-0.5 font-semibold text-foreground"
                          >
                            {t("Work")}
                          </button>
                          {/* Native <select> laid invisibly over a pill: the OS picker on phones, pill look everywhere. Works for Lost / Reopen too. */}
                          <label className="ax-press ax-caption relative inline-flex cursor-pointer items-center gap-1 rounded-full border border-border px-2 py-0.5 font-semibold text-foreground focus-within:ring-2 focus-within:ring-ring">
                            {t("Move to…")}
                            <ChevronDown className="size-3" aria-hidden="true" />
                            <select
                              aria-label={t("Move deal to another stage")}
                              value=""
                              disabled={move.isPending}
                              onChange={(e) => moveTo(d, e.target.value as DealStage)}
                              className="absolute -inset-x-1 -inset-y-2 h-[calc(100%+1rem)] w-[calc(100%+0.5rem)] cursor-pointer opacity-0"
                            >
                              <option value="" disabled>
                                {t("Move to…")}
                              </option>
                              {STAGE_ORDER.filter((st) => st !== d.stage).map((st) => (
                                <option key={st} value={st}>
                                  {t(STAGE_LABEL[st])}
                                </option>
                              ))}
                            </select>
                          </label>
                        </div>
                      </article>
                    ))
                  )}
                </Column>
              );
            })}
          </div>
          </>
        )}
      </CardBody>
    </div>
  );
}

function Column({
  stage,
  count,
  total,
  children,
}: {
  stage: DealStage;
  count: number;
  total: string;
  children: React.ReactNode;
}) {
  const { t } = useLocale();
  return (
    <section data-stage={stage} className="ax-plane flex w-72 shrink-0 snap-start flex-col rounded-2xl p-ax-3">
      <header className="mb-ax-3">
        <p className="text-[13px] font-bold text-foreground">{t(STAGE_LABEL[stage])}</p>
        <p className="ax-caption text-muted-foreground">
          {count} · {total}
        </p>
      </header>
      <div className="space-y-ax-2">{children}</div>
    </section>
  );
}
