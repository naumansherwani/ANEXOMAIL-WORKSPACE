import { Link, createFileRoute } from "@tanstack/react-router";
import { useState } from "react";
import { Activity, AlertTriangle, ArrowRight, GitBranch } from "lucide-react";

import { CardBody, DashboardCard, StatSkeleton } from "@/components/app/dashboard/DashboardCard";
import { Chip, SectionTitle } from "@/components/app/crm/CrmBits";
import { CrmGraph } from "@/components/app/crm/CrmGraph";
import { useLocale } from "@/lib/i18n";
import { relativeTime } from "@/lib/mail";
import { money, noRateLine, STAGE_LABEL, useCrmLive, useCrmOverview } from "@/lib/crm";
import { useAuth } from "@/lib/auth";
import { usePack } from "@/lib/tool-doors";
import { isTopPlan, showCrm, showCrmGraph, showCrmRisk, surfaceFromSession } from "@/lib/plan-surface";

export const Route = createFileRoute("/app/crm/")({
  head: () => ({
    meta: [
      { title: "CRM — ANEXOMAIL Workspace" },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: CrmDashboard,
});

/** What a new company does first. Every step opens the page where it belongs; nothing ever opens by itself over the person's work (his 30 Dec 2026 12:20 word). */
const FIRST_STEPS: { to: "/app/crm/leads" | "/app/crm/pipeline" | "/app/crm/tool/$tool" | "/app/admin/members"; tool?: string; title: string; hint: string; only?: "brand" | "manager" }[] = [
  { to: "/app/crm/leads", title: "Capture a lead", hint: "Someone who wrote to you, or you just met." },
  { to: "/app/crm/pipeline", title: "Open a deal", hint: "A named opportunity with a value and a stage." },
  { to: "/app/crm/leads", title: "Turn your mail into leads", hint: "We list senders from your real inbox — you decide who counts." },
  { to: "/app/crm/tool/$tool", tool: "client-page", title: "Add your logo and colour", hint: "Your clients see them on their own page.", only: "brand" },
  { to: "/app/admin/members", title: "Invite your team", hint: "The people who will work with you.", only: "manager" },
];

function CrmDashboard() {
  const { t } = useLocale();
  const { session, organisation } = useAuth();
  const { billed, kind } = surfaceFromSession(session?.user, organisation?.slug);
  const riskOk = showCrmRisk(billed, null, kind);
  const graphOk = showCrmGraph(billed, null, kind);
  const healthOk = showCrm(billed, null, kind);
  const pack = usePack();
  const manager = organisation?.role === "owner" || organisation?.role === "admin";
  const steps = FIRST_STEPS.filter((s) => !s.only || (manager && (s.only === "manager" || pack.has("crm.portal_branding_with_your_company_logo_and"))));
  const overview = useCrmOverview();
  const live = useCrmLive();
  const o = overview.data;
  const board = live.data;
  const [need, setNeed] = useState(false);
  const quiet = (board?.radar ?? []).filter((r) => r.kind === "silent");

  const won = o?.stage_counts.find((s) => s.stage === "won")?.count ?? 0;
  const lost = o?.stage_counts.find((s) => s.stage === "lost")?.count ?? 0;
  const conversion = won + lost > 0 ? Math.round((won / (won + lost)) * 100) : null;
  const maxStage = Math.max(1, ...(o?.stage_counts.map((s) => s.value) ?? [1]));
  // A truly empty book (nothing captured, nothing open) gets real first steps instead of a passive sentence.
  const firstRun = Boolean(o) && o!.open_deals === 0 && o!.leads_new === 0 && won + lost === 0;

  const openValue = o ? money(o.pipeline_value, o.currency) : "—";
  const forecastValue = o ? money(o.weighted_value, o.currency) : "—";
  const atRisk = board ? String(board.radar.length) : "—";
  const bookTitle =
    kind === "personal"
      ? "Your book"
      : isTopPlan(billed)
        ? "Company book"
        : billed === "business"
          ? "Shared book"
          : "Your book";
  const bookHint =
    kind === "personal"
      ? "Private intelligence next to your mail — leads, pipeline, activity and every recorded touch."
      : isTopPlan(billed)
        ? "Your leads, deals and customers in one place."
        : billed === "business"
          ? "Leads, pipeline and shared work for the company."
          : "Leads and pipeline that sit next to your mail.";

  return (
    <div className="relative mx-auto w-full max-w-[1400px] px-ax-4 py-ax-5 md:px-6 md:py-8 lg:px-8">
      {/* Cinematic depth — subtle, static, never distracting */}
      <div className="pointer-events-none absolute inset-x-0 top-0 h-72 bg-[radial-gradient(60%_90%_at_85%_-20%,oklch(0.455_0.093_258_/_12%),transparent_65%)]" />
      <div className="pointer-events-none absolute inset-x-0 bottom-0 h-72 bg-[radial-gradient(50%_80%_at_8%_110%,oklch(0.5_0.07_300_/_8%),transparent_65%)]" />

      <div className="relative">
        <p className="ax-eyebrow">{t("CRM")}</p>
        <h1 className="mt-1 text-[32px] font-bold leading-tight tracking-tight text-foreground">
          {t(bookTitle)}
        </h1>
        <p className="mt-1.5 max-w-xl text-[14px] text-muted-foreground">
          {t(bookHint)}
        </p>

        {/* his 29 Dec 2026 13:39 word: the sentence opens exactly those deals, each with its reason and one button */}
        {healthOk && quiet.length > 0 ? (
          <div className="mt-4" data-need>
            <button type="button" aria-expanded={need} onClick={() => setNeed((v) => !v)} className="ax-tap ax-press inline-flex min-h-11 items-center gap-2 rounded-xl border border-border px-4 text-[15px] font-bold text-foreground">
              {quiet.length === 1 ? t("1 deal needs you today") : `${quiet.length} ${t("deals need you today")}`}<ArrowRight className={need ? "size-4 rotate-90" : "size-4"} aria-hidden="true" />
            </button>
            {need ? (
              <ul className="ax-plane mt-3 divide-y divide-border rounded-2xl px-4">
                {quiet.map((r, i) => (
                  <li key={`${r.source}-${i}`} className="flex flex-wrap items-center justify-between gap-3 py-3">
                    <div className="min-w-0"><p className="truncate text-[14px] font-semibold text-foreground">{r.title}</p><p className="ax-caption text-muted-foreground">{r.why}</p></div>
                    <a href={r.href} className="ax-tap ax-press inline-flex min-h-11 items-center rounded-xl bg-primary px-4 text-[13px] font-semibold text-primary-foreground hover:bg-primary/90">{r.href.startsWith("/app/mail") ? t("Write now") : t("Do it now")}</a>
                  </li>
                ))}
              </ul>
            ) : null}
          </div>
        ) : null}

        {/* Slim KPI strip — one line, not a card wall */}
        <div className="ax-plane mt-5 flex flex-wrap items-center gap-x-8 gap-y-2 rounded-2xl px-5 py-3.5">
          <div className="flex items-baseline gap-2">
            <span className="text-[11px] font-semibold uppercase tracking-[0.12em] text-steel">{t("Open")}</span>
            <span className="text-[15px] font-bold tabular-nums text-foreground">{openValue}</span>
          </div>
          <div className="flex items-baseline gap-2">
            <span className="text-[11px] font-semibold uppercase tracking-[0.12em] text-steel">{t("Forecast")}</span>
            <span className="text-[15px] font-bold tabular-nums text-foreground">{forecastValue}</span>
          </div>
          {healthOk ? (
          <div className="flex items-baseline gap-2">
            <span className="text-[11px] font-semibold uppercase tracking-[0.12em] text-steel">{t("At risk")}</span>
            <span className="text-[15px] font-bold tabular-nums text-foreground">{atRisk}</span>
          </div>
          ) : null}
          <div className="ms-auto flex items-baseline gap-2">
            <span className="text-[11px] font-semibold uppercase tracking-[0.12em] text-steel">{t("Won this month")}</span>
            <span className="text-[15px] font-bold tabular-nums text-foreground">
              {o ? money(o.won_this_month, o.currency) : "—"}
            </span>
          </div>
          {conversion != null ? (
            <div className="flex items-baseline gap-2">
              <span className="text-[11px] font-semibold uppercase tracking-[0.12em] text-steel">{t("Conversion")}</span>
              <span className="text-[15px] font-bold tabular-nums text-foreground">{conversion}%</span>
            </div>
          ) : null}
        </div>
        {o && noRateLine(o) ? <p className="ax-caption mt-2 text-muted-foreground">{noRateLine(o)}</p> : null}

        {/* Main cinematic area — 65 / 35 */}
        <div className={healthOk ? "mt-6 grid gap-6 lg:grid-cols-[65fr_35fr]" : "mt-6"}>
          <DashboardCard
            title={t("Relationship flow")}
            hint={t("How much each stage is worth.")}
            icon={<Activity className="size-4" />}
          >
            <CardBody
              query={{
                data: overview.data,
                isPending: overview.isPending,
                error: overview.error ?? null,
                refetch: () => void overview.refetch(),
              }}
              endpoint="crm.overview"
              skeleton={<StatSkeleton rows={5} />}
            >
              {(data) => (
                <div className="flex flex-col gap-3 py-2">
                  {data.stage_counts.map((s) => (
                    <div key={s.stage} className="flex items-center gap-3">
                      <span className="w-24 shrink-0 text-[12px] font-semibold text-muted-foreground">
                        {t(STAGE_LABEL[s.stage])}
                      </span>
                      <div className="h-7 min-w-0 flex-1 overflow-hidden rounded-lg bg-secondary/60">
                        {/* BASE-15: a stage with no value draws NO bar at all (the padded stub looked like data on an empty company) */}
                        {s.value > 0 ? (
                          <div
                            className="flex h-full items-center rounded-lg bg-cyan-accent/25 ps-2 transition-[width] duration-700"
                            style={{ width: `${Math.max(8, (s.value / maxStage) * 100)}%` }}
                          >
                            <span className="text-[11px] font-bold tabular-nums text-foreground">
                              {money(s.value, data.currency)}
                            </span>
                          </div>
                        ) : null}
                      </div>
                      <span className="w-6 shrink-0 text-end text-[12px] font-bold tabular-nums text-foreground">
                        {s.count}
                      </span>
                    </div>
                  ))}
                </div>
              )}
            </CardBody>
          </DashboardCard>

          {healthOk ? (
          <DashboardCard
            title={t("Next")}
            hint={t("What to do next, and why.")}
            icon={<AlertTriangle className="size-4" />}
          >
            <CardBody
              query={{
                data: live.data,
                isPending: live.isPending,
                error: live.error ?? null,
                refetch: () => void live.refetch(),
              }}
              endpoint="crm.live"
              skeleton={<StatSkeleton rows={4} />}
            >
              {(data) =>
                data.next_actions.length === 0 ? (
                  firstRun ? (
                    <div className="space-y-2">
                      <p className="ax-caption text-muted-foreground">
                        {t("Your book is empty. Start with any of these — each takes under a minute.")}
                      </p>
                      <ul className="space-y-2" data-first-steps="">
                        {steps.map((step) => (
                          <li key={step.title}>
                            <Link
                              to={step.to}
                              params={step.tool ? { tool: step.tool } : undefined}
                              className="ax-tap ax-focus ax-press ax-row flex items-center justify-between gap-3 rounded-xl border border-border bg-background/40 px-3 py-2.5"
                            >
                              <span className="min-w-0">
                                <span className="block text-[13px] font-semibold text-foreground">{t(step.title)}</span>
                                <span className="ax-caption block text-muted-foreground">{t(step.hint)}</span>
                              </span>
                              <ArrowRight className="size-4 shrink-0 text-muted-foreground" aria-hidden="true" />
                            </Link>
                          </li>
                        ))}
                      </ul>
                    </div>
                  ) : (
                    <p className="ax-caption text-muted-foreground">
                      {t("Nothing to do right now.")}
                    </p>
                  )
                ) : (
                  <ul className="space-y-2">
                    {data.next_actions.slice(0, 6).map((a, i) => (
                      <li
                        key={`${a.kind}-${i}`}
                        className="rounded-xl border border-border/80 bg-background/40 p-3"
                      >
                        <p className="text-[13px] font-semibold text-foreground">{t(a.action)}</p>
                        <p className="ax-caption mt-0.5 text-muted-foreground">
                          {a.title} · {a.why}
                        </p>
                        <a
                          href={a.href}
                          className="ax-caption ax-hit mt-1 inline-block font-semibold text-foreground underline underline-offset-4"
                        >
                          {t("Open")}
                        </a>
                      </li>
                    ))}
                  </ul>
                )
              }
            </CardBody>
          </DashboardCard>
          ) : null}
        </div>

        {riskOk ? (
        <div className="mt-6 grid gap-6 lg:grid-cols-2">
          <DashboardCard
            title={t("Risk radar")}
            hint={t("Deals and customers that need you.")}
            icon={<AlertTriangle className="size-4" />}
          >
            <CardBody
              query={{
                data: live.data,
                isPending: live.isPending,
                error: live.error ?? null,
                refetch: () => void live.refetch(),
              }}
              endpoint="crm.live"
              skeleton={<StatSkeleton rows={4} />}
            >
              {(data) =>
                data.radar.length === 0 ? (
                  <p className="ax-caption text-muted-foreground">
                    {t("Nothing needs your attention right now.")}
                  </p>
                ) : (
                  <ul className="space-y-2">
                    {data.radar.map((r, i) => (
                      <li key={`${r.source}-${i}`} className="flex items-start gap-2">
                        <Chip tone="warn">{r.kind === "silent" ? t("At risk") : r.kind === "health" ? t("Slowing") : t("Late")}</Chip>
                        <div className="min-w-0">
                          <p className="truncate text-[13px] font-semibold text-foreground">{r.title}</p>
                          <p className="ax-caption text-muted-foreground">{r.why}</p>
                        </div>
                      </li>
                    ))}
                  </ul>
                )
              }
            </CardBody>
          </DashboardCard>

          <DashboardCard
            title={t("Timeline")}
            hint={t("Your latest mail, meetings and deals.")}
            icon={<Activity className="size-4" />}
          >
            <CardBody
              query={{
                data: live.data,
                isPending: live.isPending,
                error: live.error ?? null,
                refetch: () => void live.refetch(),
              }}
              endpoint="crm.live"
              skeleton={<StatSkeleton rows={5} />}
            >
              {(data) =>
                data.timeline.length === 0 ? (
                  <p className="ax-caption text-muted-foreground">
                    {t("No mail, meetings or deal events yet.")}
                  </p>
                ) : (
                  <ol className="relative space-y-3 ps-4 before:absolute before:inset-y-1 before:start-1 before:w-px before:bg-border">
                    {data.timeline.map((e, i) => (
                      <li key={`${e.at}-${i}`} className="relative flex flex-wrap items-center gap-2">
                        <span className="absolute -start-3.5 top-1.5 size-2 rounded-full bg-foreground" />
                        <Chip>{t(e.kind.replace("_", " "))}</Chip>
                        <a
                          href={e.href}
                          className="min-w-0 flex-1 truncate text-[13px] font-semibold text-foreground"
                        >
                          {e.title}
                        </a>
                        <span className="ax-caption text-muted-foreground">{relativeTime(e.at)}</span>
                      </li>
                    ))}
                  </ol>
                )
              }
            </CardBody>
          </DashboardCard>
        </div>
        ) : null}

        {graphOk ? (
        <div className="mt-6">
          <DashboardCard
            title={t("Graph")}
            hint={t("Who knows whom, and through which deal.")}
            icon={<GitBranch className="size-4" />}
          >
            <CardBody
              query={{
                data: live.data,
                isPending: live.isPending,
                error: live.error ?? null,
                refetch: () => void live.refetch(),
              }}
              endpoint="crm.live"
              skeleton={<StatSkeleton rows={4} />}
            >
              {(data) => <CrmGraph graph={data.graph} />}
            </CardBody>
          </DashboardCard>
        </div>
        ) : null}

        <div className="mt-6">
          <SectionTitle
            title={firstRun ? t("Nothing here yet") : t("Your own numbers")}
            hint={t("Every figure on this page comes from your own leads, deals and mail.")}
          />
        </div>
      </div>
    </div>
  );
}
