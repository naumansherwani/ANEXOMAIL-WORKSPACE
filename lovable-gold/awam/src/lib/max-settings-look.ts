/**
 * The look of the Business Max Settings Center = the approved demo v4 (24 Dec 2026), copied rule by rule
 * (his 24 Dec 2026 05:01 word: "demo v4 ke ek ek code se match kero"). Scoped to [data-ax-max-settings], which only
 * the Max settings layout carries, so no other package and no other page changes. Plain CSS (not Tailwind classes)
 * so every value can be read against the demo file:
 *   AWAM-MAX-SETTINGS-IMPROVEMENTS-DEMO-V4-APPROVED-PRESERVE-24DEC.html (the preserved demo folder of the repo)
 * The open tab carries the same Steel to Silver line as the Organisation Center tabs (max-skin-pure.ts).
 */
export const MAX_SETTINGS_SCOPE = "[data-ax-max-settings]";

const S = MAX_SETTINGS_SCOPE;

/** Demo v4 tokens, word for word. */
export const MAX_SETTINGS_TOKENS = {
  bg: "#060B19",
  panel: "#0F2347",
  card: "rgba(9,19,42,.78)",
  fg: "#E8EEF9",
  mute: "#A9BAD6",
  line: "rgba(156,203,255,.18)",
  pri: "#2F6FD0",
  sky: "#5FA8FF",
  ice: "#9CCBFF",
  amb: "#FFAA46",
} as const;

/** The Steel to Silver line under the open tab (the same gradient the Org tabs use). */
export const MAX_TAB_LINE = "linear-gradient(90deg,#1E3557,#3A5F9A,#C3CCD8,#F5F8FB)";

