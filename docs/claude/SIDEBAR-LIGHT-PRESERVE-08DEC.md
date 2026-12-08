# SIDEBAR COLOUR-CHANGING EDGE LIGHT = PRESERVED BY HIS WORD (8 Dec 2026, STANDING; his word: keep these codes for AnexoChat, I will give them to the awam side with the level, whenever I say, put it in front of me)

WHAT: the Hub sidebar look of the founder side (calm icons, active row gradient with glow, hover wash with one shimmer sweep) and the 2 px edge light on the right of the rail that CHANGES COLOUR while it travels: platinum at the top, sky blue, violet in the centre, deep blue at the bottom, and back (demo column 2, FINAL by his word). It is built from registered CSS colour properties (--sb1, --sb2, --sbg) animated together with the travel (6 s).

WHERE THE LIVE CODE IS: founder-web/src/desk/desk_sidebar_pure.ts (export SIDEBAR_CSS), switch row appearance.sidelight in desk_settings_pure.ts (default on), mounted in DeskShell.tsx. THE DEMO (all three looks, nothing deleted): docs/claude/anexomail-command-center/admin-desk/demo/SIDEBAR-FOUNDER-LOOK-DEMO-08DEC-v2-colour-light.html (column 2 = the final one; column 3 = the many-colour search-bar style, kept for later) and the earlier SIDEBAR-FOUNDER-LOOK-DEMO-08DEC.html plus its -v1-preserved copy.

HOW IT IS USED LATER: only on his word, for the AnexoChat sidebar and the awam level. COPY, NEVER IMPORT: Hub, founder and awam code are never mixed (Desk isolation law, founder and awam separation law); the class names .dsk, .dsk-rail, .dsk-nav and .dsk-grp are renamed to the AnexoChat ones when copied; the awam copy gets its OWN switch apart from every other animation setting (own-settings law), uses the Hub or awam palette only (no green) and stops under the operating system reduced-motion setting. A screen change in AnexoChat still needs his demo first (UI law).

THE CODE, AS IT IS TODAY (copy of desk_sidebar_pure.ts):

```ts
// HUB SIDEBAR = THE FOUNDER SIDEBAR LOOK + A LIGHT THAT CHANGES COLOUR (his 8 Dec 2026 word: demo column 2 is FINAL, wow factor, REAL CODES). Copy, never import: the founder cinema.css (read only) gave the values.
// Its own switch (Settings > Appearance > Sidebar light, default on), apart from every other animation setting. Hub palette only: navy, blues, platinum, violet. No green.
export const SIDEBAR_CSS = `
@property --sb1{syntax:'<color>';inherits:true;initial-value:#f5f8fb}
@property --sb2{syntax:'<color>';inherits:true;initial-value:#9db8ea}
@property --sbg{syntax:'<color>';inherits:true;initial-value:rgba(157,184,234,.65)}
@keyframes dskedge{0%{background-position:0 0,0 0;--sb1:#f5f8fb;--sb2:#9db8ea;--sbg:rgba(157,184,234,.65)}30%{--sb1:#8FB8FF;--sb2:#4a76c4;--sbg:rgba(143,184,255,.65)}55%{--sb1:#a78bfa;--sb2:#6d5bd0;--sbg:rgba(109,91,208,.7)}100%{background-position:0 100%,0 0;--sb1:#4a76c4;--sb2:#2c4f93;--sbg:rgba(44,79,147,.7)}}
@keyframes dsksweep{to{transform:translateX(320%)}}
@media (min-width:820px){
.dsk .dsk-nav{overflow:hidden;isolation:isolate;color:#6f86a8}.dsk .dsk-nav svg{color:#5d7599}
.dsk .dsk-grp{background-image:linear-gradient(90deg,#8ea3c4,#5d7599);-webkit-background-clip:text;background-clip:text;color:transparent}
.dsk .dsk-nav[aria-current=page]{color:#eef3fb;background:linear-gradient(90deg,#1b3157,#14264a);box-shadow:inset 0 0 0 1px rgba(120,160,230,.25),0 0 14px rgba(74,118,196,.35)}
.dsk .dsk-nav[aria-current=page] svg{color:#eef3fb;filter:drop-shadow(0 0 5px rgba(160,190,245,.9))}
.dsk .dsk-nav[aria-disabled=true]:hover{background:transparent}
.dsk .dsk-nav::before{content:"";position:absolute;inset:0;z-index:-1;opacity:0;background:linear-gradient(90deg,rgba(44,76,121,.55),rgba(20,38,74,.25) 70%,transparent);transition:opacity .3s}
.dsk .dsk-nav::after{content:"";position:absolute;top:0;bottom:0;left:0;width:40%;z-index:-1;opacity:0;background:linear-gradient(100deg,transparent,rgba(238,243,251,.2),transparent);transform:translateX(-120%)}
.dsk .dsk-nav:not([aria-disabled=true]):not([aria-current=page]):hover,.dsk .dsk-nav:not([aria-disabled=true]):not([aria-current=page]):focus-visible{color:#eef3fb;background:transparent;box-shadow:inset 0 0 0 1px rgba(120,160,230,.25)}
.dsk .dsk-nav:not([aria-disabled=true]):not([aria-current=page]):hover::before,.dsk .dsk-nav:not([aria-disabled=true]):not([aria-current=page]):focus-visible::before{opacity:1}
.dsk .dsk-nav:not([aria-disabled=true]):not([aria-current=page]):hover svg,.dsk .dsk-nav:not([aria-disabled=true]):not([aria-current=page]):focus-visible svg{color:#cfe0ff;filter:drop-shadow(0 0 5px rgba(160,190,245,.8))}
html:not([data-hub-sidelight="off"]) .dsk .dsk-nav:not([aria-disabled=true]):not([aria-current=page]):hover::after,html:not([data-hub-sidelight="off"]) .dsk .dsk-nav:not([aria-disabled=true]):not([aria-current=page]):focus-visible::after{opacity:1;animation:dsksweep 1.1s ease-out 1}
html:not([data-hub-sidelight="off"]) .dsk .dsk-rail::after{content:"";position:absolute;right:0;top:0;bottom:0;width:2px;pointer-events:none;opacity:.95;background:linear-gradient(180deg,transparent,var(--sb1) 35%,var(--sb2) 65%,transparent) 0 0/100% 26% no-repeat,linear-gradient(180deg,transparent 0%,#2c4c79 20%,var(--sb2) 50%,#2c4c79 80%,transparent 100%);box-shadow:0 0 12px var(--sbg);animation:dskedge 6s ease-in-out infinite alternate}
}
@media (prefers-reduced-motion:reduce){html .dsk .dsk-rail::after{animation:none}html .dsk .dsk-nav::after{animation:none!important}}
html[data-hub-reduce="on"] .dsk .dsk-rail::after{animation:none}
`;
```
