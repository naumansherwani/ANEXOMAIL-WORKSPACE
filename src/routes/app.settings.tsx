import { Link, Outlet, createFileRoute, useRouterState } from "@tanstack/react-router";

import { HScroll } from "@/components/app/HScroll";
import { CENTER_TABS_STATIC, MaxSettingsCenter, MaxSettingsHead } from "@/components/app/settings/MaxSettingsCenter";
import { maxSettingsCss } from "@/lib/max-settings-look";
import { OWN_PAGE } from "@/lib/max-settings-center";
import { useAuth } from "@/lib/auth";
import { isAiHost } from "@/lib/host";
import { isMaxPlan, isPremiumPlan, surfaceFromSession } from "@/lib/plan-surface";
import { cn } from "@/lib/utils";

/**
 * Phase 23 — Settings Center.
 * 6 locked advance features: Time Machine (version + revert), Explain this
 * setting (Leo), Blast radius before save, Drift vs baseline, Scheduled change
 * with auto-rollback, Dry-run simulate. No public API keys anywhere (NO API rule).
 */
export const Route = createFileRoute("/app/settings")({
  head: () => ({
    meta: [
      { title: "Settings — ANEXOMAIL Workspace" },
      {
        name: "description",
        content:
          "Every setting with a version history, one-click revert, a plain-language explanation and the blast radius before you save.",
      },
      { property: "og:title", content: "Settings — ANEXOMAIL Workspace" },
      {
        property: "og:description",
        content: "Settings with history, revert and blast radius before save.",
      },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary_large_image" },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: SettingsLayout,
});

type Tab = {
  to:
    | "/app/settings"
    | "/app/settings/workspace"
    | "/app/settings/appearance"
    | "/app/settings/notifications"
    | "/app/settings/privacy"
    | "/app/settings/mailkey"
    | "/app/settings/ai"
    | "/app/settings/history"
    | "/app/settings/health";
  label: string;
  exact?: boolean;
};

const TABS: Tab[] = [
  { to: "/app/settings", label: "Personal", exact: true },
  { to: "/app/settings/workspace", label: "Workspace" },
  { to: "/app/settings/appearance", label: "Appearance" },
  { to: "/app/settings/notifications", label: "Notifications" },
  { to: "/app/settings/privacy", label: "Privacy" },
  { to: "/app/settings/mailkey", label: "Mail security" },
  { to: "/app/settings/ai", label: "AI settings" },
  { to: "/app/settings/history", label: "Time machine" },
  { to: "/app/settings/health", label: "Drift & schedule" },
];

function SettingsLayout() {
  const pathname = useRouterState({ select: (s) => s.location.pathname });
  // Workspace plans (Basic/Pro/Business/Business Pro) mein AI ZERO hai — "AI settings" sirf AI host par.
  // Mail security (the post-quantum mail key, SQL E260 and E261) is shown only to the two packages that have it; every other package sees the tabs exactly as before.
  const { session, organisation } = useAuth();
  const { billed } = surfaceFromSession(session?.user, organisation?.slug);
  const mailKey = isPremiumPlan(billed) || isMaxPlan(billed);
  // Business Max: the approved v4 Settings Center (24 Dec 2026), ten tabs in one order; every other package keeps its tabs exactly as before.
  const hash = useRouterState({ select: (s) => s.location.hash });
  if (isMaxPlan(billed)) return <MaxCenterLayout pathname={pathname} hash={hash} />;
  const tabs = (isAiHost() ? TABS : TABS.filter((t) => t.to !== "/app/settings/ai")).filter((t) => mailKey || t.to !== "/app/settings/mailkey");
  return (
    <div className="flex min-h-0 flex-1 flex-col">
      <header className="shrink-0 border-b border-border px-ax-5 pt-ax-4">
        <p className="ax-eyebrow">Settings Center</p>
        <HScroll as="nav" wrapperClassName="mt-ax-3" className="flex gap-1 overflow-x-auto">
          {tabs.map((t) => {
            const active = t.exact
              ? pathname === "/app/settings" || pathname === "/app/settings/"
              : pathname.startsWith(t.to);
            return (
              <Link
                key={t.to}
                to={t.to}
                className={cn(
                  "ax-press whitespace-nowrap rounded-t-lg border-b-2 px-3 py-2 text-[13px] font-semibold transition-colors",
                  active
                    ? "border-foreground text-foreground"
                    : "border-transparent text-muted-foreground hover:text-foreground",
                )}
              >
                {t.label}
              </Link>
            );
          })}
        </HScroll>
      </header>
      <Outlet />
    </div>
  );
}

function MaxCenterLayout({ pathname, hash }: { pathname: string; hash: string }) {
  const onIndex = pathname === "/app/settings" || pathname === "/app/settings/";
  const own = Object.entries(OWN_PAGE).find(([, to]) => pathname.startsWith(to))?.[0];
  // An old address (/app/settings/notifications and the like) opens the same tab of the center, never the old Lovable page.
  const sub = pathname.replace(/^\/app\/settings\/?/, "").split("/")[0] ?? "";
  const oldTab = !own && CENTER_TABS_STATIC.some((t) => t.tab === sub) ? sub : null;
  const known = oldTab ?? (CENTER_TABS_STATIC.some((t) => t.tab === hash) ? hash : "personal");
  // His 24 Dec 2026 04:30 word: AI is never part of the awam workspace; the old /app/settings/ai address opens Personal, never an AI page.
  const aiAddress = sub === "ai";
  const showCenter = onIndex || oldTab !== null || aiAddress;
  const active = showCenter ? known : own ?? "";
  // Demo v4 (approved 24 Dec 2026), copied rule by rule in src/lib/max-settings-look.ts: one 1160px column for the
  // head, the search, the tabs and the card; the open tab carries the Steel to Silver line of the Org tabs; the tab
  // row scrolls sideways with no arrow chips and no scroll bar (the stray dot of the first page came from them).
  const tabs = (
    <nav role="tablist" aria-label="Settings sections" className="mxs-tabs" data-ax-max-tabs="">
      {CENTER_TABS_STATIC.map((t) => {
        const selected = active === t.tab;
        const to = OWN_PAGE[t.tab];
        return to ? (
          <Link key={t.tab} to={to} role="tab" aria-selected={selected} className="mxs-tab ax-focus">{t.label}</Link>
        ) : (
          <Link key={t.tab} to="/app/settings" hash={t.tab} role="tab" aria-selected={selected} className="mxs-tab ax-focus">{t.label}</Link>
        );
      })}
    </nav>
  );
  return (
    <div className="flex min-h-0 flex-1 flex-col" data-ax-max-settings="">
      <style>{maxSettingsCss()}</style>
      {showCenter ? (
        <MaxSettingsCenter tab={known} tabs={tabs} />
      ) : (
        <>
          <header className="shrink-0 pt-ax-4">
            <div className="mxs-wrap">
              <MaxSettingsHead />
              {tabs}
            </div>
          </header>
          <Outlet />
        </>
      )}
    </div>
  );
}
