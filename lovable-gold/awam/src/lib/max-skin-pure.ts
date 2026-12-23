/**
 * Business Max look: pure logic (no React, no network, no storage, no import from the Hub).
 *
 * His orders (10 Dec 2026): the packages that exist stay as they are; Max is the same pattern with its OWN
 * colours and icons only (the way Hub and Founder took the awam pattern and changed only colours). The sidebar
 * with the coloured icon tiles is APPROVED (demo files AWAM-MAX-DASHBOARD-*-DEMO-10DEC.html, words kept in
 * docs/claude/AWAM-MAX-SIDEBAR-AND-SKIN-PRESERVE-10DEC.md).
 *
 * What this module is: a COLOUR TOKEN OVERRIDE (custom properties only) scoped to one body attribute that is set
 * only for the business_max plan, plus the colours of the rail icon tiles. No widget file is edited, no word of any
 * screen changes, and NO technology sentence or claim is added anywhere (the footer and the sign-in page are
 * promises; this file makes none).
 */

/** The body attribute that switches the Max look on. Only the business_max plan ever sets it. */
export const MAX_SKIN_ATTR = "data-axplan";
export const MAX_SKIN_VALUE = "business_max";

/** True only for the Max plan id. Anything else (other plans, null, junk) never gets the Max look. */
export function isMaxSkin(plan: unknown): boolean {
  return plan === MAX_SKIN_VALUE;
}

/**
 * The Max colour tokens (his approved demo v2). Custom properties only, so every original widget (which reads
 * var(--card), var(--border) and so on through Tailwind) wears the Max colours without being edited.
 */
export const MAX_SKIN_TOKENS: Readonly<Record<string, string>> = {
  "--background": "rgba(6,11,25,.58)", // his 23 Dec 04:47 word: every page wears the Max ground (frosted, not flat Pro navy)
  "--foreground": "#E8EEF9",
  "--card": "rgba(9,19,42,.58)",
  "--card-foreground": "#E8EEF9",
  "--popover": "#0A1730",
  "--popover-foreground": "#E8EEF9",
  "--secondary": "#0F2347",
  "--muted": "#0F2347",
  "--accent": "#0F2347",
  "--surface-2": "#0F2347",
  "--border": "rgba(156,203,255,.18)",
  "--input": "rgba(156,203,255,.22)",
  "--primary": "#2F6FD0",
  "--primary-foreground": "#fff",
  "--muted-foreground": "#A9BAD6",
  "--ring": "#5FA8FF",
  "--sidebar": "rgba(7,14,32,.62)",
  "--sidebar-border": "rgba(156,203,255,.16)",
  "--sidebar-accent": "rgba(95,168,255,.16)",
  "--sidebar-accent-foreground": "#fff",
  "--sidebar-foreground": "#E8EEF9",
};

/** The user's own switches (Settings > Appearance: graphics off, calm mode, no motion) stop the moving layers, as they do for the ambient edge. */
/** The three Max look switches in Settings > Appearance (device only): one attribute each on <html>, value "off" when switched off. */
export const MAX_LOOK_ATTR = { light: "data-axmx-light", glow: "data-axmx-glow", tiles: "data-axmx-tiles", rail: "data-axmx-rail" } as const;

export const MAX_SKIN_OFF_SWITCHES = [`html[data-ax-fx="off"]`, `html[data-ax-calm]`, `html[data-ax-motion="none"]`, `html[data-ax-motion="reduced"]`] as const;

const SCOPE = `body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"]`;
/** The top bar of the app shell (AppShell marks its header with this attribute). */
export const MAX_TOPLINE_ATTR = "data-ax-topbar";
const TOPLINE = `[${MAX_TOPLINE_ATTR}]`;

/**
 * The whole stylesheet of the Max look. It holds ONLY: the token block under the Max scope, the page ground
 * (the --background token already paints the shell), the running light along the top, the drifting aurora and the amber rim (moving parts stop with the user's own motion switches), and the icon tile rule. Nothing else (no widget selector, no content).
 */
