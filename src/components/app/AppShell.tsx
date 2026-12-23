import { setMaxMode } from "@/lib/max-mode";
import { setMessageSignatures, MESSAGE_SIGNATURE_PLANS } from "@/lib/sig-mode";
import { rememberWorkPage } from "@/lib/return-context";
import { Link, useNavigate, useRouterState } from "@tanstack/react-router";
import { requestMaxCompose } from "@/lib/max-new-email-place";
import { PullRefresh } from "@/components/app/PullRefresh";
import { TouchScrollbar } from "@/components/app/TouchScrollbar";
import { useTextSize } from "@/lib/text-size";
import {
  BarChart3,
  CalendarDays,
  Building2,
  CheckSquare,
  ChevronDown,
  ChevronsLeft,
  ChevronsRight,
  Crown,
  Gauge,
  Globe,
  Home,
  Inbox,
  KanbanSquare,
  LogOut,
  Mail,
  MessageSquare,
  Receipt,
  Search,
  Settings,
  Shield,
  ShieldCheck,
  Sparkles,
  UserCircle2,
  Users,
  PenLine,
} from "lucide-react";
import { useEffect, useRef, useState, type ReactNode } from "react";

import { installDragScroll } from "@/lib/use-drag-scroll";

import { MobileNav } from "@/components/app/MobileNav";
import { BrandMark } from "@/components/site/BrandMark";
import { isPlainBrandClick } from "@/lib/brand-refresh-pure";
import { LanguagePicker } from "@/components/site/LanguagePicker";
import { ReminderWatcher } from "@/components/app/calendar/ReminderWatcher";
import { CommandPalette, useCommandPalette } from "@/components/app/CommandPalette";
import { ChatRailLink } from "@/components/app/chat/ChatRailLink";
import { MaxSkin, MaxTile } from "@/components/app/MaxSkin";
import { isMaxSkin } from "@/lib/max-skin-pure";
import { maxFrameFor } from "@/lib/max-page-frame";
import { MaxPageFrame } from "@/components/app/MaxPageFrame";
import { BusinessSkin } from "@/components/app/BusinessSkin";
import { isBusinessSkin } from "@/lib/business-skin-pure";
import { BasicProSkin } from "@/components/app/BasicProSkin";
import { wearsBasicProSkin } from "@/lib/basic-pro-skin-pure";
import { PremiumSkin } from "@/components/app/PremiumSkin";
import { isPremiumSkin } from "@/lib/premium-skin-pure";
import { PasskeyGate } from "@/components/app/security/PasskeyGate";
import { IntegrityGate } from "@/components/app/security/IntegrityGate";
import { founderSurfaceAllowed, isAiHost, isPublicMailHost } from "@/lib/host";
import { railItemVisible, surfaceFromSession } from "@/lib/plan-surface";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuLabel,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";
import { rpcOrRest } from "@/lib/rpc";
import { FxAmbient } from "@/components/fx/FxAmbient";
import { useAuth } from "@/lib/auth";
import { warmKernel } from "@/lib/kernel/boot";
import { useLiveEvents } from "@/lib/live";
import { useLocale } from "@/lib/i18n";
import { useAwamKeys } from "@/components/app/AwamKeys";
import { awamKeyLabel } from "@/lib/awam-keys";
import { notify } from "@/lib/notify";
import { useAccountState } from "@/lib/trial";

type RailItem = {
  to: string;
  label: string;
  icon: typeof Inbox;
  exact?: boolean;
  match?: string;
};

const primary: RailItem[] = [
  { to: "/app", label: "Dashboard", icon: Inbox, exact: true },
  { to: "/app/mail/inbox", label: "Mail", icon: Mail, match: "/app/mail" },
  { to: "/app/people", label: "People", icon: Users },
  { to: "/app/calendar", label: "Calendar", icon: CalendarDays },
  { to: "/app/work", label: "Work", icon: CheckSquare },
  { to: "/app/crm", label: "CRM", icon: KanbanSquare, match: "/app/crm" },
  { to: "/app/org", label: "Org", icon: Building2, match: "/app/org" },
  { to: "/app/analytics", label: "Analytics", icon: BarChart3, match: "/app/analytics" },
  { to: "/app/domains", label: "Domains", icon: Globe, match: "/app/domains" },
  { to: "/app/safety", label: "Safety", icon: ShieldCheck, match: "/app/safety" },
  { to: "/app/chat", label: "ANEXOChat", icon: MessageSquare },
  { to: "/app/ai-center", label: "AI", icon: Sparkles },
  { to: "/app/perf", label: "Speed", icon: Gauge, match: "/app/perf" },
  { to: "/app/founder", label: "Founder", icon: Crown },
  { to: "/app/admin", label: "Admin", icon: Shield, match: "/app/admin" },
];