export function maxSettingsCss(): string {
  const t = MAX_SETTINGS_TOKENS;
  return [
    `${S}{--mxs-fg:${t.fg};--mxs-mute:${t.mute};--mxs-line:${t.line};--mxs-pri:${t.pri};--mxs-sky:${t.sky};--mxs-ice:${t.ice};--mxs-card:${t.card};color:var(--mxs-fg)}`,
    // .wrap{max-width:1160px;margin:0 auto} - the tabs, the meaning line and the card share ONE left edge.
    `${S} .mxs-wrap{box-sizing:border-box;width:100%;max-width:1160px;margin:0 auto;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}`,
    // HIS 24 Dec 2026 06:02 word: the Settings Center wears the same page name as every other Max folder (People, Org...):
    // Ice caps letters with the A logo side lines, the very values of max-skin-pure.ts maxFrameCss (copied, not shared).
    `${S} .mxs-h1{display:flex;align-items:center;gap:10px;margin:0;font:600 15px/1.3 Montserrat,Inter,system-ui,sans-serif;letter-spacing:.3em;text-transform:uppercase;color:var(--mxs-ice);white-space:nowrap}`,
    `${S} .mxs-h1::before,${S} .mxs-h1::after{content:"";flex:none;width:22px;height:4px;background:linear-gradient(#E6EBF1,#E6EBF1) top/100% 1px no-repeat,linear-gradient(#3A5F9A,#3A5F9A) bottom/100% 1px no-repeat}`,
    `${S} .mxs-h1::before{-webkit-mask:linear-gradient(90deg,transparent,#000);mask:linear-gradient(90deg,transparent,#000)}`,
    `${S} .mxs-h1::after{margin-left:-.3em;-webkit-mask:linear-gradient(90deg,#000,transparent);mask:linear-gradient(90deg,#000,transparent)}`,
    `${S} .mxs-sub{color:var(--mxs-mute);font-size:13px;margin:4px 0 14px}`,
    // .search
    `${S} .mxs-search{flex:1;min-width:220px;display:flex;align-items:center;gap:8px;background:var(--mxs-card);border:1px solid var(--mxs-line);border-radius:12px;padding:0 12px;min-height:44px;color:var(--mxs-mute);margin-bottom:12px}`,
    `${S} .mxs-search:focus-within{border-color:rgba(95,168,255,.75);box-shadow:0 0 0 3px rgba(47,111,208,.28)}`,
    `${S} .mxs-search input{flex:1;min-width:0;background:transparent;border:0;outline:0;color:var(--mxs-fg);font:400 14px Inter,system-ui,sans-serif;min-height:42px;padding:0}`,
    `${S} .mxs-search kbd{font:500 11px Inter,system-ui,sans-serif;color:var(--mxs-mute);border:1px solid var(--mxs-line);border-radius:6px;padding:1px 6px}`,
    // .tabs and .tab
    `${S} .mxs-tabs{display:flex;gap:4px;overflow-x:auto;border-bottom:1px solid var(--mxs-line);margin-bottom:6px;scrollbar-width:none}`,
    `${S} .mxs-tabs::-webkit-scrollbar{display:none}`,
    `${S} .mxs-tab{color:var(--mxs-mute);font:500 14px Inter,system-ui,sans-serif;padding:10px 11px;min-height:44px;white-space:nowrap;position:relative;display:inline-flex;align-items:center;text-decoration:none;background:transparent;border:0}`,
    `${S} .mxs-tab:hover{color:var(--mxs-fg)}`,
    `${S} .mxs-tab[aria-selected="true"]{color:var(--mxs-fg)}`,
    `${S} .mxs-tab[aria-selected="true"]::after{content:"";position:absolute;left:10px;right:10px;bottom:-1px;height:3px;border-radius:3px;background:${MAX_TAB_LINE};box-shadow:0 0 8px rgba(195,204,216,.35)}`,
    // .meaning: words on the left, Reset this tab on the right.
    `${S} .mxs-meaning{color:var(--mxs-mute);font-size:13px;margin:8px 0 14px;display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap;align-items:center}`,
    `${S} .mxs-link{color:var(--mxs-sky);font:500 13px Inter,system-ui,sans-serif;background:transparent;border:0;padding:0;min-height:32px;cursor:pointer;text-decoration:none}`,
    `${S} .mxs-link:disabled{opacity:.5}`,
    // .card .grp .row
    `${S} .mxs-card{background:var(--mxs-card);border:1px solid var(--mxs-line);border-radius:16px;padding:6px 18px;backdrop-filter:blur(10px);-webkit-backdrop-filter:blur(10px)}`,
    `${S} .mxs-card + .mxs-card{margin-top:14px}`,
    `${S} .mxs-grp{font:600 12px Inter,system-ui,sans-serif;letter-spacing:.04em;color:var(--mxs-ice);padding:16px 0 4px;border-bottom:1px solid var(--mxs-line);margin:0}`,
    `${S} .mxs-row{display:flex;justify-content:space-between;align-items:center;gap:16px;padding:14px 0;border-bottom:1px solid var(--mxs-line);flex-wrap:wrap}`,
    `${S} .mxs-row:last-child{border-bottom:0}`,
    `${S} .mxs-row.mxs-col{display:block}`,
    `${S} .mxs-row > .mxs-text{min-width:0;flex:1 1 220px}`,
    `${S} .mxs-row b,${S} .mxs-row .mxs-t{font-weight:600;font-size:14px;color:var(--mxs-fg)}`,
    `${S} .mxs-row small,${S} .mxs-row .mxs-d{display:block;color:var(--mxs-mute);font-size:12.5px;margin-top:2px}`,
    // select, .in
    `${S} .mxs-card select,${S} .mxs-card textarea,${S} .mxs-card input:not([type="range"]):not([type="checkbox"]),${S} .mxs-in{background:#0B1630;color:var(--mxs-fg);border:1px solid var(--mxs-line);border-radius:10px;min-height:40px;padding:0 10px;font:400 13px Inter,system-ui,sans-serif;max-width:100%}`,
    `${S} .mxs-card textarea{padding:8px 10px;min-height:72px}`,
    `${S} .mxs-card select:focus,${S} .mxs-card textarea:focus,${S} .mxs-card input:focus,${S} .mxs-in:focus{outline:0;border-color:rgba(95,168,255,.75);box-shadow:0 0 0 3px rgba(47,111,208,.28)}`,
    `${S} .mxs-card input[type="range"]{accent-color:var(--mxs-pri);width:160px}`,
    // .btn .ghost
    `${S} .mxs-btn{display:inline-flex;align-items:center;justify-content:center;background:var(--mxs-pri);color:#fff;border:0;border-radius:10px;min-height:40px;padding:0 16px;font:600 13px Inter,system-ui,sans-serif;cursor:pointer;text-decoration:none}`,
    `${S} .mxs-btn.mxs-ghost{background:transparent;color:var(--mxs-fg);border:1px solid var(--mxs-line)}`,
    `${S} .mxs-btn:disabled{opacity:.5;cursor:not-allowed}`,
    // .savebar
    `${S} .mxs-savebar{display:flex;flex-wrap:wrap;align-items:center;gap:10px;background:#0B1630;border:1px solid rgba(95,168,255,.45);border-radius:14px;padding:12px 14px;box-shadow:0 12px 40px rgba(0,0,0,.45)}`,
    `${S} .mxs-savebar .mxs-in{flex:1;min-width:180px}`,
    // .confirm
    `${S} .mxs-confirm{flex-basis:100%;display:flex;flex-direction:column;gap:10px;background:#1a1220;border:1px solid rgba(255,170,70,.45);border-radius:12px;padding:12px 14px;color:var(--mxs-fg)}`,
    `${S} .mxs-changed{margin-left:8px;font-size:11px;font-weight:600;color:var(--mxs-sky)}`,
    `${S} .mxs-empty{color:var(--mxs-mute);font-size:13px;padding:18px 0}`,
    `${S} .mxs-ok{color:#4ADE80;font-weight:600}`,
    `${S} .mxs-bad{color:#F87171}`,
    `@media (max-width:600px){${S} .mxs-row{align-items:flex-start}}`,
  ].join("\n");
}