export function maxSkinCss(): string {
  const tokens = Object.entries(MAX_SKIN_TOKENS)
    .map(([k, v]) => `${k}:${v}`)
    .join(";");
  return [
    `${SCOPE}{${tokens}}`,
    // HIS WORD 23 Dec 2026 04:06: the ORIGINAL approved demo v4 (AWAM-MAX-MAILBOX-DEMO-V4-APPROVED-PRESERVE-23DEC) in code: its ground, vignette and lights exactly.
    `html:has(${SCOPE}){background:radial-gradient(70% 50% at 50% 50%,transparent 55%,rgba(2,4,10,.55) 100%),radial-gradient(120% 90% at 50% -10%,#0A1530 0%,#060B19 46%,#03060F 100%);background-attachment:fixed}`,
    // Amber only as a thin warm rim on the very bottom edge of the screen, with its own slow light (never over a word).
    `html:has(${SCOPE})::after{content:"";position:fixed;left:0;right:0;bottom:0;height:2px;z-index:3;pointer-events:none;background:linear-gradient(90deg,transparent,#FFE2B5 50%,transparent) 0 0/22% 100% no-repeat,linear-gradient(90deg,transparent 4%,rgba(255,170,70,0) 10%,rgba(255,170,70,.75) 50%,rgba(255,170,70,0) 90%,transparent 96%);box-shadow:0 -6px 18px rgba(255,170,70,.18);animation:axmx-run 9s linear infinite}`,
    // The approved cinematic demo (AWAM-MAX-CINEMATIC-DEMO-10DEC): a running light along the top, a slowly drifting sapphire aurora and a thin amber rim at the bottom.
    // CSS only (GPU transform / background-position), pointer-events none, under the content layer of the ambient edge, Max scope only.
    // HIS WORD 10 Dec 20:00: the running light travels ON the line the header already has (the bottom border of the top bar), not along the screen edge.
    // his 23 Dec 04:24 word: the app shell no longer paints a solid colour over the v4 ground and aurora
    `${SCOPE} [data-ax-shell]{background:transparent}`,
    // dialogs stay solid so nothing shows through them
    `${SCOPE} [role="dialog"],${SCOPE} [role="alertdialog"]{background-color:#0A1730}`,
    // his 23 Dec 04:36 word: the top bar wears the founder Dual-OS Command Bridge colours (founder-web ui.css .tp and the
    // body spotlight #1a2748, cinema.css aurora #2c4f93 / #4a3a9a): a pattern only, nothing imported
    // his 23 Dec 04:44 word: EXACTLY the founder Dual-OS connection box (founder-web dx.css .dx-card + its ::before spotlight), no violet
    `${SCOPE} ${TOPLINE}{position:relative;background:radial-gradient(420px circle at 50% -20%,rgba(107,155,242,.16),transparent 60%),linear-gradient(180deg,rgba(255,255,255,.058),rgba(255,255,255,.018) 58%),rgba(18,20,27,.55);border-bottom:1px solid rgba(255,255,255,.085);box-shadow:0 1px 0 rgba(255,255,255,.06) inset;backdrop-filter:blur(18px) saturate(140%);-webkit-backdrop-filter:blur(18px) saturate(140%)}`,
    `${SCOPE} ${TOPLINE}::after{content:"";position:absolute;left:0;right:0;bottom:-1px;height:2px;z-index:3;pointer-events:none;background:linear-gradient(90deg,transparent,#9CCBFF 50%,transparent) 0 0/36% 100% no-repeat,linear-gradient(90deg,rgba(95,168,255,.38),rgba(255,170,70,.34) 50%,rgba(95,168,255,.38));filter:drop-shadow(0 0 6px rgba(156,203,255,.55));animation:axmx-run 5s linear infinite}`,
    // HIS WORD 23 Dec 2026 02:5x (photo): the bottom colours hurt the eyes. Hub pattern (DeskShell .dsk-glow): the ambient light lies BEHIND
    // the content (z-index -1, no blend over text), the amber is only a soft corner at the bottom right, the violet is quiet; colours unchanged.
    `${SCOPE}{background:transparent}`,
    `${SCOPE}::after{content:"";position:fixed;inset:-30%;z-index:-1;pointer-events:none;opacity:1;background:radial-gradient(42% 42% at 18% 22%,rgba(95,168,255,.55),transparent 70%),radial-gradient(34% 34% at 82% 12%,rgba(156,203,255,.30),transparent 70%),radial-gradient(44% 40% at 62% 78%,rgba(109,91,208,.18),transparent 70%),radial-gradient(30% 26% at 8% 88%,rgba(47,111,208,.45),transparent 70%);filter:saturate(1.05);will-change:transform;animation:axmx-drift 22s ease-in-out infinite alternate}`,
    // his 23 Dec 05:02 word (demo AWAM-MAX-CLOCK-RAIL-VIOLET approved): the violet above is soft (.18), and the sidebar edge carries its light
    ...maxRailCss(),
    `${SCOPE} .ax-fx-blob{opacity:.14}`,
    `${SCOPE} .ax-fx-edge{opacity:.32}`,
    `@keyframes axmx-run{from{background-position:-56% 0,0 0}to{background-position:156% 0,0 0}}`,
    `@keyframes axmx-drift{from{transform:translate3d(-3%,-2%,0) scale(1)}to{transform:translate3d(3%,2%,0) scale(1.08)}}`,
    `@media (prefers-reduced-motion:reduce){${SCOPE} ${TOPLINE}::after,${SCOPE}::after,html:has(${SCOPE})::after{animation:none}}`,
    ...MAX_SKIN_OFF_SWITCHES.map((s) => `html:has(${SCOPE})${s.slice(4)}::after{animation:none}`),
    ...MAX_SKIN_OFF_SWITCHES.map((s) => `${s} ${SCOPE}::after{display:none}`),
    ...MAX_SKIN_OFF_SWITCHES.map((s) => `${s} ${SCOPE} ${TOPLINE}::after{animation:none}`),
    // Settings > Appearance > Business Max look: his own switches (device only), one attribute each on <html>.
    `html[${MAX_LOOK_ATTR.light}="off"] ${SCOPE} ${TOPLINE}::after{animation:none;background:linear-gradient(90deg,rgba(95,168,255,.38),rgba(255,170,70,.34) 50%,rgba(95,168,255,.38))}`,
    `html[${MAX_LOOK_ATTR.glow}="off"] ${SCOPE}::after{display:none}`,
    `html[${MAX_LOOK_ATTR.tiles}="off"] ${SCOPE} .axmx-tile{background:none;box-shadow:none;color:inherit}`,
    `${SCOPE} .axmx-tile{width:24px;height:24px;border-radius:7px;display:inline-grid;place-items:center;flex:none;background:linear-gradient(145deg,var(--c1),var(--c2));color:#fff;box-shadow:0 4px 10px -4px rgba(0,0,0,.6)}`,
    `${SCOPE} .axmx-tile svg{width:17px;height:17px;stroke-width:1.7}`,
    `${SCOPE} .axmx-tile-lg{width:32px;height:32px;border-radius:9px}`,
    `${SCOPE} .axmx-tile-lg svg{width:20px;height:20px}`,
    // HIS WORD 23 Dec 2026 01:46: the Max compose window takes the clean look of the founder compose (pattern only, nothing imported):
    // one solid panel, From/To/Subject as single rows with the label on the left and a borderless field, the message area without a box,
    // a solid footer with the blue Send button. Every compose feature stays exactly as it is; only the look changes.
    ...maxComposeCss(),
    // HIS WORD 23 Dec 2026 08:04: option B of the approved demo AWAM-MAX-NEW-EMAIL-PLACE-DEMO-23DEC: New email sits in the
    // top bar, left of the search, always in view; the phone keeps the round button of the mailbox.
    `${SCOPE} [data-ax-max-new]{position:relative;isolation:isolate;align-items:center;gap:8px;flex:none;min-height:40px;padding:0 16px;border:0;border-radius:12px;font:inherit;font-weight:600;font-size:13.5px;color:#fff;cursor:pointer;background:linear-gradient(180deg,#4b8fe8,#2F6FD0);box-shadow:0 8px 22px rgba(47,111,208,.42),inset 0 1px 0 rgba(255,255,255,.3)}`,
    `body[data-axplan="business_max"][data-ax-new-over-rail] [data-ax-max-new]{display:none!important}`,
    `${SCOPE} [data-ax-max-new]:hover{filter:brightness(1.08)}`,
    `${SCOPE} [data-ax-max-new]:focus-visible{outline:2px solid #9CCBFF;outline-offset:2px}`,
    // HIS WORD 23 Dec 2026 22:41: the approved demo v4 (AWAM-MAX-WORKSPACE-OVERHAUL-DEMO-V4-23DEC.html) in real code
    ...maxFrameCss(),
  ].join("\n");
}