/**
 * One surface, three panels, zero page reload.
 * Rail (this file) + list panel + detail panel come from the route below it.
 */
/**
 * Every workspace page needs exactly one <h1> for screen readers and document
 * outline. Panels use <h2>/<h3> for their own sections, so the shell owns the
 * page-level heading and derives it from the route path — one place, all pages.
 */
export function pageHeading(pathname: string): string {
  const parts = pathname.replace(/\/+$/, "").split("/").filter(Boolean);
  if (parts.length <= 1) return "Workspace dashboard";
  const words = parts
    .slice(1)
    .filter((p) => p !== "founder_" && p !== "revenue_")
    // an internal record id (a uuid or a long number) is never read out; the screen reader hears "Conversation" instead
    .map((p) => (/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(p) || /^\d{6,}$/.test(p) ? "conversation" : p))
    .map((p) => (p === "mailkey" ? "mail security" : p === "crm" ? "CRM" : p.replace(/-/g, " ")))
    .map((p) => p.charAt(0).toUpperCase() + p.slice(1));
  return words.join(" · ") || "Workspace";
}

export function AppShell({ children }: { children: ReactNode }) {
  const { open, setOpen } = useCommandPalette();
  const pathname = useRouterState({ select: (s) => s.location.pathname });
  // F3 (his 17 Dec 2026 00:38 word): remember the working page, so after an upgrade the person lands back on it.
  useEffect(() => rememberWorkPage(pathname), [pathname]);
  const navigate = useNavigate();
  const { session, organisation, refresh, signOut } = useAuth();
  useLiveEvents(); // B4: one shared WebTransport push connection for every plan and account kind
  useEffect(() => warmKernel(), []); // Rule 52: kernel page ke saath jaagta hai (pehli use ka intezar nahi)
  const { t } = useLocale();
  const awamKeys = useAwamKeys((to) => void navigate({ to: to as never }), pathname, t); // his 23 Nov 07:58 order: keys for every page
  const account = useAccountState();
  const trialAllowed = new Set(account.data?.trial_features ?? []);
  // Host once on mount (/app is ssr:false). Founder view sirf founder host.
  const [founderHost] = useState(founderSurfaceAllowed);
  const [publicMailHost] = useState(isPublicMailHost);
  const [aiHost] = useState(isAiHost);
  const allowed = account.data?.trial_limited
    ? primary.filter((item) => {
        if (item.to === "/app") return trialAllowed.has("today");
        if (item.to.startsWith("/app/mail")) return trialAllowed.has("mail");
        if (item.to === "/app/people") return trialAllowed.has("people");
        if (item.to === "/app/calendar") return trialAllowed.has("calendar");
        return false;
      })
    : primary;
  const { billed, kind, copyName } = surfaceFromSession(session?.user, organisation?.slug);
  // Business Max: no Bun fallback. Set while rendering so the children's first queries already see it.
  setMaxMode(billed === "business_max");
  // AW-HTTPSIG: the Business packages ask for and require the literal RFC 9421 response signature on every verified answer
  setMessageSignatures(MESSAGE_SIGNATURE_PLANS.includes(billed));
  const isMax = isMaxSkin(billed);
  const maxFrame = isMax ? maxFrameFor(pathname) : null;
  // His 16 Dec 2026 03:06 word: the widgets and the rail icon tiles of Business and Business Pro get colours too, like Max.
  const tiled = isMax || isBusinessSkin(billed);
  // His 16 Dec 2026 03:44 word: Basic and Pro get the approved demo v2 look in their own colours, with the same coloured tiles.
  const basicProLook = wearsBasicProSkin(billed, copyName);
  const planTiled = tiled || basicProLook;
  // PREM-3 (his 17 Dec 2026 02:34 word): Business Premium wears its own Carbon and Copper look, with the coloured rail tiles like the other plans.
  const premiumLook = isPremiumSkin(billed);
  const railTiled = planTiled || premiumLook;
  const visiblePrimaryAll = allowed.filter((item) =>
    railItemVisible(item.to, {
      plan: billed,
      kind,
      founder: Boolean(session?.user.is_founder),
      founderHost,
      publicMailHost,
      aiHost,
    }),
  );
  // Business Max: the Dashboard item wears the Home icon (his 10 Dec 2026 word); other plans keep their own icon.
  const visiblePrimary = isMax
    ? visiblePrimaryAll.map((item) => (item.to === "/app" ? { ...item, icon: Home } : item))
    : visiblePrimaryAll;
  const brandHome = "/app";
  const founderBlocked = pathname.startsWith("/app/founder") && !founderHost;
  // Rail pin state — expanded by default on desktop, collapsed on tablet.
  // Persisted so the founder's choice survives navigation and reloads.
  // /app is ssr:false, so window is safe here: tablet pehle frame se hi collapsed (koi expanded->collapsed jhatka nahi).
  const [collapsed, setCollapsed] = useState(() => {
    try {
      const saved = window.localStorage.getItem("ax.rail.collapsed");
      if (saved === "true" || saved === "false") return saved === "true";
    } catch {
      /* storage blocked — width se faisla */
    }
    return window.innerWidth < 1100;
  });
  const toggleRail = () => {
    setCollapsed((c) => {
      try {
        window.localStorage.setItem("ax.rail.collapsed", String(!c));
      } catch {
        /* private window — sirf is session mein yaad */
      }
      return !c;
    });
  };

  // Jis page ka apna scroll dabba nahi (devices, movein, ...) woh Domains jaisa neeche se kat jata tha. Ab <main> khud
  // scroll karta hai jab zaroorat ho; panel wale pages (apna scroll) par koi asar nahi. Naye page par upar se shuru.
  const mainRef = useRef<HTMLElement>(null);
  useEffect(() => {
    mainRef.current?.scrollTo({ top: 0 });
  }, [pathname]);

  // Text size (Settings -> Appearance): har page par, har reload par device ki chuni hui size.
  useTextSize();

  // Mouse se kisi bhi left-right patti ko pakad kar ghumao (poori app mein, ek jagah).
  useEffect(() => installDragScroll(), []);

  // Browser ka pull-to-refresh poora reload kar deta tha (draft ke saath) — shell mein band; uski jagah <PullRefresh /> (draft na ho to asli reload).
  useEffect(() => {
    const root = document.documentElement;
    const prev = root.style.overscrollBehaviorY;
    root.style.overscrollBehaviorY = "none";
    return () => {
      root.style.overscrollBehaviorY = prev;
    };
  }, []);

  const switchOrg = async (id: string) => {
    if (session?.active_organisation_id === id) return;
    if ((session?.organisations.length ?? 0) <= 1) return;
    try {
      await rpcOrRest("workspace.setActive", { path: "/api/workspace/active-organisation", method: "PATCH", body: { organisation_id: id } }, { organisation_id: id });
      await refresh();
    } catch (error) {
      notify.failed("Could not switch workspace", {
        description: error instanceof Error ? error.message : "Please try again.",
      });
    }
  };

  const handleSignOut = async () => {
    await signOut();
    void navigate({ to: "/auth", replace: true });
  };

  const isActive = (item: RailItem) =>
    item.exact
      ? pathname === "/app" || pathname === "/app/"
      : pathname.startsWith(item.match ?? item.to);

  return (
    <div
      data-ax-shell=""
      className="flex h-dvh flex-col overflow-hidden bg-background"
      style={{ paddingBottom: "var(--ax-bottom-strip, 0px)" }}
    >
      <PullRefresh />
      <TouchScrollbar />
      <FxAmbient plan={billed} />
      {isMax ? <MaxSkin /> : null}
      {isBusinessSkin(billed) ? <BusinessSkin plan={billed} /> : null}
      {basicProLook ? <BasicProSkin plan={billed} /> : null}
      {premiumLook ? <PremiumSkin /> : null}
      <CommandPalette open={open} onOpenChange={setOpen} />
      {awamKeys.help}
      <ReminderWatcher />

      {/* Top bar — brand, org, one search entry for the entire product */}
      <header
        dir="ltr"
        data-ax-topbar=""
        className="flex shrink-0 items-center gap-3 border-b border-border"
        style={{
          // notch / status bar (viewport-fit=cover) ke neeche; landscape mein side cut-out se bhi bachao.
          height: "calc(3.5rem + env(safe-area-inset-top, 0px))",
          paddingTop: "env(safe-area-inset-top, 0px)",
          paddingLeft: "max(1rem, env(safe-area-inset-left, 0px))",
          paddingRight: "max(1rem, env(safe-area-inset-right, 0px))",
        }}
      >
        <Link
          to={brandHome}
          className="shrink-0"
          aria-label="ANEXOMAIL workspace"
          onClick={(e) => {
            // His 10 Dec 2026 word, every package: a plain click on the mark refreshes the workspace.
            if (isPlainBrandClick(e)) {
              e.preventDefault();
              window.location.assign(brandHome);
            }
          }}
        >
          <BrandMark home={false} />
        </Link>

        {publicMailHost ? null : (
          <DropdownMenu>
            <DropdownMenuTrigger className="ax-focus hidden items-center gap-1.5 rounded-lg border border-border bg-secondary px-2.5 py-1.5 text-xs font-semibold text-foreground transition-colors hover:bg-surface-2 sm:inline-flex">
              {organisation?.name ?? t("No organisation yet")}
              <ChevronDown className="size-3.5 text-steel" />
            </DropdownMenuTrigger>
            <DropdownMenuContent align="start" className="w-60">
              <DropdownMenuLabel>{t("Workspaces")}</DropdownMenuLabel>
              {session?.organisations.length ? (
                session.organisations.map((org) => (
                  <DropdownMenuItem key={org.id} onSelect={() => void switchOrg(org.id)}>
                    <span className="truncate">{org.name}</span>
                    <span className="ml-auto text-[10px] uppercase text-muted-foreground">
                      {org.role}
                    </span>
                  </DropdownMenuItem>
                ))
              ) : (
                <DropdownMenuItem onSelect={() => void navigate({ to: "/onboarding" })}>
                  {t("Create your organisation")}
                </DropdownMenuItem>
              )}
            </DropdownMenuContent>
          </DropdownMenu>
        )}

        <div className="flex min-w-0 flex-1 items-center justify-center gap-2 px-1">
          {isMax ? (
            <button
              type="button"
              data-ax-max-new=""
              data-ax-beside-search=""
              className="inline-flex max-[760px]:hidden"
              aria-label={t("New email")}
              onClick={() =>
                requestMaxCompose(pathname, () => void navigate({ to: "/app/mail/$folder", params: { folder: "inbox" } }))
              }
            >
              <PenLine aria-hidden="true" className="size-4" />
              <span>{t("New email")}</span>
            </button>
          ) : null}
          <button
            type="button"
            onClick={() => setOpen(true)}
            className="flex w-full max-w-md items-center gap-2 rounded-xl border border-border bg-card px-3 py-2 text-left text-sm text-muted-foreground transition-colors hover:border-ring/50"
          >
            <Search className="size-4 shrink-0 text-steel" />
            <span className="truncate">{t("Search mail, people, calendar, work…")}</span>
            <kbd className="ml-auto hidden shrink-0 rounded-md border border-border bg-secondary px-1.5 py-0.5 font-sans text-[10px] font-semibold text-steel sm:block">
              ⌘K
            </kbd>
          </button>
        </div>

        <div className="flex shrink-0 items-center gap-2">
          <LanguagePicker className="shrink-0" align="end" />
          <DropdownMenu>
            <DropdownMenuTrigger
              aria-label="Account"
              className="ax-focus ax-tap flex size-9 shrink-0 items-center justify-center overflow-hidden rounded-full border border-border bg-secondary text-foreground transition-colors hover:bg-surface-2"
            >
              {session?.user.avatar_url ? (
                <img src={session.user.avatar_url} alt="" className="size-9 object-cover" />
              ) : (
                <UserCircle2 className="size-5" />
              )}
            </DropdownMenuTrigger>
            <DropdownMenuContent align="end" className="w-72">
              <DropdownMenuLabel className="space-y-0.5 font-normal">
                <span className="block text-sm font-semibold text-foreground">
                  {session?.user.display_name || session?.user.name || "Account"}
                </span>
                <span className="block break-all text-xs font-medium text-muted-foreground">
                  {session?.user.anexomail_address || session?.user.email || "Signed in"}
                </span>
                <span className="block pt-1">
                  <span
                    className={`inline-flex items-center rounded-full px-2 py-0.5 text-[10px] font-semibold ${
                      billed === "business_max"
                        ? "bg-sky-400/15 text-sky-300"
                        : billed === "business_pro"
                        ? "bg-amber-500/15 text-amber-400"
                        : billed === "business"
                          ? "bg-primary/15 text-primary"
                          : billed === "pro"
                            ? "bg-violet-500/15 text-violet-400"
                            : "bg-secondary text-muted-foreground"
                    }`}
                  >
                    {t(copyName)}
                  </span>
                </span>
              </DropdownMenuLabel>
              <DropdownMenuSeparator />
              <DropdownMenuItem onSelect={() => void navigate({ to: "/app/account" })}>
                <UserCircle2 className="size-4" />
                {t("Profile, photo & sessions")}
              </DropdownMenuItem>
              <DropdownMenuItem onSelect={() => void navigate({ to: "/app/billing" })}>
                <Receipt className="size-4" />
                {t("Billing & plans")}
              </DropdownMenuItem>
              <DropdownMenuItem onSelect={() => void navigate({ to: "/app/settings" })}>
                <Settings className="size-4" />
                {t("Settings")}
              </DropdownMenuItem>
              <DropdownMenuSeparator />
              <DropdownMenuItem onSelect={() => void handleSignOut()}>
                <LogOut className="size-4" />
                {t("Sign out")}
              </DropdownMenuItem>
            </DropdownMenuContent>
          </DropdownMenu>
        </div>
      </header>
      <IntegrityGate />
      <PasskeyGate />

      <div className="flex min-h-0 flex-1">
        {/* Rail */}
        <nav
          aria-label="Workspace navigation"
          data-ax-rail=""
          data-collapsed={collapsed ? "true" : "false"}
          style={{ width: collapsed ? "3.5rem" : "13.75rem" }}
          className="hidden min-h-0 shrink-0 flex-col border-r border-border bg-sidebar transition-[width] duration-200 sm:flex"
        >
          <div data-ax-rail-scroll="" className="flex min-h-0 flex-1 flex-col gap-0.5 overflow-y-auto p-2.5">
            {visiblePrimary.map((item) => {
              const active = isActive(item);
              // PHASE 6: ANEXOChat naye tab mein khulta hai + real unread badge
              if (item.to === "/app/chat") {
                return <ChatRailLink key={item.to} collapsed={collapsed} active={active} tile={railTiled} />;
              }
              return (
                <Link
                  key={item.to}
                  to={item.to}
                  title={collapsed ? t(item.label) + (awamKeyLabel(item.to) ? " · " + awamKeyLabel(item.to) : "") : awamKeyLabel(item.to) || undefined}
                  aria-label={t(item.label)}
                  aria-current={active ? "page" : undefined}
                  aria-keyshortcuts={awamKeyLabel(item.to) || undefined}
                  className={`relative flex items-center gap-2.5 rounded-lg py-2 text-[13px] font-medium transition-opacity ${
                    collapsed ? "justify-center px-2" : "px-3"
                  } ${railTiled ? "min-h-10" : ""} ${
                    active
                      ? railTiled
                        ? "bg-sidebar-accent text-sidebar-accent-foreground"
                        : "text-foreground"
                      : railTiled
                        ? "text-muted-foreground hover:text-foreground"
                        : "text-muted-foreground opacity-60 hover:opacity-100"
                  }`}
                >
                  {active && !collapsed && (
                    <span
                      aria-hidden="true"
                      className="absolute inset-y-[18%] -left-2.5 w-[3px] rounded-full bg-primary"
                    />
                  )}
                  {active && collapsed && (
                    <span
                      aria-hidden="true"
                      className="absolute bottom-1 left-1/2 h-[3px] w-[3px] -translate-x-1/2 rounded-full bg-primary"
                    />
                  )}
                  {railTiled ? (
                    <MaxTile label={item.label}>
                      <item.icon className="size-[1.0625rem] shrink-0" />
                    </MaxTile>
                  ) : (
                    <item.icon className="size-[1.0625rem] shrink-0" />
                  )}
                  {!collapsed && <span className="truncate">{t(item.label)}</span>}
                </Link>
              );
            })}
          </div>

          {/* Bottom: plan + upgrade (awam mail host, har package) + context + pin */}
          <div className="shrink-0 border-t border-border p-2.5">
            {publicMailHost && (
              <Link
                to="/app/billing"
                title={collapsed ? t("Billing & plans") : undefined}
                aria-label={t("Billing & plans")}
                className={`ax-focus mb-2 flex items-center gap-2 rounded-xl border border-border bg-card px-3 py-2 transition-colors hover:border-primary/50 ${
                  collapsed ? "justify-center px-2" : ""
                }`}
              >
                <Sparkles className="size-3.5 shrink-0 text-primary" aria-hidden="true" />
                {!collapsed && (
                  <>
                    <span className="min-w-0 flex-1 truncate text-[11px] font-semibold text-foreground">
                      {t(copyName)}
                    </span>
                    <span className="shrink-0 text-[10px] font-semibold text-primary">
                      {t("Billing") /* T9 (his 17 Dec 2026 word): the plan card never says Upgrade */}
                    </span>
                  </>
                )}
              </Link>
            )}
            {!collapsed && (
              <p className="px-1 pb-2 text-[11px] leading-relaxed text-muted-foreground">
                {t(
                  billed === "business_max"
                    ? "The whole workspace for your company, unlimited users — email, people, calendar, work, CRM, org, analytics, domains and safety."
                    : billed === "business_pro"
                    ? "Full stack — email · chat · video · governance · promise engine."
                    : billed === "business"
                      ? "Governance, departments, audit ledger and ANEXOChat — one workspace."
                      : billed === "pro" && kind === "personal"
                        ? "Full CRM, ANEXOChat and pro mail tools — personal, no company seat."
                        : billed === "pro"
                          ? "Shared inbox with collision guard, boards, tasks and CRM — your team, organised."
                          : "Threads carry an owner, a status and a due date — mail is work.",
                )}
              </p>
            )}
            <button
              type="button"
              onClick={toggleRail}
              title={collapsed ? t("Expand navigation") : t("Collapse navigation")}
              aria-label={collapsed ? t("Expand navigation") : t("Collapse navigation")}
              aria-pressed={collapsed}
              className={`ax-focus flex w-full items-center gap-2 rounded-lg px-2 py-2 text-[11px] font-semibold text-muted-foreground transition-colors hover:bg-secondary/60 hover:text-foreground ${
                collapsed ? "justify-center" : ""
              }`}
            >
              {collapsed ? (
                <ChevronsRight className="size-4 shrink-0" />
              ) : (
                <>
                  <ChevronsLeft className="size-4 shrink-0" />
                  <span>{t("Collapse")}</span>
                </>
              )}
            </button>
          </div>
        </nav>

        {/* Panels */}
        <main
          ref={mainRef}
          className="relative flex min-h-0 min-w-0 flex-1 flex-col overflow-y-auto overflow-x-hidden md:flex-row"
        >
          <h1 className="sr-only">{pageHeading(pathname)}</h1>
          {founderBlocked ? (
            <div className="flex flex-1 items-center justify-center px-6 py-16">
              <div className="max-w-sm text-center">
                <p className="ax-eyebrow">{t("Founder view")}</p>
                <h2 className="mt-3 text-lg font-bold text-foreground">
                  {t("Not available here")}
                </h2>
                <p className="mt-2 text-sm text-muted-foreground">
                  {t("Founder view only opens on the founder workspace host.")}
                </p>
                <Link
                  to="/app"
                  className="ax-focus mt-5 inline-flex rounded-lg border border-border px-3 py-1.5 text-xs font-semibold text-foreground"
                >
                  {t("Back to workspace")}
                </Link>
              </div>
            </div>
          ) : maxFrame ? (
            // Business Max overhaul, approved demo v4 (his 23 Dec 2026 22:41 word): the folder's page under its Max frame
            <div data-ax-max-page="" className="flex min-h-0 min-w-0 flex-1 flex-col">
              <MaxPageFrame frame={maxFrame} />
              {children}
            </div>
          ) : (
            children
          )}
        </main>
      </div>

      {/* Phone: 4 tabs + More (Rule 19) */}
      <MobileNav
        items={visiblePrimary}
        isActive={isActive}
        orgs={session?.organisations ?? []}
        activeOrgId={session?.active_organisation_id ?? null}
        onSwitchOrg={(id) => void switchOrg(id)}
        tiles={railTiled}
      />
    </div>
  );
}
