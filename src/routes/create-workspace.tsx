import { createFileRoute, Link } from "@tanstack/react-router";
import { useEffect, useMemo, useState, type FormEvent } from "react";

import { CountryPicker } from "@/components/auth/CountryPicker";
import { AgreeBox, PLEASE_AGREE } from "@/components/site/AgreeBox";
import { FollowA } from "@/components/site/FollowA";
import { DomainQuestion, PeopleQuestion } from "@/components/site/StartQuestions";
import { CycleToggle, savedPence } from "@/components/site/BillingToggle";
import { PriceCard } from "@/components/site/price/PriceCard";
import { SiteFooter } from "@/components/site/SiteFooter";
import { SiteNav } from "@/components/site/SiteNav";
import { BrandSpinner, HoverA } from "@/components/state/BrandLoader";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { ApiError } from "@/lib/api";
import { StartPasskey } from "@/components/auth/StartPasskey";
import { forgetStart, type KeyReader } from "@/lib/start-passkey";
import { countryList, filterBlocked, LOCAL_BLOCKED } from "@/lib/countries";
import { ALL_PLAN_CARDS } from "@/lib/plans";
import { cleanDomain, CYCLE_WORDS, dropKey, keepKey, keyFromHash, openStart, payStart, pounds, startKey, startPlans, startState, type PeopleStep, type StartPlan, type StartState } from "@/lib/signup-flow";