/**
 * Business Max workspace overhaul, approved demo v4 (his 23 Dec 2026 22:41 word). Max's OWN text, never the Hub's:
 * text #E8EEF9, quiet text #A9BAD6, links #5FA8FF, the folder name in Ice caps #9CCBFF with the A logo side lines
 * (the same rule as the mailbox title), labels in normal letters, the Steel to Silver line under the open tab.
 * Only inside [data-ax-max-page] (a sidebar folder on Business Max); the mailbox keeps its own approved look.
 */
export const MAX_FRAME_TEXT = { fg: "#E8EEF9", quiet: "#A9BAD6", ice: "#9CCBFF", link: "#5FA8FF" } as const;
export function maxFrameCss(): string[] {
  const P = `${SCOPE} [data-ax-max-page]`;
  const T = MAX_FRAME_TEXT;
  return [
    // ONE line (his 22:48 word): name, path, purpose; the purpose takes the rest of the line and ends in "..." on a computer, wraps on a phone
    `${P} [data-ax-max-title]{display:flex;align-items:center;gap:10px;margin:0;font:600 15px/1.3 Montserrat,Inter,system-ui,sans-serif;letter-spacing:.3em;text-transform:uppercase;color:${T.ice};white-space:nowrap}`,
    `${P} [data-ax-max-title]::before,${P} [data-ax-max-title]::after{content:"";flex:none;width:22px;height:4px;background:linear-gradient(#E6EBF1,#E6EBF1) top/100% 1px no-repeat,linear-gradient(#3A5F9A,#3A5F9A) bottom/100% 1px no-repeat}`,
    `${P} [data-ax-max-title]::before{-webkit-mask:linear-gradient(90deg,transparent,#000);mask:linear-gradient(90deg,transparent,#000)}`,
    `${P} [data-ax-max-title]::after{margin-left:-.3em;-webkit-mask:linear-gradient(90deg,#000,transparent);mask:linear-gradient(90deg,#000,transparent)}`,
    // sidebar with room (his 23:22 word "SIDE BAR KI CHAURAI THORI", the founder sidebar as the pattern: about 262 px, 38 to 42 px rows,
    // 12 px between icon and word, 14 px words); collapsed stays narrow
    `${SCOPE} [data-ax-rail][data-collapsed="false"]{width:16.25rem!important}`,
    `${SCOPE} [data-ax-rail-scroll]{gap:4px;padding:14px 12px}`,
    `${SCOPE} [data-ax-rail][data-collapsed="false"] [data-ax-rail-scroll] > a{gap:12px;min-height:42px;font-size:14px;letter-spacing:.005em}`,
    // each word written once (his 22:54 word): a label or heading that only repeats the folder name or the open tab is hidden
    `${P} [data-ax-max-dup]{display:none!important}`,
    // the page's own one-line description under a repeated heading says what the frame already says, so it goes too
    `${P} [data-ax-max-dup] + p[class~="ax-caption"]{display:none!important}`,
    `${P} [data-ax-max-why]{margin:0;flex:1 1 18rem;min-width:0;font-size:13.5px;line-height:1.45;color:${T.fg};padding-left:14px;border-left:1px solid rgba(156,203,255,.22);@media (min-width:768px){white-space:nowrap;overflow:hidden;text-overflow:ellipsis}@media (max-width:767px){flex-basis:100%;padding-left:0;border-left:0}}`,
    // the folder's own small labels: normal letters, quiet text (the Hub's spaced capitals are not Max's)
    `${P} [class~="ax-eyebrow"]{text-transform:none;letter-spacing:0;font-size:13px;font-weight:500;color:${T.quiet}}`,
    // the folder's own section label repeats the path line above it, so it is not drawn twice
    `${P} > div:not([data-ax-max-frame]) > header > [class~="ax-eyebrow"]:first-child{display:none}`,
    `${P} > div:not([data-ax-max-frame]) > header > nav{margin-top:12px}`,
    // his 22:46 photo: the tab row grew its own small scroll bar; the row never scrolls up and down and the line stays inside it
    `${P} header nav{overflow-y:hidden;scrollbar-width:none}`,
    `${P} header nav::-webkit-scrollbar{display:none}`,
    // tabs: the Steel to Silver line under the open tab (same as the mailbox categories)
    `${P} header nav a{position:relative;font-weight:500;color:${T.quiet}}`,
    `${P} header nav a[class~="border-foreground"]{border-bottom-color:transparent;color:#fff;font-weight:600}`,
    `${P} header nav a[class~="border-foreground"]::after{content:"";position:absolute;left:12px;right:12px;bottom:0;height:3px;border-radius:3px;pointer-events:none;background:linear-gradient(90deg,#1E3557 0%,#3A5F9A 35%,#C3CCD8 75%,#F5F8FB 100%);box-shadow:0 0 8px rgba(195,204,216,.35)}`,
    `${P} h2,${P} h3{color:${T.fg}}`,
    `${P} a[href]:not([class*="rounded"]):not(header nav a){color:${T.link}}`,
  ];
}

