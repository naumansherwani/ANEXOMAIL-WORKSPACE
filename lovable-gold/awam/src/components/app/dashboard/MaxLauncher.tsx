/**
 * Business Max Dashboard: the approved coloured apps launcher, ABOVE the old widgets (they stay intact).
 *
 * Rule 10 Dec 2026: old awam code first (plan-surface railItemVisible, AppShell rail, dashboard.ts, live.ts), then
 * advance. Everything here is real or says plainly that it is not there yet: no sample number, no mock, no
 * WebSocket, no Bun. Max has NO Bun fallback (src/lib/max-mode.ts), so a missing Rust answer is said in words.
 * Pure logic lives in src/lib/max-dashboard-pure.ts.
 */
import { Link } from "@tanstack/react-router";
import { useEffect, useState } from "react";

import { useSubscription } from "@/lib/billing-platform";
import { useSummary } from "@/lib/dashboard";
import { useLocale } from "@/lib/i18n";
import { useLiveState } from "@/lib/live";
import {
  GLYPHS,
  USERS_UNLIMITED_WORDS,
  groupApps,
  launcherApps,
  liveChip,
  readiness,
  readinessWords,
  storageWords,
  usersCount,
  type AppDef,
} from "@/lib/max-dashboard-pure";
import { MAX_NO_FALLBACK_CODE } from "@/lib/max-mode";
import type { WorkspacePlanId } from "@/lib/plan-surface";

const LIGHT_KEY = "axmx-light";

// Max sky (the approved demo): navy to deep blue, glass tiles, one running light along the top edge.
const CSS = `
.axmx{--s1:#060B19;--s2:#0A1730;--s3:#0F3460;--a1:#5FA8FF;--a2:#9CCBFF;--tx:#E8EEF9;--sf:#A9BAD6;--rim:rgba(255,170,70,.4);
 position:relative;overflow:hidden;border-radius:20px;padding:20px;color:var(--tx);
 background:radial-gradient(120% 140% at 85% -10%,var(--s3) 0%,transparent 55%),linear-gradient(160deg,var(--s2),var(--s1));
 border:1px solid rgba(156,203,255,.18);box-shadow:0 24px 60px -30px rgba(15,52,96,.9)}
.axmx::before{content:"";position:absolute;left:0;right:0;top:0;height:2px;
 background:linear-gradient(90deg,transparent,var(--a1),var(--a2),var(--rim),transparent);background-size:220% 100%}
.axmx[data-light="on"]::before{animation:axmxrun 6s linear infinite}
@keyframes axmxrun{from{background-position:120% 0}to{background-position:-120% 0}}
.axmx h2{margin:0;font-size:20px;line-height:1.25;font-weight:700;letter-spacing:-.01em;text-wrap:balance;
 background:linear-gradient(90deg,#E8EEF9,#9CCBFF);-webkit-background-clip:text;background-clip:text;color:transparent}
.axmx .top{display:flex;flex-wrap:wrap;align-items:center;gap:10px 14px;justify-content:space-between}
.axmx .chips{display:flex;flex-wrap:wrap;gap:8px;align-items:center}
.axmx .chip{display:inline-flex;align-items:center;gap:6px;min-height:28px;padding:0 10px;border-radius:999px;font-size:12px;
 border:1px solid rgba(156,203,255,.25);background:rgba(15,52,96,.35);color:var(--sf)}
.axmx .dot{width:7px;height:7px;border-radius:50%;background:#7C8AA5}
.axmx .chip[data-live="true"] .dot{background:#5FA8FF;box-shadow:0 0 8px #5FA8FF}
.axmx .sw{min-height:44px;min-width:44px;padding:0 12px;border-radius:12px;border:1px solid rgba(156,203,255,.3);
 background:rgba(15,52,96,.4);color:var(--tx);font-size:12px;cursor:pointer}
.axmx .sw:focus-visible,.axmx a.tile:focus-visible{outline:2px solid var(--a2);outline-offset:2px}
.axmx .cap{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,260px),1fr));gap:12px;margin-top:16px}
.axmx .card{border-radius:14px;padding:14px;background:rgba(10,23,48,.55);border:1px solid rgba(156,203,255,.16);backdrop-filter:blur(6px);min-width:0}
.axmx .card b{display:block;font-size:12px;font-weight:600;color:var(--sf);letter-spacing:.04em;text-transform:uppercase}
.axmx .big{margin-top:6px;font-size:22px;font-weight:700;overflow-wrap:anywhere}
.axmx .note{margin-top:8px;font-size:12.5px;line-height:1.5;color:var(--sf)}
.axmx .grp{margin-top:20px}
.axmx .grp h3{margin:0 0 8px;font-size:12px;font-weight:600;letter-spacing:.08em;text-transform:uppercase;color:var(--sf)}
.axmx ul{list-style:none;margin:0;padding:0;display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,150px),1fr));gap:10px}
.axmx li{margin:0;padding:0}
.axmx .tile{display:flex;flex-direction:column;align-items:flex-start;gap:8px;min-height:88px;height:100%;box-sizing:border-box;padding:12px;border-radius:14px;
 text-decoration:none;color:var(--tx);background:rgba(10,23,48,.55);border:1px solid rgba(156,203,255,.16);transition:transform .15s,border-color .15s}
.axmx a.tile:hover{transform:translateY(-2px);border-color:rgba(156,203,255,.5)}
.axmx .tile[aria-disabled="true"]{opacity:.62;cursor:default}
.axmx .ic{width:40px;height:40px;border-radius:12px;display:grid;place-items:center;flex:none}
.axmx .ic svg{width:22px;height:22px;fill:none;stroke:#fff;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}
.axmx .tile span.n{font-size:14px;font-weight:600;line-height:1.25;overflow-wrap:anywhere}
.axmx .tile span.r{font-size:11.5px;color:var(--sf)}
@media (prefers-reduced-motion:reduce){.axmx::before{animation:none!important}.axmx .tile{transition:none}.axmx a.tile:hover{transform:none}}
@media (max-width:480px){.axmx{padding:16px;border-radius:16px}}
`;