export const Route = createFileRoute("/create-workspace")({
  ssr: false,
  validateSearch: (s: Record<string, unknown>): { plan?: string; cycle?: string } => ({
    ...(typeof s.plan === "string" && /^[a-z_]{2,30}$/.test(s.plan) ? { plan: s.plan } : {}),
    ...(typeof s.cycle === "string" && s.cycle in CYCLE_WORDS ? { cycle: s.cycle } : {}),
  }),
  head: () => ({
    meta: [
      { title: "Create your workspace — ANEXOMAIL" },
      { name: "description", content: "Your name, your company and your plan. Then the payment, then your account." },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: CreateWorkspacePage,
});

const STEPS = ["Your workspace", "Your passkey", "Payment", "Your account"] as const;

function CreateWorkspacePage() {
  const search = Route.useSearch();
  const [plans, setPlans] = useState<StartPlan[] | null>(null);
  const [plan, setPlan] = useState(search.plan ?? "");
  const [cycle, setCycle] = useState(search.cycle ?? "monthly");
  const [person, setPerson] = useState("");
  const [company, setCompany] = useState("");
  const [email, setEmail] = useState("");
  const [country, setCountry] = useState("");
  const [own, setOwn] = useState(false); // the easy answer stands already: start with our address
  const [domain, setDomain] = useState("");
  const [domainProblem, setDomainProblem] = useState<string | null>(null);
  const [people, setPeople] = useState<number | null>(null);
  const [steps, setSteps] = useState<PeopleStep[]>([]);
  const [before, setBefore] = useState<StartState | null>(null);
  const [forgotten, setForgotten] = useState(false);
  const [agreed, setAgreed] = useState(false); // never ticked for him, also not when he comes back
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [visit, setVisit] = useState<string | null>(null); // his details are kept, now his passkey
  const [keyReady, setKeyReady] = useState<KeyReader | null>(null);
  const [down, setDown] = useState(false);
  const zone = useMemo(() => Intl.DateTimeFormat().resolvedOptions().timeZone ?? "", []);
  const [closed, setClosed] = useState<readonly string[]>(LOCAL_BLOCKED); // the signed list of the server is laid over the page's own
  const countries = useMemo(() => filterBlocked(countryList("en"), closed), [closed]);

  const load = () => {
    setDown(false);
    startPlans()
      .then((r) => {
        setPlans(r.plans);
        setSteps(r.people);
        setClosed(r.closed);
        setCountry((c) => (r.closed.includes(c) ? "" : c));
      })
      .catch(() => setDown(true));
  };
  useEffect(load, []);

  // he came back, or opened his private link on another device: his words stand here again
  useEffect(() => {
    const carried = keyFromHash(window.location.hash);
    if (carried) {
      keepKey(carried);
      window.history.replaceState(window.history.state, "", window.location.pathname + window.location.search); // the key does not stay in the address
    }
    const key = startKey();
    if (!key) return;
    startState(key)
      .then((f) => {
        setBefore(f);
        if (f.step !== "details" && f.step !== "checkout") return;
        setPerson((x) => x || f.person || "");
        setCompany((x) => x || f.company || "");
        setEmail((x) => x || f.email || "");
        setCountry((x) => x || f.country || "");
        setPlan((x) => x || f.plan);
        if (f.onboard?.way === "own" && f.onboard.domain) {
          setOwn(true);
          setDomain((x) => x || f.onboard?.domain || "");
        }
        if (f.onboard?.people) setPeople(f.onboard.people);
        if (!search.cycle && !search.plan) setCycle(f.cycle);
      })
      .catch(() => undefined);
    // once, when the page opens
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // his country out of the clock of his device; he can change it
  useEffect(() => {
    let live = true;
    void import("@/components/site/world/new-year-earth")
      .then(({ countryOf }) => {
        const iso = countries.find((c) => c.name === countryOf(zone))?.iso2;
        if (live && iso) setCountry((x) => x || iso);
      })
      .catch(() => undefined);
    return () => {
      live = false;
    };
  }, [zone, countries]);

  // the page is kept by the browser when he comes back from the payment
  useEffect(() => {
    const back = () => setBusy(false);
    window.addEventListener("pageshow", back);
    return () => window.removeEventListener("pageshow", back);
  }, []);

  const chosen = plans?.find((p) => p.plan === plan) ?? null;
  const price = chosen?.cycles.find((c) => c.cycle === cycle) ?? chosen?.cycles[0] ?? null;
  const card = ALL_PLAN_CARDS.find((p) => p.id === plan);
  const paid = before?.step === "paid" || before?.step === "payment_being_checked";

  const go = async (e: FormEvent) => {
    e.preventDefault();
    if (!chosen || !price || busy) return;
    setError(null);
    if (!country) return setError("Please choose your country.");
    if (!agreed) return setError(PLEASE_AGREE);
    const his = own ? cleanDomain(domain) : null;
    const wrong = (words: string) => {
      setDomainProblem(words);
      document.getElementById("cw-domain")?.focus();
    };
    setDomainProblem(null);
    if (own && !his) return wrong("That does not look like a domain. Please write it like yourcompany.com, or choose to add it later.");
    setBusy(true);
    try {
      const { key, words } = await openStart({ plan: chosen.plan, cycle: price.cycle, person: person.trim(), company: company.trim(), email: email.trim(), country, zone, onboard: { way: his ? "own" : "later", ...(his ? { domain: his } : {}), ...(people ? { people } : {}) } });
      if (words && own) return wrong(words);
      const f = await startState(key).catch(() => null);
      setKeyReady(f?.passkey?.ready ? ((f.passkey.reader as KeyReader) ?? "this_device") : null);
      setVisit(key);
      window.scrollTo({ top: 0 });
    } catch (x) {
      setError(x instanceof ApiError || x instanceof Error ? x.message : "Something went wrong. Nothing was charged.");
    } finally {
      setBusy(false);
    }
  };
  const pay = async () => {
    if (!visit || busy) return;
    setError(null);
    setBusy(true);
    try {
      await payStart(visit);
      window.setTimeout(() => setBusy(false), 20_000); // the payment page did not open: the button is free again
    } catch (x) {
      setBusy(false);
      setError(x instanceof Error ? x.message : "Something went wrong. Nothing was charged.");
    }
  };
  const forget = async () => {
    if (!visit || busy) return;
    setError(null);
    setBusy(true);
    try {
      await forgetStart(visit);
      dropKey();
      setVisit(null);
      setKeyReady(null);
      setAgreed(false);
      setForgotten(true);
    } catch (x) {
      setError(x instanceof Error ? x.message : "That did not work. Please try again.");
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="flex min-h-screen flex-col bg-background">
      <SiteNav />
      <main className="ax-container w-full flex-1 py-10 md:py-14">
        <ol className="flex flex-wrap gap-x-6 gap-y-2 text-[13px]" aria-label="Four steps">
          {STEPS.map((s, i) => {
            const now = paid ? 3 : visit ? 1 : 0;
            return (
              <li key={s} aria-current={i === now ? "step" : undefined} className={i === now ? "font-semibold text-foreground" : "text-muted-foreground"}>
                {i + 1}. {s}
                {i < now && " ✓"}
              </li>
            );
          })}
        </ol>

        {paid ? (
          <section className="mt-8 max-w-xl">
            <h1 className="text-3xl text-foreground md:text-4xl">{before?.step === "paid" ? "Your payment is here." : "Your payment is being checked."}</h1>
            <p className="mt-4 text-base leading-relaxed text-muted-foreground">
              {before?.label ?? "Your plan"}
              {before?.company ? ` for ${before.company}` : ""} waits for you. Create your account and it opens.
            </p>
            <Button asChild className="mt-7 min-h-12 px-7">
              <Link to="/signup">Create your account</Link>
            </Button>
          </section>
        ) : (
          <div className="mt-8 grid items-start gap-10 lg:grid-cols-[minmax(0,1fr)_minmax(0,22rem)]">
            {visit ? (
              <div className="min-w-0">
                <StartPasskey key={visit} visit={visit} ready={keyReady} paying={busy} onPay={() => void pay()} onBack={() => setVisit(null)} onForget={() => void forget()} />
                {error && (
                  <p role="alert" className="mt-3 text-sm text-destructive">
                    {error}
                  </p>
                )}
              </div>
            ) : (
            <FollowA className="min-w-0 max-w-xl">
            <form onSubmit={(e) => void go(e)} className="space-y-5">
              <div>
                <h1 className="text-3xl text-foreground md:text-4xl">Create your workspace</h1>
                <p className="mt-3 text-base leading-relaxed text-muted-foreground">Tell us who the workspace is for. Your passkey comes next, then the payment, then your account.</p>
              </div>
              {forgotten && (
                <p role="status" className="rounded-lg border border-border p-4 text-sm text-foreground">
                  Done. Your passkey was removed and nothing was charged.
                </p>
              )}
              <div data-a className="space-y-1.5">
                <Label htmlFor="cw-company" className="text-[13px] font-semibold">Company name</Label>
                <Input id="cw-company" className="h-11" required minLength={2} maxLength={80} autoComplete="organization" value={company} onChange={(e) => setCompany(e.target.value)} />
              </div>
              <div data-a className="space-y-1.5">
                <Label htmlFor="cw-person" className="text-[13px] font-semibold">Your name</Label>
                <Input id="cw-person" className="h-11" required maxLength={80} autoComplete="name" value={person} onChange={(e) => setPerson(e.target.value)} />
              </div>
              <div data-a className="space-y-1.5">
                <Label htmlFor="cw-email" className="text-[13px] font-semibold">An email address you read today</Label>
                <Input id="cw-email" className="h-11" type="email" required maxLength={254} autoComplete="email" value={email} onChange={(e) => setEmail(e.target.value)} aria-describedby="cw-email-why" />
                <p id="cw-email-why" className="text-[12px] text-muted-foreground">Your receipt goes here. Your new ANEXOMAIL address comes with your account.</p>
              </div>
              <div data-a>
                <CountryPicker list={countries} value={country} onChange={setCountry} />
              </div>
              <DomainQuestion own={own} onOwn={(v) => { setOwn(v); setDomainProblem(null); }} domain={domain} onDomain={(v) => { setDomain(v); setDomainProblem(null); }} problem={domainProblem} />
              {chosen && <PeopleQuestion steps={steps} plan={plan} planLabel={chosen.label} value={people} onValue={setPeople} onPlan={setPlan} />}
              <AgreeBox id="cw-agree" checked={agreed} onChange={setAgreed} />
              {error && (
                <p role="alert" className="text-sm text-destructive">
                  {error}
                </p>
              )}
              <Button type="submit" className="ax-a-hover min-h-12 w-full sm:w-auto sm:px-9" disabled={busy || !price}>
                {busy ? (
                  <>
                    <BrandSpinner className="size-4" />
                    One moment…
                  </>
                ) : (
                  <>
                    <HoverA />
                    Continue
                  </>
                )}
              </Button>
              <p className="text-[12px] text-muted-foreground">
                {chosen && price && (
                  <span className="font-semibold text-foreground">
                    {chosen.label}, {pounds(price.pence)} {CYCLE_WORDS[price.cycle]?.per}.{" "}
                  </span>
                )}
                Nothing is charged on this page.
              </p>
            </form>
            </FollowA>
            )}

            <aside className="min-w-0" aria-label="Your plan">
              {down ? (
                <div role="alert" className="rounded-xl border border-border p-5">
                  <p className="text-sm text-foreground">The plans could not be read right now. Nothing was charged.</p>
                  <Button type="button" variant="outline" className="mt-4 min-h-11" onClick={load}>
                    Try again
                  </Button>
                </div>
              ) : !plans ? (
                <p className="flex items-center gap-2 text-sm text-muted-foreground">
                  <BrandSpinner className="size-4" />
                  Reading the prices…
                </p>
              ) : chosen && price && card ? (
                <>
                  {/* his 1 Jan 2027 02:36 word: the button stands on top of the card whose price it changes */}
                  {chosen.cycles.length > 1 && (
                    <div className="mb-3 flex justify-center">
                      <CycleToggle cycles={chosen.cycles} value={price.cycle} onChange={setCycle} words={{ monthly: "Monthly", yearly: "Yearly", quarterly: "3 months", six_monthly: "6 months" }} />
                    </div>
                  )}
                  <PriceCard mini plan={chosen.plan} name={card.name} tagline={card.tagline} price={{ big: pounds(price.pence), suffix: CYCLE_WORDS[price.cycle]?.per ?? "" }} note={CYCLE_WORDS[price.cycle]?.name ?? ""}>
                    {null}
                  </PriceCard>
                  <p className="mt-3 text-[13px] text-muted-foreground" aria-live="polite">
                    <span className="font-semibold text-foreground">
                      {chosen.label}, {pounds(price.pence)} {CYCLE_WORDS[price.cycle]?.per}.
                    </span>
                    {savedPence(chosen.cycles, price.cycle) > 0 && ` You save ${pounds(savedPence(chosen.cycles, price.cycle))} against paying month by month.`}
                  </p>
                  <Link to="/plans" className="mt-3 inline-flex min-h-11 items-center text-sm font-semibold text-foreground underline-offset-4 hover:underline">
                    Choose another plan
                  </Link>
                </>
              ) : (
                <div className="space-y-2">
                  <p className="text-sm font-semibold text-foreground">Choose your plan</p>
                  {plans.map((p) => (
                    <button key={p.plan} type="button" onClick={() => setPlan(p.plan)} className="flex min-h-12 w-full items-center justify-between gap-3 rounded-lg border border-border px-4 text-left text-sm hover:border-primary">
                      <span className="font-semibold text-foreground">{p.label}</span>
                      <span className="text-muted-foreground">
                        {pounds(p.cycles[0]?.pence ?? 0)} {CYCLE_WORDS[p.cycles[0]?.cycle ?? ""]?.per}
                      </span>
                    </button>
                  ))}
                </div>
              )}
            </aside>
          </div>
        )}
      </main>
      <SiteFooter />
    </div>
  );
}