/**
 * The light on the sidebar edge and the pulse of the dashboard clock dot, Business Max colours (approved demo, his 23 Dec 2026 05:02 word).
 * Max's own values and names (--axmx*, axmx-*); it stops with Reduce motion, the Settings motion switches and its own switch.
 */
export const MAX_CLOCK = { ice: "#9CCBFF", sky: "#5FA8FF", core: "#2F6FD0", amber: "#FFAA46" } as const;
export const MAX_CLOCK_FONT_URL = "https://fonts.googleapis.com/css2?family=Space+Grotesk:wght@600&display=swap";
export function maxRailCss(): string[] {
  const rail = `${SCOPE} [data-ax-rail]`;
  return [
    `@property --axmx1{syntax:'<color>';inherits:true;initial-value:#E6F1FF}`,
    `@property --axmx2{syntax:'<color>';inherits:true;initial-value:#5FA8FF}`,
    `@property --axmxg{syntax:'<color>';inherits:true;initial-value:rgba(95,168,255,.32)}`,
    `@keyframes axmx-rail{0%{background-position:0 0,0 0;--axmx1:#E6F1FF;--axmx2:#9CCBFF;--axmxg:rgba(156,203,255,.30)}35%{--axmx1:#CFE4FF;--axmx2:#5FA8FF;--axmxg:rgba(95,168,255,.34)}65%{--axmx1:#BFD8FF;--axmx2:#2F6FD0;--axmxg:rgba(47,111,208,.34)}100%{background-position:0 100%,0 0;--axmx1:#FFE2BF;--axmx2:#FFAA46;--axmxg:rgba(255,170,70,.30)}}`,
    `${rail}{position:relative;isolation:isolate}`,
    `${rail}::after{content:"";position:absolute;right:0;top:0;bottom:0;width:2px;z-index:2;pointer-events:none;opacity:.62;background:linear-gradient(180deg,transparent,#F4F9FF 30%,var(--axmx1) 45%,var(--axmx2) 70%,transparent) 0 0/100% 26% no-repeat,linear-gradient(180deg,transparent 0%,#16336B 18%,var(--axmx2) 50%,#16336B 82%,transparent 100%);box-shadow:0 0 8px var(--axmxg),0 0 2px var(--axmx2);animation:axmx-rail 4s ease-in-out infinite alternate}`,
    `${SCOPE} [data-ax-clock-dot]{animation:axmx-pulse 2s ease-out infinite}`,
    `@keyframes axmx-pulse{0%{box-shadow:0 0 0 0 rgba(95,168,255,.4)}70%{box-shadow:0 0 0 5px rgba(95,168,255,0)}100%{box-shadow:0 0 0 0 rgba(95,168,255,0)}}`,
    `@media (prefers-reduced-motion:reduce){${rail}::after,${SCOPE} [data-ax-clock-dot]{animation:none}}`,
    ...MAX_SKIN_OFF_SWITCHES.map((s) => `${s} ${rail}::after,${s} ${SCOPE} [data-ax-clock-dot]{animation:none}`),
    `html[${MAX_LOOK_ATTR.rail}="off"] ${rail}::after{display:none}`,
  ];
}

