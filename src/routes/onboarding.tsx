import { completeOnboarding } from "@/lib/account-doors";
import { BrandSpinner, HoverA } from "@/components/state/BrandLoader";
import { createFileRoute, Link, useNavigate } from "@tanstack/react-router";
import { useEffect, useRef, useState } from "react";
import { Building2, LogIn } from "lucide-react";

import { FollowA } from "@/components/site/FollowA";
import { BrandMark } from "@/components/site/BrandMark";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { rpc } from "@/lib/rpc";
import { ApiError } from "@/lib/api";
import { CountryPicker } from "@/components/auth/CountryPicker";
import { countryList, filterBlocked, LOCAL_BLOCKED } from "@/lib/countries";
import { firstDay, forgetDetails, takeDetails, type FirstDay } from "@/lib/signup-flow";
import { setCountry } from "@/lib/signx";
import { useAuth } from "@/lib/auth";
import { useLocale } from "@/lib/i18n";
import { signInRouteKind } from "@/lib/workspace-kind-route";
import { SiteFooter } from "@/components/site/SiteFooter";

export const Route = createFileRoute("/onboarding")({
  ssr: false,
  head: () => ({
    meta: [
      { title: "Create your account for workspace — ANEXOMAIL" },
      {
        name: "description",
        content: "Set up your ANEXOMAIL workspace, then open your inbox.",
      },
      { property: "og:title", content: "Create your account for workspace — ANEXOMAIL" },
      {
        property: "og:description",
        content: "Your ANEXOMAIL workspace, with an organisation name and domain if you have them.",
      },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary_large_image" },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: OnboardingPage,
});

type Path = "choose" | "business-name";

function OnboardingPage() {
  const navigate = useNavigate();
  const { session, status, refresh } = useAuth();

  const [path, setPath] = useState<Path>("choose");
  const [org, setOrg] = useState("");
  const [orgDomain, setOrgDomain] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  /** The server answered "country_required": show a country box (a new account must have one). */
  const [needCountry, setNeedCountry] = useState(false);
  const [country, setCountryIso] = useState("");
  const countries = filterBlocked(countryList("en"), LOCAL_BLOCKED);
  const autoKind = useRef(false);
  // AW-SIGNUP-FLOW: the company he wrote before the payment stands in the box already
  useEffect(() => {
    const d = takeDetails();
    if (d.company) setOrg((o) => o || d.company || "");
    if (d.domain) setOrgDomain((o) => o || d.domain || "");
    if (d.country) setCountryIso((c) => c || d.country || "");
  }, []);
  // what he answered before the payment, also when he opens his account on another device (SQL E303)
  const [first, setFirst] = useState<FirstDay | null>(null);
  const signedIn = status === "signed-in";
  useEffect(() => {
    if (!signedIn) return;
    let live = true;
    void firstDay().then((f) => {
      if (!live) return;
      setFirst(f);
      if (f.answers.domain) setOrgDomain((o) => o || f.answers.domain || "");
    });
    return () => {
      live = false;
    };
  }, [signedIn]);

  useEffect(() => {
    if (status !== "signed-in" || !session) return;
    // FOUNDER PROTOCOL: founder par awam ka org onboarding kabhi nahi.
    if (session.user.is_founder) {
      void navigate({ to: "/app", replace: true });
      return;
    }
    if (!session.user.anexomail_address) {
      void navigate({ to: "/claim", replace: true });
      return;
    }
    if (session.user.onboarded) {
      void navigate({ to: "/app", replace: true });   // pehle full reload /dashboard -> /app (do hop + dobara loading)
      return;
    }
    if (autoKind.current || busy || path !== "choose") return;
    // Personal packages are retired (founder 2 Nov 2026): a new account always goes to the company step. Only an account that was ALREADY
    // personal-kind before the retirement keeps its old path, so nobody is locked out.
    // BL-AWAM-BPS-21 (16 Dec 2026): "already personal" is read from the STORED profile kind, never from account_kind (a guess from the
    // plan that sent every new Basic and Pro buyer to the personal way).
    const chosen = signInRouteKind(session.user);
    if (chosen === "business") {
      autoKind.current = true;
      setPath("business-name");
      return;
    }
    autoKind.current = true;
    void goPersonal();
  }, [status, session, navigate, busy, path]);

  const fail = (e: unknown) => {
    if (e instanceof ApiError && e.code === "country_required") setNeedCountry(true);
    setError(
      e instanceof ApiError
        ? e.message
        : "Something went wrong.",
    );
  };

  const goPersonal = async () => {
    setError(null);
    setBusy(true);
    try {
      await rpc("workspace.personal", {});
      await refresh();
      window.location.replace("/dashboard");
    } catch (e) {
      fail(e);
    } finally {
      setBusy(false);
    }
  };

  const createOrg = async (event: React.FormEvent) => {
    event.preventDefault();
    setError(null);
    setBusy(true);
    try {
      if (needCountry) {
        if (!country) throw new ApiError("Choose your country to continue.", 400, "country_required");
        await setCountry(country);
      }
      const make = () => rpc("workspace.organisations", { name: org, domain: orgDomain, first: true });
      await make().catch(async (e: unknown) => {
        // he chose his country before the payment: it is sent again by itself, he is not asked twice
        if (!(e instanceof ApiError) || e.code !== "country_required" || needCountry || !country) throw e;
        await setCountry(country);
        await make();
      });
      await completeOnboarding();
      forgetDetails();
      void firstDay(true);
      await refresh();
      window.sessionStorage.removeItem("anexo.pending.workspace_kind");
      window.location.replace(orgDomain.trim() ? "/app/domains" : "/dashboard"); // his own domain: straight to the page that shows how it is connected
    } catch (e) {
      fail(e);
    } finally {
      setBusy(false);
    }
  };

  return status !== "signed-in" ? (
    <OnboardingIntro loading={status === "loading"} />
  ) : (
    <>
    <main className="relative flex min-h-screen items-center justify-center overflow-hidden bg-background px-4 py-16">
      <div
        aria-hidden
        className="pointer-events-none absolute left-1/2 top-[-14rem] h-[30rem] w-[54rem] -translate-x-1/2 rounded-full bg-cyan-accent/10 blur-[130px]"
      />

      <div className="ax-in relative w-full max-w-[42rem]">
        <div className="flex justify-center">
          <BrandMark />
        </div>

        <div className="mt-ax-4 rounded-2xl border border-border bg-card p-ax-5 shadow-2xl">
          {path === "choose" && (
            <div className="space-y-ax-3">
              <p className="ax-caption text-center text-muted-foreground">Preparing your workspace…</p>

              {error && (
                <p role="alert" className="ax-caption text-destructive">
                  {error}
                </p>
              )}
            </div>
          )}

          {path === "business-name" && (
            <FollowA>
            <form onSubmit={createOrg} className="space-y-ax-3">
              <div className="text-center">
                <Building2 className="mx-auto size-5 text-cyan-accent" />
                <h1 className="ax-heading mt-ax-2 text-foreground">Your company</h1>
                <p className="ax-caption mt-1">
                  Look if this is right, then continue. Both lines may stay empty.
                </p>
                {first?.steps.passkey && <p className="ax-caption mt-1 text-foreground">✓ Your passkey is ready</p>}
              </div>

              <div data-a className="space-y-1.5">
                <Label htmlFor="org" className="ax-caption text-foreground">
                  Company name <span className="font-normal text-muted-foreground">(optional)</span>
                </Label>
                <Input id="org" minLength={2} value={org} onChange={(e) => setOrg(e.target.value)} placeholder="Your company or team" />
              </div>

              <div data-a className="space-y-1.5">
                <Label htmlFor="org-domain" className="ax-caption text-foreground">
                  Your own domain <span className="font-normal text-muted-foreground">(optional)</span>
                </Label>
                <Input
                  id="org-domain"
                  value={orgDomain}
                  onChange={(e) => setOrgDomain(e.target.value)}
                  autoComplete="off"
                  placeholder="company.com"
                />
                <p className="ax-caption text-muted-foreground">{orgDomain.trim() ? "Next we show you step by step how to connect it." : "No domain yet? Leave it empty. You work on your @anexomail.com address and can add a domain any day."}</p>
              </div>

              {needCountry && <CountryPicker list={countries} value={country} onChange={setCountryIso} />}

              {error && (
                <p role="alert" className="ax-caption text-destructive">
                  {error}
                </p>
              )}

              <Button type="submit" className="ax-press ax-a-hover w-full" disabled={busy}>
                <HoverA busy={busy} />
                Continue
              </Button>
            </form>
            </FollowA>
          )}
        </div>
      </div>
    </main>
    <SiteFooter />
    </>
  );
}

function OnboardingIntro({ loading }: { loading: boolean }) {
  const { t } = useLocale();
  return (
    <>
    <main className="relative flex min-h-screen items-center justify-center overflow-hidden bg-background px-4 py-16">
      <div className="ax-in relative w-full max-w-[28rem] text-center">
        <BrandMark />
        <h1 className="ax-heading mt-ax-5 text-foreground">{t("Create your account for workspace")}</h1>
        <p className="ax-body mt-ax-2">
          {t("Sign in first. Then choose Personal or Business — no domain required on day one.")}
        </p>
        {loading ? (
          <p className="ax-caption mt-ax-4 flex items-center justify-center gap-2">
            <BrandSpinner className="size-4" />
            Checking your session…
          </p>
        ) : (
          <div className="mt-ax-4 flex flex-col gap-2">
            <Button asChild className="ax-press w-full">
              <Link to="/auth">
                <LogIn className="size-4" />
                Sign in
              </Link>
            </Button>
            <Button asChild variant="ghost" className="w-full">
              <Link to="/signup">
                Create your account for workspace
              </Link>
            </Button>
          </div>
        )}
      </div>
    </main>
    <SiteFooter />
    </>
  );
}
