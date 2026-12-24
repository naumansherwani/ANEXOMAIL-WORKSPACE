// P9 AW-ONB S1 (SQL E257, 22 Dec 2026): step 3 "Create your company account" and step 4 "Invite your team", inside the Domains page.
// His approved demo of 16 Dec 2026 (AWAM-DOMAIN-SETUP-AND-RENAME-DEMO-16DEC.html). Every rule is the database's (SQL E257); this file only shows
// the server's plain words. One button = one server call = everything or nothing. The ticks of the finish card are the server's word only.
import { useEffect, useMemo, useRef, useState } from "react";
import { Check, CircleAlert, Loader2, MinusCircle, ShieldCheck } from "lucide-react";

import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import type { ApiError } from "@/lib/api";
import {
  checkCompanyName,
  fetchCompanyTicks,
  useCompanyOffer,
  useCreateCompanyAccount,
  useInviteTeamMember,
  useRetryCompanyWelcome,
} from "@/lib/company-account";
import {
  CREATE_BUTTON,
  HELP_LINE,
  VERIFY_FIRST,
  displayProblem,
  busyRetryDelayMs,
  doorErrorWords,
  keepAsking,
  nfcName,
  pollDelayMs,
  settledAfter,
  showRetry,
  localProblem,
  newRequestKey,
  payloadSignature,
  showSigninSwitch,
  signinUsable,
  suggestLocal,
  teamProblem,
  tickRows,
  type CompanyCheck,
  type CompanyTicks,
} from "@/lib/company-account-pure";
import { checkCompanyReceipt, companyReceiptFile, companyReceiptWords, type CompanyReceipt, type ReceiptCheck } from "@/lib/company-receipt";
import { useLocale } from "@/lib/i18n";
import { usePasskeyStatus } from "@/lib/passkey";
import { notify } from "@/lib/notify";
import { MaxSwitch, useMaxSkin } from "@/components/app/settings/MaxSwitch";

function errWords(e: unknown): string {
  const x = e as Partial<ApiError> | null;
  return doorErrorWords(x?.status, x?.code, x?.message);
}

/** The whole step. An engine without the company doors answers an error to the offer: then nothing is shown (the page stays as it was). */
export function CompanyAccountStep({ enabled }: { enabled: boolean }) {
  const { t } = useLocale();
  const offer = useCompanyOffer(enabled);
  const [justMade, setJustMade] = useState<string | null>(null);

  if (!enabled || offer.isLoading || offer.isError || !offer.data?.ok || offer.data.enabled === false) return null;
  const o = offer.data;
  const mine = o.mine ?? [];
  const current = justMade ?? mine[0]?.setup_id ?? null;
  // SQL E258 (found live 22 Dec 2026): a person who already has a company mailbox (made before this form) is told so and goes on to step 4; the form stays
  // only for a verified domain where he has none yet
  const owned = o.owned ?? [];
  const readyDomains = (o.domains ?? []).filter((d) => d.ready);
  const freeDomains = readyDomains.filter((d) => !owned.some((x) => x.domain_id === d.id));

  return (
    <section aria-labelledby="ax-company-h" className="space-y-ax-3">
      <div className="flex flex-wrap items-center gap-3">
        <h3 id="ax-company-h" className="ax-heading">
          {t("Create your company account")}
        </h3>
        <span className="ax-caption">{t("Step 3")}</span>
      </div>

      {!o.any_ready ? (
        <div className="ax-plane rounded-2xl p-ax-4">
          <p className="ax-label">{t(VERIFY_FIRST)}</p>
          <p className="ax-caption mt-1">{t("When all five checks of your domain are green, you can make your own company address here.")}</p>
        </div>
      ) : current ? (
        <>
          <FinishCard setupId={current} />
          <TeamStep domains={readyDomains} />
        </>
      ) : owned.length > 0 ? (
        <>
          <div className="ax-plane rounded-2xl p-ax-4">
            <p className="ax-label">{t("You already have a company address")}</p>
            <ul className="mt-2 space-y-1">
              {owned.map((x) => (
                <li key={x.address} className="ax-caption flex items-center gap-2 select-text [overflow-wrap:anywhere]">
                  <Check className="size-4 shrink-0 text-success" aria-hidden="true" />
                  {x.address}
                </li>
              ))}
            </ul>
            <p className="ax-caption mt-2">{t("This step is done. You can invite your team below.")}</p>
          </div>
          {freeDomains.length > 0 ? <CompanyForm onMade={(id) => setJustMade(id)} only={freeDomains.map((d) => d.id)} /> : null}
          <TeamStep domains={readyDomains} />
        </>
      ) : (
        <CompanyForm onMade={(id) => setJustMade(id)} />
      )}
      <p className="ax-caption px-1 select-text">{t(HELP_LINE)}</p>
    </section>
  );
}