/** The Business Max compose window, clean rows like the founder compose (pattern only). Attribute selectors only, Max scope only. */
export const MAX_COMPOSE = '[data-ax-compose="overlay"]';
export function maxComposeCss(): string[] {
  const C = `${SCOPE} ${MAX_COMPOSE}`;
  const line = "rgba(143,184,255,.13)";
  return [
    `${C}{background:#0B1630;border-color:rgba(143,184,255,.24);box-shadow:0 30px 90px rgba(0,0,0,.6),0 0 0 3px rgba(95,168,255,.07)}`,
    `${C} > header{position:sticky;top:0;z-index:20;background:#0B1630;padding:12px 14px 12px 18px;border-bottom-color:${line}}`,
    `${C} form{padding:0;gap:0;background:#0B1630}`,
    `${C} form > div{gap:0}`,
    `${C} [data-ax-meta]{padding:10px 18px;border-bottom:1px solid ${line}}`,
    `${C} [data-ax-field]{flex-direction:row;align-items:center;gap:8px;min-height:48px;padding:0 18px;border-bottom:1px solid ${line};transition:background .15s}`,
    `${C} [data-ax-field]:focus-within{background:rgba(95,168,255,.06)}`,
    `${C} [data-ax-field] > label{width:64px;flex:none;margin:0;font-size:13px;font-weight:600;color:#9FB3D6}`,
    `${C} [data-ax-field]:focus-within > label{color:#8FB8FF}`,
    `${C} [data-ax-field] > div{flex:1;min-width:0;align-items:center}`,
    `${C} [data-ax-field] input{flex:1;min-width:0;height:46px;border-color:transparent;background:transparent;box-shadow:none;padding-left:0;font-size:15px;color:#E8EEF9}`,
    `${C} [data-ax-field] input:focus,${C} [data-ax-field] input:focus-visible{outline:none;box-shadow:none;border-color:transparent}`,
    `${C} [data-ax-ccbtn]{align-self:center;margin-left:auto;flex:none;color:#8FB8FF}`,
    `${C} [data-ax-cc]{gap:0;grid-template-columns:1fr}`,
    `${C} form > div > :not([data-ax-field]):not([data-ax-cc]):not([data-ax-meta]):not([data-ax-sendbar]){margin-left:18px;margin-right:18px}`,
    `${C} form > div > :not([data-ax-field]):not([data-ax-cc]):not([data-ax-meta]):not([data-ax-sendbar]):not([data-ax-body]){margin-top:10px}`,
    `${C} [data-ax-body]{margin-top:4px}`,
    `${C} [data-ax-body] textarea{min-height:220px;border-color:transparent;background:transparent;box-shadow:none;font-size:15px;line-height:1.65;resize:vertical}`,
    `${C} [data-ax-body] textarea:focus,${C} [data-ax-body] textarea:focus-visible{outline:none;box-shadow:none;border-color:transparent}`,
    `${C} [data-ax-hint]{margin-top:8px;margin-bottom:8px}`,
    `${C} [data-ax-sendbar]{margin:0;padding:10px 18px calc(12px + env(safe-area-inset-bottom,0px));background:#0B1630;border-top-color:${line};backdrop-filter:none}`,
    // HIS WORD 23 Dec 2026 01:53: on Business Max the compose opens as its own window in the middle of the screen, like the founder compose
    // (tablet and computer; the phone keeps the full screen). The page behind is dimmed, the window has the blue glowing edge.
    // Minimised it goes back to the small bar at the bottom right.
    `@media (min-width:640px){${C}:not([data-ax-min="1"]):not([data-ax-window]){top:0;bottom:0;left:0;right:0;margin:auto;width:min(780px,calc(100vw - 48px));height:max-content;max-height:min(88dvh,880px);border:1.5px solid #4D8FE0;border-radius:18px;box-shadow:0 0 0 100vmax rgba(2,6,16,.62),0 0 0 4px rgba(95,168,255,.12),0 0 30px rgba(95,168,255,.28),0 30px 90px rgba(0,0,0,.6)}}`,
    `@media (min-width:640px){${C}[data-ax-min="1"]{border:1.5px solid #4D8FE0;border-radius:14px}}`,
    // HIS WORD 23 Dec 2026 01:57: the Max compose window can be dragged, resized from its edges, minimised and maximised
    // (inspired by the founder compose, written for the awam; nothing imported). The window keeps its place and size.
    `${SCOPE} [data-ax-mcwrap]{position:fixed;inset:0;z-index:50;pointer-events:none}`,
    `${SCOPE} [data-ax-mcwrap][data-mode="large"]{background:rgba(2,6,16,.55);pointer-events:auto}`,
    `${C}[data-ax-window]{position:fixed;pointer-events:auto;overflow:hidden;border:1.5px solid #4D8FE0;border-radius:18px;box-shadow:0 0 0 4px rgba(95,168,255,.12),0 0 30px rgba(95,168,255,.28),0 30px 90px rgba(0,0,0,.6)}`,
    `${C}[data-ax-window][data-mode="large"]{inset:16px}`,
    `${C}[data-ax-window][data-mode="min"]{right:16px;bottom:16px;width:340px;border-radius:14px}`,
    `${C}[data-ax-window] [data-ax-titlebar]{display:flex;align-items:center;gap:8px;padding:12px 12px 12px 18px;border-bottom:1px solid ${line};cursor:move;user-select:none;touch-action:none}`,
    `${C}[data-ax-window][data-mode="large"] [data-ax-titlebar],${C}[data-ax-window][data-mode="min"] [data-ax-titlebar]{cursor:default}`,
    `${C}[data-ax-window] [data-ax-titlebar] h2{font-size:15px;font-weight:700;color:#E8EEF9;margin:0}`,
    `${C}[data-ax-window] [data-ax-winbtns]{margin-left:auto;display:flex;gap:4px}`,
    `${C}[data-ax-window] [data-ax-winbtns] button{display:grid;place-items:center;width:40px;height:40px;border-radius:10px;color:#C9D6EE}`,
    `${C}[data-ax-window] [data-ax-winbtns] button:hover{background:rgba(143,184,255,.12);color:#fff}`,
    // HIS WORD 23 Dec 2026 05:17 (photo: the resize arrow sat on the scroll bar): the scrolling body is inset from the right and
    // bottom grips, so the scroll bar and the resize edge never share a pixel
    // his 23 Dec 11:38 photo: the right resize arrow still sat beside the scroll bar; the body ends 20px from the edge and the
    // right grip is 6px, so a clear 14px gap lies between the scroll bar and the resize edge
    `${C}[data-ax-window] [data-ax-winbody]{flex:1;min-height:0;overflow-y:auto;margin:0 20px 12px 0;scrollbar-width:thin;scrollbar-color:rgba(143,184,255,.45) transparent}`,
    `${C}[data-ax-window] [data-ax-rz]{position:absolute;z-index:30;touch-action:none}`,
    `${C}[data-ax-window] [data-ax-rz="e"]{top:12px;bottom:12px;right:0;width:6px;cursor:ew-resize}`,
    `${C}[data-ax-window] [data-ax-rz="w"]{top:12px;bottom:12px;left:0;width:8px;cursor:ew-resize}`,
    `${C}[data-ax-window] [data-ax-rz="s"]{left:12px;right:12px;bottom:0;height:8px;cursor:ns-resize}`,
    `${C}[data-ax-window] [data-ax-rz="se"]{right:0;bottom:0;width:12px;height:12px;cursor:nwse-resize}`,
    `${C}[data-ax-window] [data-ax-rz="sw"]{left:0;bottom:0;width:12px;height:12px;cursor:nesw-resize}`,
    `${C}[data-ax-window]:not([data-mode="normal"]) [data-ax-rz]{display:none}`,
    `@media (max-width:639px){${C}[data-ax-window]{inset:0!important;width:auto!important;height:auto!important;border-radius:0;border:0}}`,
    `@media (max-width:639px){${C}[data-ax-window] [data-ax-rz]{display:none}}`,
    `@media (max-width:639px){${C}[data-ax-window] [data-ax-winbody]{margin:0}}`,
    `${C} [data-ax-from] b{font-size:14px;font-weight:600;color:#E8EEF9}`,
    `${C} [data-ax-modes],${C} [data-ax-sigs],${C} [data-ax-ask]{padding:10px 0 4px}`,
    `${C} [data-ax-chip]{min-height:40px;padding:0 16px;border-radius:12px;font-size:13px;font-weight:600;color:#C9D6EE;background:rgba(143,184,255,.10);border:1px solid rgba(143,184,255,.22)}`,
    `${C} [data-ax-chip]:hover{background:rgba(143,184,255,.18);color:#fff}`,
    `${C} [data-ax-chip][aria-expanded="true"]{border-color:#5FA8FF;color:#fff}`,
    `${C} [data-ax-richbar]{display:flex;flex-wrap:wrap;gap:2px;padding:8px 0;border-bottom:1px solid ${line}}`,
    `${C} [data-ax-richbar] button{display:grid;place-items:center;min-width:40px;height:40px;border-radius:10px;color:#C9D6EE}`,
    `${C} [data-ax-richbar] button:hover{background:rgba(143,184,255,.12);color:#fff}`,
    `${C} [data-ax-linkrow]{display:flex;flex-wrap:wrap;gap:8px;align-items:center;padding:8px 0}`,
    `${C} [data-ax-linkrow] input{flex:1 1 200px;min-width:0;height:40px;padding:0 12px;border-radius:10px;background:#0E1C3A;border:1px solid rgba(143,184,255,.3);color:#E8EEF9;font-size:14px}`,
    `${C} [data-ax-linkrow] button{min-height:40px;padding:0 14px;border-radius:10px;font-size:13px;font-weight:600;color:#C9D6EE;background:rgba(143,184,255,.12)}`,
    `${C} [data-ax-linkrow] p{flex-basis:100%;margin:0;font-size:12px;color:#FFB4A8}`,
    `${C} [data-ax-richbox]{min-height:220px;padding:12px 0;outline:none;font-size:15px;line-height:1.65;color:#E8EEF9;overflow-wrap:anywhere}`,
    `${C} [data-ax-richbox]:empty::before{content:attr(data-placeholder);color:#6E83A8;pointer-events:none}`,
    `${C} [data-ax-richbox] a{color:#8FB8FF;text-decoration:underline}`,
    `${C} [data-ax-richbox] blockquote{margin:6px 0;padding-left:12px;border-left:3px solid rgba(143,184,255,.4);color:#B8C6E0}`,
    `${C} [data-ax-richbox] ul{list-style:disc;padding-left:22px}`,
    `${C} [data-ax-richbox] ol{list-style:decimal;padding-left:22px}`,
    `${C} [data-ax-richbox] code{padding:1px 5px;border-radius:6px;background:rgba(143,184,255,.12);font-size:13px}`,
    // the "/" block menu and its blocks (his 23 Dec 2026 02:18 list)
    `${C} [data-ax-rich]{position:relative}`,
    `${C} [data-ax-richbox] h3{margin:8px 0 4px;font-size:17px;font-weight:700;color:#F2F6FD}`,
    `${C} [data-ax-richbox] hr{margin:12px 0;border:0;border-top:1px solid rgba(143,184,255,.3)}`,
    `${C} [data-ax-richbox] table{margin:8px 0;border-collapse:collapse;width:100%;max-width:520px;font-size:14px}`,
    `${C} [data-ax-richbox] th,${C} [data-ax-richbox] td{border:1px solid rgba(143,184,255,.25);padding:6px 10px;text-align:left;vertical-align:top;min-width:60px}`,
    `${C} [data-ax-richbox] th{background:rgba(143,184,255,.08);font-weight:600}`,
    `${C} [data-ax-slash]{position:absolute;left:0;bottom:calc(100% - 40px);z-index:45;width:min(300px,100%);max-height:300px;overflow:auto;margin:0;padding:6px;list-style:none;background:#0E1D3D;border:1px solid rgba(143,184,255,.3);border-radius:12px;box-shadow:0 18px 50px rgba(0,0,0,.55)}`,
    `${C} [data-ax-slash] button{display:flex;flex-direction:column;align-items:flex-start;gap:1px;width:100%;min-height:44px;padding:6px 10px;border-radius:8px;text-align:left;color:#C9D6EE}`,
    `${C} [data-ax-slash] button b{font-size:13px;color:#F2F6FD}`,
    `${C} [data-ax-slash] button span{font-size:12px;color:#8FA3C8}`,
    `${C} [data-ax-slash] [aria-selected="true"] button,${C} [data-ax-slash] button:hover{background:rgba(95,168,255,.18)}`,
    `${C} [data-ax-slashhint]{display:block;margin-top:4px;font-size:11px;color:#6E83A8}`,
    `${C} [data-ax-presets]{display:flex;flex-wrap:wrap;gap:8px;padding:10px 0}`,
    `${C} [data-ax-zone]{flex-basis:100%;font-size:12px;color:#8FA3C8}`,
    `${C} [data-ax-guard]{margin:0;padding:8px 12px;border-radius:10px;font-size:13px;line-height:1.45;color:#DCE6F7;background:rgba(143,184,255,.08);border:1px solid rgba(143,184,255,.18)}`,
    `${C} [data-ax-guard="warn"]{background:rgba(255,170,70,.10);border-color:rgba(255,170,70,.35);color:#FFD9A8}`,
    `${C} [data-ax-guard="danger"]{background:rgba(240,80,80,.12);border-color:rgba(240,80,80,.45);color:#FFC4C4}`,
    `${C} [data-ax-lockchips]{display:flex;flex-wrap:wrap;gap:6px;margin:0;padding:0;list-style:none}`,
    `${C} [data-ax-lockchip]{padding:4px 10px;border-radius:999px;font-size:12px;color:#C9D6EE;border:1px solid rgba(143,184,255,.22);overflow-wrap:anywhere}`,
    `${C} [data-ax-lockchip="yes"]{border-color:rgba(80,200,140,.5);color:#BDF2D6}`,
    `${C} [data-ax-lockchip="no"]{border-color:rgba(255,170,70,.45);color:#FFD9A8}`,
    `${C} [data-ax-footer]{padding:8px 12px;border-radius:10px;border:1px dashed rgba(143,184,255,.25)}`,
    `${C} [data-ax-footer] small{display:block;font-size:11px;color:#8FA3C8}`,
    `${C} [data-ax-footer] pre{margin:4px 0 0;white-space:pre-wrap;font:inherit;font-size:12px;color:#C9D6EE}`,
    `${C} [data-ax-preset]{display:flex;flex-direction:column;align-items:flex-start;gap:2px;min-height:52px;padding:8px 14px;border-radius:12px;background:rgba(143,184,255,.08);border:1px solid rgba(143,184,255,.2);color:#C9D6EE;text-align:left}`,
    `${C} [data-ax-preset] b{font-size:13px;color:#E8EEF9}`,
    `${C} [data-ax-preset] span{font-size:12px}`,
    `${C} [data-ax-preset][aria-pressed="true"]{border-color:#5FA8FF;background:rgba(95,168,255,.18)}`,
    `${C} [data-ax-preset] input{background:transparent;border:0;color:#C9D6EE;font-size:12px;color-scheme:dark}`,
    `${C} [data-ax-discard]{min-height:44px}`,
    // HIS WORD 23 Dec 2026 02:06: SHIMMER SEND. When the mail is accepted (and held for undo), a light runs across the card,
    // then the card flies up and fades out. No spinner. Stops with the system Reduce motion and his own Settings switches.
    `${C}[data-ax-window][data-ax-sent="1"]{animation:axmx-fly .5s cubic-bezier(.5,0,.75,0) .42s forwards;pointer-events:none}`,
    `${C}[data-ax-window][data-ax-sent="1"]::after{content:"";position:absolute;inset:0;z-index:40;pointer-events:none;background:linear-gradient(105deg,transparent 30%,rgba(143,184,255,.30) 46%,rgba(255,255,255,.55) 50%,rgba(143,184,255,.30) 54%,transparent 70%);background-size:250% 100%;animation:axmx-shine .55s ease-out forwards}`,
    `@keyframes axmx-shine{from{background-position:120% 0}to{background-position:-120% 0}}`,
    `@keyframes axmx-fly{to{transform:translateY(-36px) scale(.94);opacity:0}}`,
    `@media (prefers-reduced-motion:reduce){${C}[data-ax-window][data-ax-sent="1"],${C}[data-ax-window][data-ax-sent="1"]::after{animation:none}}`,
    `html[data-ax-motion="none"] ${C}[data-ax-window][data-ax-sent="1"],html[data-ax-motion="none"] ${C}[data-ax-window][data-ax-sent="1"]::after{animation:none}`,
    `${C} [data-ax-sendbar] button[type="submit"]{min-height:44px;padding:0 22px;border-radius:12px;font-weight:600;color:#04101e;background:linear-gradient(180deg,#5FA8FF,#2F6FD0);box-shadow:0 8px 24px rgba(47,111,208,.35)}`,
  ];
}

