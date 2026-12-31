import { isMissingFile } from "@/lib/missing-file";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import {
  Outlet,
  Link,
  createRootRouteWithContext,
  useRouter,
  HeadContent,
  Scripts,
  useRouterState,
} from "@tanstack/react-router";
import { useEffect, useState, type ReactNode } from "react";

import appCss from "../styles.css?url";
import { Toaster } from "@/components/ui/sonner";
import { AuthProvider } from "@/lib/auth";
import { CrossPlatformBar } from "@/components/app/CrossPlatformBar";
import { BootSplash, BOOT_CSS, BOOT_SCRIPT, useBootRelease } from "@/components/site/BootSplash";
import { WorkspaceLoader } from "@/components/app/WorkspaceLoader";
import { CardTilt } from "@/components/fx/CardTilt";
import { PaidStartJoin } from "@/components/site/PaidStartJoin";
import { SiteLock } from "@/components/site/SiteLock";
import { FounderBar } from "@/components/site/FounderBar";
import { VisitorBadge } from "@/components/site/VisitorBadge";
import { errorCure, nextCure } from "@/lib/error-retry";
import { useLocale } from "@/lib/i18n";
import { registerServiceWorker } from "@/lib/pwa";
import { startTelemetry } from "@/lib/telemetry";

function NotFoundComponent() {
  const { t } = useLocale();
  return (
    <div className="flex min-h-screen items-center justify-center bg-background px-4">
      <div className="ax-in max-w-md text-center">
        <h1 className="ax-display ax-platinum-text">404</h1>
        <h2 className="ax-heading mt-ax-4 text-foreground">{t("Page not found")}</h2>
        <p className="ax-body mt-ax-2">
          {t("The page you're looking for doesn't exist or has been moved.")}
        </p>
        <div className="mt-ax-5">
          <Link
            to="/"
            className="ax-press ax-focus ax-tap inline-flex items-center justify-center rounded-md bg-primary px-ax-4 py-ax-2 ax-label text-primary-foreground hover:bg-primary/90"
          >
            {t("Go home")}
          </Link>
        </div>
      </div>
    </div>
  );
}

function ErrorComponent({ error, reset }: { error: unknown; reset: () => void }) {
  console.error(error);
  const router = useRouter();
  const { t } = useLocale();

  // Errors that cure themselves are cured quietly (src/lib/error-retry.ts); the page below is only for a real fault.
  const cure = errorCure(error);
  const [stuck, setStuck] = useState(false);
  useEffect(() => {
    if (cure === "none") return;
    try {
      const next = nextCure(JSON.parse(sessionStorage.getItem("ax.page-cure") ?? "[]") as number[], Date.now());
      if (!next) return setStuck(true);
      sessionStorage.setItem("ax.page-cure", JSON.stringify(next));
    } catch {
      return setStuck(true);
    }
    if (cure === "reload") return window.location.reload();
    const id = window.setTimeout(() => {
      void router.invalidate();
      reset();
    }, 2_000);
    return () => window.clearTimeout(id);
  }, [cure, error, reset, router]);

  if (cure !== "none" && !stuck) {
    return (
      <WorkspaceLoader />
    );
  }

  return (
    <div className="flex min-h-screen items-center justify-center bg-background px-4">
      <div className="ax-in max-w-md text-center" role="alert">
        <h1 className="ax-heading text-foreground">{t("This page didn't load")}</h1>
        <p className="ax-body mt-ax-2">
          {t("Something went wrong on our end. You can try refreshing or head back home.")}
        </p>
        <div className="mt-ax-5 flex flex-wrap justify-center gap-ax-2">
          <button
            onClick={() => {
              router.invalidate();
              reset();
            }}
            className="ax-press ax-focus ax-tap inline-flex items-center justify-center rounded-md bg-primary px-ax-4 py-ax-2 ax-label text-primary-foreground hover:bg-primary/90"
          >
            {t("Try again")}
          </button>
          <a
            href="/"
            className="ax-press ax-focus ax-tap inline-flex items-center justify-center rounded-md border border-input bg-background px-ax-4 py-ax-2 ax-label text-foreground hover:bg-accent"
          >
            {t("Go home")}
          </a>
        </div>
      </div>
    </div>
  );
}