function CompanyForm({ onMade, only }: { onMade: (setupId: string) => void; only?: string[] }) {
  const { t } = useLocale();
  const offer = useCompanyOffer(true);
  const o = offer.data!;
  const onlyKey = only?.join(",") ?? "";
  const ready = useMemo(() => (o.domains ?? []).filter((d) => d.ready && (!onlyKey || onlyKey.split(",").includes(d.id))), [o.domains, onlyKey]);
  const [domainId, setDomainId] = useState(ready[0]?.id ?? "");
  const [display, setDisplay] = useState(o.suggest_name ?? "");
  const [local, setLocal] = useState(suggestLocal(o.suggest_name));
  const [signin, setSignin] = useState(showSigninSwitch(o) && o.signin_ready === true);
  const maxLook = useMaxSkin(); // O-87: the one Max switch on Business Max
  const [check, setCheck] = useState<CompanyCheck | null>(null);
  const [checking, setChecking] = useState(false);
  const [problem, setProblem] = useState<string | null>(null);
  const create = useCreateCompanyAccount();
  // one request key per set of details: a retry of the same details sends the same key, so nothing is ever made twice
  const keyRef = useRef<{ sig: string; key: string } | null>(null);

  useEffect(() => {
    if (!ready.some((d) => d.id === domainId)) setDomainId(ready[0]?.id ?? "");
  }, [ready, domainId]);

  // the live line under the name: asked 400 ms after the last key press, never for a name the quick rule already refuses
  useEffect(() => {
    setCheck(null);
    if (!domainId || localProblem(local)) return;
    let alive = true;
    setChecking(true);
    const h = setTimeout(() => {
      checkCompanyName(domainId, local.trim().toLowerCase())
        .then((c) => alive && setCheck(c))
        .catch(() => alive && setCheck(null))
        .finally(() => alive && setChecking(false));
    }, 400);
    return () => {
      alive = false;
      clearTimeout(h);
      setChecking(false);
    };
  }, [domainId, local]);

  const switchShown = showSigninSwitch(o);
  const switchUsable = signinUsable(o, check);
  useEffect(() => {
    if (!switchUsable && signin) setSignin(false);
  }, [switchUsable, signin]);

  const domain = ready.find((d) => d.id === domainId);
  const quick = localProblem(local);
  const dProblem = displayProblem(display);
  const lineWords = quick ?? (check && !check.ok ? check.words : null);
  const canPress = Boolean(domain) && !quick && !dProblem && check?.ok === true && !create.isPending;

  const press = (attempt = 0) => {
    setProblem(null);
    const sig = payloadSignature(domainId, local, display, signin && switchUsable);
    if (!keyRef.current || keyRef.current.sig !== sig) keyRef.current = { sig, key: newRequestKey() };
    create.mutate(
      { domain_id: domainId, local: local.trim().toLowerCase(), display_name: nfcName(display), signin: signin && switchUsable, idempotency_key: keyRef.current.key },
      {
        onSuccess: (r) => {
          if (!r.ok || !r.setup_id) {
            setProblem(r.words || t("This could not be done. Please try again."));
            return;
          }
          keyRef.current = null;
          notify.done(`${r.address ?? ""} ${t("is ready")}`.trim());
          onMade(r.setup_id);
        },
        onError: (e) => {
          const x = e as Partial<ApiError> | null;
          // 409 = the first call is still running: wait and ask again with the SAME key (nothing is made twice); the server also sends Retry-After
          const wait = x?.status === 409 || x?.code === "key_in_use" ? busyRetryDelayMs(attempt + 1) : null;
          if (wait != null) {
            setProblem(errWords(e));
            setTimeout(() => press(attempt + 1), wait);
            return;
          }
          // an expired key is never sent again: the next press takes a new one
          if (x?.code === "key_expired") keyRef.current = null;
          setProblem(errWords(e));
        },
      },
    );
  };

  return (
    <form
      className="ax-plane space-y-ax-3 rounded-2xl p-ax-4"
      onSubmit={(e) => {
        e.preventDefault();
        if (canPress) press();
      }}
    >
      <div className="grid gap-ax-3 sm:grid-cols-[minmax(0,1fr)_auto_minmax(0,1fr)] sm:items-end">
        <label className="min-w-0 space-y-1">
          <span className="ax-caption">{t("Your company address")}</span>
          <Input
            value={local}
            autoComplete="off"
            spellCheck={false}
            inputMode="email"
            aria-invalid={Boolean(lineWords)}
            aria-describedby="ax-company-line"
            className="min-h-11 sm:min-h-9"
            onChange={(e) => setLocal(e.target.value)}
            placeholder={t("name")}
          />
        </label>
        <span className="ax-label hidden pb-2 sm:block" aria-hidden="true">
          @
        </span>
        <label className="min-w-0 space-y-1">
          <span className="ax-caption">{t("Domain")}</span>
          <select
            className="h-11 w-full min-w-0 rounded-md border border-border bg-background px-3 text-sm text-foreground sm:h-9"
            value={domainId}
            onChange={(e) => setDomainId(e.target.value)}
          >
            {ready.map((d) => (
              <option key={d.id} value={d.id}>
                @{d.domain}
              </option>
            ))}
          </select>
        </label>
      </div>
      <p id="ax-company-line" className="ax-caption min-h-5" aria-live="polite">
        {checking ? t("Checking…") : lineWords ? <span className="text-warning">{lineWords}</span> : check?.ok ? <span className="text-success">{`${check.address} ${t("is free")}`}</span> : null}
      </p>

      <label className="block min-w-0 space-y-1">
        <span className="ax-caption">{t("Name people will see")}</span>
        <Input value={display} maxLength={80} className="min-h-11 sm:min-h-9" onChange={(e) => setDisplay(e.target.value)} aria-invalid={Boolean(display && dProblem)} />
        {display && dProblem ? <span className="ax-caption text-warning">{dProblem}</span> : null}
      </label>

      {switchShown ? (
        <label className={`flex min-h-11 items-start gap-3 ${switchUsable ? "" : "opacity-60"}`}>
          {maxLook ? (
            <MaxSwitch on={signin && switchUsable} disabled={!switchUsable} onChange={setSignin} label={t("Use this address to sign in")} />
          ) : (
          <input
            type="checkbox"
            role="switch"
            className="mt-1 size-5 shrink-0 accent-[var(--primary)]"
            checked={signin && switchUsable}
            disabled={!switchUsable}
            onChange={(e) => setSignin(e.target.checked)}
          />
          )}
          <span className="min-w-0">
            <span className="ax-label block">{t("Use this address to sign in")}</span>
            <span className="ax-caption block">
              {switchUsable ? t("You can then sign in with this address or with your Anexomail name. Both open the same account.") : (check?.signin_words ?? o.signin_words ?? "")}
            </span>
          </span>
        </label>
      ) : null}

      {problem ? (
        <p className="ax-caption text-warning" role="alert">
          {problem}
        </p>
      ) : null}
      <Button type="submit" className="min-h-11 w-full sm:w-auto" disabled={!canPress}>
        {create.isPending ? <Loader2 className="size-4 animate-spin" aria-hidden="true" /> : null}
        {t(CREATE_BUTTON)}
      </Button>
    </form>
  );
}