/** [from, to] gradient colours of one rail tile. */
export type TileColors = readonly [string, string];

/**
 * The approved tile colours, keyed by the label the rail shows. Dashboard has its own pair; the others are
 * the very colours of the launcher apps in max-dashboard-pure.ts (a test locks that they stay equal).
 */
export const RAIL_TILE_COLORS: Readonly<Record<string, TileColors>> = {
  Dashboard: ["#6C7BF2", "#4651C4"],
  Mail: ["#F0654D", "#C23B2A"],
  People: ["#27B28A", "#17806B"],
  Calendar: ["#E8A23A", "#BD7A12"],
  Work: ["#6C7BF2", "#4651C4"],
  CRM: ["#B35CE0", "#8036B0"],
  Org: ["#2FA6C9", "#1B7491"],
  Analytics: ["#5BBF5A", "#3B8D3A"],
  Domains: ["#2BB5B0", "#1B827E"],
  Safety: ["#E2557B", "#B02F55"],
  ANEXOChat: ["#7A68F0", "#5143C2"],
};

/** Colours for a rail label, or null when the label has no approved tile (then the plain icon stays). */
export function railTileColors(label: string): TileColors | null {
  return Object.prototype.hasOwnProperty.call(RAIL_TILE_COLORS, label) ? RAIL_TILE_COLORS[label]! : null;
}

/** Inline style that gives a tile its two gradient colours (custom properties, read by .axmx-tile). */
export function tileStyle(label: string): Record<string, string> | null {
  const c = railTileColors(label);
  return c ? { "--c1": c[0], "--c2": c[1] } : null;
}

/**
 * The greeting icon on Max (his 10 Dec 2026 word: a real line icon instead of the emoji). One icon and one colour
 * per part of the day, the same colours as the approved tiles. Other plans keep the original emoji.
 */
export type DayPartKey = "morning" | "afternoon" | "evening" | "night";
export const GREETING_ICONS: Readonly<Record<DayPartKey, { art: "sunrise" | "sun" | "cityscape-at-dusk" | "crescent-moon" }>> = {
  morning: { art: "sunrise" },
  afternoon: { art: "sun" },
  evening: { art: "cityscape-at-dusk" },
  night: { art: "crescent-moon" },
};