export const Route = createRootRouteWithContext<{ queryClient: QueryClient }>()({
  head: () => ({
    meta: [
      { charSet: "utf-8" },
      // viewport-fit=cover: notch/home-bar ke liye env(safe-area-*) chalta hai. interactive-widget=resizes-content: keyboard khulne par
      // layout chhota hota hai, Send/Reply button keyboard ke neeche nahi chhupta. maximum-scale NAHI (zoom accessibility).
      { name: "viewport", content: "width=device-width, initial-scale=1, viewport-fit=cover, interactive-widget=resizes-content" },
      { title: "ANEXOMAIL — Business Email Workspace" },
      {
        name: "description",
        content:
          "ANEXOMAIL is a premium business email workspace for custom domains — secure mail, contacts, calendar and teams.",
      },
      { property: "og:title", content: "ANEXOMAIL — Business Email Workspace" },
      {
        property: "og:description",
        content:
          "Premium business email on your own domain, with contacts, calendar, tasks and team collaboration.",
      },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary_large_image" },
      { name: "theme-color", content: "#0b0b0c" },
      { name: "apple-mobile-web-app-capable", content: "yes" },
      { name: "apple-mobile-web-app-title", content: "ANEXOMAIL" },
      { name: "apple-mobile-web-app-status-bar-style", content: "black-translucent" },
    ],
    links: [
      {
        rel: "stylesheet",
        href: appCss,
      },
      { rel: "preconnect", href: "https://fonts.googleapis.com" },
      // GOLI SPEED (20 Dec 2026): the browser opens the road to the checkout page early, so it shows faster after the plan button.
      { rel: "preconnect", href: "https://polar.sh" },
      {
        rel: "preconnect",
        href: "https://fonts.gstatic.com",
        crossOrigin: "anonymous",
      },
      {
        rel: "stylesheet",
        href: "https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap",
      },
      { rel: "icon", href: "/favicon.svg", type: "image/svg+xml" },
      { rel: "manifest", href: "/manifest.webmanifest" },
      { rel: "apple-touch-icon", href: "/apple-touch-icon.png", sizes: "180x180" },
    ],
  }),
  shellComponent: RootShell,
  component: RootComponent,
  notFoundComponent: NotFoundComponent,
  errorComponent: ErrorComponent,
});

function RootShell({ children }: { children: ReactNode }) {
  return (
    <html lang="en-GB" className="dark">
      <head>
        {/* B6: the "A" shows instantly on /app (client-rendered => empty HTML otherwise). Inline = paints before any JS/CSS file. */}
        <style dangerouslySetInnerHTML={{ __html: BOOT_CSS }} />
        <script dangerouslySetInnerHTML={{ __html: BOOT_SCRIPT }} />
        <HeadContent />
        <script
          dangerouslySetInnerHTML={{
            __html: `(function(){try{var h=location.hostname;if(h!=="anexomail.com"&&h!=="www.anexomail.com"&&h!=="ai.anexomail.com"){document.documentElement.lang="en-GB";document.documentElement.dir="ltr";return;}var t=localStorage.getItem("ax.locale")||"en-GB";var rtl=/^(ur-PK|ar-SA|fa-IR)$/.test(t);document.documentElement.lang=t;document.documentElement.dir=rtl?"rtl":"ltr";}catch(e){}})();`,
          }}
        />
      </head>
      <body>
        <BootSplash />
        {children}
        <Scripts />
      </body>
    </html>
  );
}

function LocaleRoot({ children }: { children: ReactNode }) {
  useLocale();
  return children;
}

function RootComponent() {
  const { queryClient } = Route.useRouteContext();

  // Phase 28 — Cross-Platform: guarded SW registration (prod, non-preview only).
  useEffect(() => {
    registerServiceWorker();
  }, []);

  // Poori website ke liye: kisi bhi lazy page ki purani chunk 404 ho (naya deploy) => ek baar khud reload (30s guard).
  useEffect(() => {
    const onPreloadError = (e: Event) => {
      // Only a page file that is gone is cured by loading the page again. The build tool also reports an engine that did not answer just now as a "preload error";
      // that must never throw a visitor back to the top of the page (31 Dec 2026).
      if (!isMissingFile((e as Event & { payload?: unknown }).payload)) return;
      try {
        const last = Number(sessionStorage.getItem("ax.chunk-reload") ?? "0");
        if (Date.now() - last < 30_000) return;
        sessionStorage.setItem("ax.chunk-reload", String(Date.now()));
      } catch {
        return;
      }
      e.preventDefault();
      window.location.reload();
    };
    window.addEventListener("vite:preloadError", onPreloadError);
    return () => window.removeEventListener("vite:preloadError", onPreloadError);
  }, []);

  const path = useRouterState({ select: (r) => r.location.pathname });

  // Fade the boot "A" out once a real page / loader is painted (BootSplash).
  useBootRelease();

  // Phase 47 — PostHog session replay + glitch reporting (CRM alerts backend se).
  useEffect(() => {
    void startTelemetry();
  }, []);

  return (
    <QueryClientProvider client={queryClient}>
      <AuthProvider>
        {/* Host gate: anexomail.com = awam product; AI host coming-soon; unlock key baqi. */}
        <LocaleRoot>
        <SiteLock>
          {/* Founder-only preview strip — awam ko bilkul invisible. */}
          <FounderBar />
          {/* Required: nested routes render here. Removing <Outlet /> breaks all child routes. */}
          <Outlet />
          <CardTilt path={path} />
          <PaidStartJoin />
          <CrossPlatformBar />
          <VisitorBadge />
          <Toaster />
        </SiteLock>
        </LocaleRoot>
      </AuthProvider>
    </QueryClientProvider>
  );
}