function Glyph({ k }: { k: string }) {
  return <svg viewBox="0 0 24 24" aria-hidden="true" dangerouslySetInnerHTML={{ __html: GLYPHS[k] ?? "" }} />;
}

function Tile({ a, t }: { a: AppDef; t: (s: string) => string }) {
  const r = readiness(a);
  const words = readinessWords(r);
  const body = (
    <>
      <span className="ic" style={{ background: `linear-gradient(145deg,${a.colors[0]},${a.colors[1]})` }}>
        <Glyph k={a.icon} />
      </span>
      <span className="n">{t(a.label)}</span>
      {words ? <span className="r">{t(words)}</span> : null}
    </>
  );
  // An app with no Rust twin at all cannot run without Bun, and Max has no Bun: say so, do not offer a dead link.
  if (r === "none") {
    return (
      <li>
        <div className="tile" aria-disabled="true">
          {body}
        </div>
      </li>
    );
  }
  return (
    <li>
      <Link to={a.to} className="tile">
        {body}
      </Link>
    </li>
  );
}

export function MaxLauncher({ enabled, plan, kind }: { enabled: boolean; plan: WorkspacePlanId; kind: "personal" | "business" | null }) {
  const { t } = useLocale();
  const live = useLiveState();
  const sub = useSubscription();
  const summary = useSummary(enabled);
  const [light, setLight] = useState<"on" | "off">("on");

  useEffect(() => {
    try {
      if (window.localStorage.getItem(LIGHT_KEY) === "off") setLight("off");
    } catch {
      /* storage can be blocked; the page works without it */
    }
  }, []);
  const flip = () => {
    const next = light === "on" ? "off" : "on";
    setLight(next);
    try {
      window.localStorage.setItem(LIGHT_KEY, next);
    } catch {
      /* ignore */
    }
  };

  const chip = liveChip(live.transport);
  const groups = groupApps(launcherApps({ plan, kind }));

  // Users: the page says Unlimited. The real count is shown only when the subscription answers with one.
  // The strict company cap is a backend and Hub matter and never appears here.
  const users = sub.data ? usersCount(sub.data.seats_used) : null;
  const subNotYet = (sub.error as { code?: string } | null)?.code === MAX_NO_FALLBACK_CODE;
  const storage = summary.data ? storageWords(summary.data.storage_used_bytes, summary.data.storage_limit_bytes) : null;
  const sumNotYet = (summary.error as { code?: string } | null)?.code === MAX_NO_FALLBACK_CODE;

  return (
    <section className="axmx" data-light={light} aria-labelledby="axmx-h">
      <style>{CSS}</style>
      <div className="top">
        <h2 id="axmx-h">{t("Your Business Max workspace")}</h2>
        <div className="chips">
          <span className="chip" data-live={chip.live ? "true" : "false"} role="status">
            <span className="dot" aria-hidden="true" />
            {t(chip.text)}
          </span>
          <button type="button" className="sw" aria-pressed={light === "on"} onClick={flip}>
            {light === "on" ? t("Light on") : t("Light off")}
          </button>
        </div>
      </div>

      <div className="cap">
        <div className="card">
          <b>{t("Users")}</b>
          <div className="big">{t(USERS_UNLIMITED_WORDS)}</div>
          {users !== null ? (
            <p className="note">
              {users.toLocaleString()} {t(users === 1 ? "user in your company" : "users in your company")}
            </p>
          ) : subNotYet ? (
            <p className="note">{t("The user count is not available yet on Business Max.")}</p>
          ) : null}
        </div>
        <div className="card">
          <b>{t("Storage")}</b>
          {storage ? (
            <div className="big">{storage}</div>
          ) : (
            <p className="note">
              {sumNotYet
                ? t("Not available yet on Business Max. It will appear here once its Rust service answers.")
                : summary.isLoading
                  ? t("Loading.")
                  : t("Storage is not available right now.")}
            </p>
          )}
        </div>
      </div>

      {groups.map((g) => (
        <div className="grp" key={g.group}>
          <h3>{t(g.group)}</h3>
          <ul>
            {g.apps.map((a) => (
              <Tile key={a.id} a={a} t={t} />
            ))}
          </ul>
        </div>
      ))}
    </section>
  );
}