function TickIcon({ state }: { state: "done" | "waiting" | "failed" | "off" }) {
  if (state === "done") return <Check className="size-4 text-success" aria-hidden="true" />;
  if (state === "failed") return <CircleAlert className="size-4 text-warning" aria-hidden="true" />;
  if (state === "off") return <MinusCircle className="size-4 text-muted-foreground" aria-hidden="true" />;
  return <Loader2 className="size-4 animate-spin text-muted-foreground" aria-hidden="true" />;
}

/** The finish card: "name@company.com is ready" with four live ticks; a failed tick has one plain line and Retry. */
function FinishCard({ setupId }: { setupId: string }) {
  const { t } = useLocale();
  const [ticks, setTicks] = useState<CompanyTicks | null>(null);
  const [asked, setAsked] = useState(0);
  const [problem, setProblem] = useState<string | null>(null);
  const retry = useRetryCompanyWelcome();
  const passkey = usePasskeyStatus(true);
  const openedAt = useRef(Date.now());
  const settled = settledAfter(Date.now() - openedAt.current);
  const [receipt, setReceipt] = useState<{ check: ReceiptCheck; receipt: CompanyReceipt | null } | null>(null);
  const [copied, setCopied] = useState(false);

  // the signed receipt (SQL E258): checked on this device with the kernel; asked again a few times while the head is still being signed
  useEffect(() => {
    let alive = true;
    let tries = 0;
    const look = () => {
      void checkCompanyReceipt(setupId).then((v) => {
        if (!alive) return;
        setReceipt(v);
        if (!v.check.ok && v.check.reason === "not_signed_yet" && ++tries < 4) setTimeout(look, 3000);
      });
    };
    look();
    return () => {
      alive = false;
    };
  }, [setupId]);

  useEffect(() => {
    let alive = true;
    if (asked > 0 && !keepAsking(ticks, asked, settledAfter(Date.now() - openedAt.current))) return;
    const h = setTimeout(
      () => {
        fetchCompanyTicks(setupId)
          .then((v) => alive && setTicks(v))
          .catch((e) => alive && setProblem(errWords(e)))
          .finally(() => alive && setAsked((n) => n + 1));
      },
      pollDelayMs(asked),
    );
    return () => {
      alive = false;
      clearTimeout(h);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [setupId, asked]);

  const rows = tickRows(ticks, passkey.data && !passkey.data.unknown ? passkey.data.count : null, settled);
  const allDone = rows.every((r) => r.state === "done" || r.state === "off");

  return (
    <div className="ax-plane rounded-2xl p-ax-4" aria-live="polite">
      <p className="ax-title [overflow-wrap:anywhere]">{ticks?.address ? `${ticks.address} ${t("is ready")}` : t("Making your company account…")}</p>
      <ul className="mt-ax-3 space-y-2">
        {rows.map((r) => (
          <li key={r.key} className="flex items-start gap-2">
            <span className="mt-0.5">
              <TickIcon state={r.state} />
            </span>
            <span className="min-w-0">
              <span className="ax-label block">{t(r.label)}</span>
              {r.note ? <span className="ax-caption block">{t(r.note)}</span> : null}
            </span>
          </li>
        ))}
      </ul>
      {problem ? <p className="ax-caption mt-2 text-warning">{problem}</p> : null}
      <div className="mt-ax-3 flex items-start gap-2 border-t border-border pt-ax-3">
        <span className="mt-0.5">
          {receipt?.check.ok ? <ShieldCheck className="size-4 text-success" aria-hidden="true" /> : receipt ? <MinusCircle className="size-4 text-muted-foreground" aria-hidden="true" /> : <Loader2 className="size-4 animate-spin text-muted-foreground" aria-hidden="true" />}
        </span>
        <span className="min-w-0">
          <span className="ax-label block">{t("Signed receipt")}</span>
          <span className="ax-caption block select-text">{t(companyReceiptWords(receipt?.check ?? null))}</span>
          {receipt?.check.ok && receipt.receipt ? (
            <Button
              variant="ghost"
              className="mt-1 min-h-11 px-2"
              onClick={() => {
                const text = companyReceiptFile(receipt.receipt!);
                void navigator.clipboard
                  ?.writeText(text)
                  .then(() => setCopied(true))
                  .catch(() => setCopied(false));
              }}
            >
              {copied ? t("Receipt copied") : t("Copy receipt")}
            </Button>
          ) : null}
        </span>
      </div>
      {showRetry(ticks, asked, settled) ? (
        <Button
          variant="outline"
          className="mt-ax-3 min-h-11"
          disabled={retry.isPending}
          onClick={() => {
            setProblem(null);
            retry.mutate(setupId, {
              onSuccess: (v) => {
                if (!v.ok) setProblem(v.words ?? null);
                else setTicks(v);
                openedAt.current = Date.now();
                setAsked(1);
              },
              onError: (e) => setProblem(errWords(e)),
            });
          }}
        >
          {t("Retry")}
        </Button>
      ) : null}
      {allDone ? <p className="ax-caption mt-ax-3">{t("Everything is ready. Invite your team below.")}</p> : null}
    </div>
  );
}

/** Step 4: the same small form per person; an invitation to his own e-mail, his company mailbox is made when he joins, he sets his own passkey. */
function TeamStep({ domains }: { domains: { id: string; domain: string }[] }) {
  const { t } = useLocale();
  const invite = useInviteTeamMember();
  const [email, setEmail] = useState("");
  const [local, setLocal] = useState("");
  const [domainId, setDomainId] = useState(domains[0]?.id ?? "");
  const [problem, setProblem] = useState<string | null>(null);
  const [sent, setSent] = useState<string[]>([]);
  if (domains.length === 0) return null;
  const quick = teamProblem(email, local);

  return (
    <form
      className="ax-plane space-y-ax-3 rounded-2xl p-ax-4"
      onSubmit={(e) => {
        e.preventDefault();
        if (quick || invite.isPending) return;
        setProblem(null);
        invite.mutate(
          { email: email.trim(), mailbox: local.trim().toLowerCase(), domain_id: domainId },
          {
            onSuccess: (r) => {
              const failed = r.failed?.[0];
              if (failed || (r.over_seats ?? 0) > 0 || (r.invited ?? []).length + (r.resent ?? []).length === 0) {
                setProblem(failed ? t("The invitation could not be sent. Check the e-mail address and try again.") : t("The invitation could not be sent. Check your free seats."));
                return;
              }
              setSent((s) => [...s, r.work_address ?? email.trim()]);
              setEmail("");
              setLocal("");
            },
            onError: (e) => setProblem(errWords(e)),
          },
        );
      }}
    >
      <div className="flex flex-wrap items-center gap-3">
        <p className="ax-label">{t("Invite your team")}</p>
        <span className="ax-caption">{t("Step 4")}</span>
      </div>
      <p className="ax-caption">{t("Each person gets an invitation and sets up their own passkey. Nobody is ever given a password.")}</p>
      <div className="grid gap-ax-3 sm:grid-cols-2">
        <label className="min-w-0 space-y-1">
          <span className="ax-caption">{t("Their e-mail (where the invitation goes)")}</span>
          <Input value={email} type="email" autoComplete="off" className="min-h-11 sm:min-h-9" onChange={(e) => setEmail(e.target.value)} />
        </label>
        <div className="grid min-w-0 grid-cols-[minmax(0,1fr)_minmax(0,1fr)] gap-2">
          <label className="min-w-0 space-y-1">
            <span className="ax-caption">{t("Their company address")}</span>
            <Input value={local} autoComplete="off" spellCheck={false} className="min-h-11 sm:min-h-9" onChange={(e) => setLocal(e.target.value)} placeholder={t("name")} />
          </label>
          <label className="min-w-0 space-y-1">
            <span className="ax-caption">{t("Domain")}</span>
            <select className="h-11 w-full min-w-0 rounded-md border border-border bg-background px-3 text-sm text-foreground sm:h-9" value={domainId} onChange={(e) => setDomainId(e.target.value)}>
              {domains.map((d) => (
                <option key={d.id} value={d.id}>
                  @{d.domain}
                </option>
              ))}
            </select>
          </label>
        </div>
      </div>
      {email || local ? quick ? <p className="ax-caption text-warning">{quick}</p> : null : null}
      {problem ? (
        <p className="ax-caption text-warning" role="alert">
          {problem}
        </p>
      ) : null}
      <Button type="submit" variant="outline" className="min-h-11 w-full sm:w-auto" disabled={Boolean(quick) || invite.isPending}>
        {t("Send invitation")}
      </Button>
      {sent.length > 0 ? (
        <ul className="space-y-1">
          {sent.map((s) => (
            <li key={s} className="ax-caption flex items-center gap-2 [overflow-wrap:anywhere]">
              <Check className="size-4 text-success" aria-hidden="true" />
              {`${t("Invitation sent")}: ${s}`}
            </li>
          ))}
        </ul>
      ) : null}
    </form>
  );
}
