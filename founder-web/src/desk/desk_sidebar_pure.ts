// HUB SIDEBAR = THE FOUNDER SIDEBAR LOOK + A LIGHT THAT CHANGES COLOUR (his 8 Dec 2026 word: demo column 2 is FINAL, wow factor, REAL CODES). Copy, never import: the founder cinema.css (read only) gave the values.
// Its own switch (Settings > Appearance > Sidebar light, default on), apart from every other animation setting. Hub palette only: navy, blues, platinum, violet. No green.
export const SIDEBAR_CSS = `
.dsk .dsk-nav[data-tile] > svg:first-child{box-sizing:content-box;width:16px;height:16px;flex:none;padding:4px;border-radius:7px;background:linear-gradient(145deg,var(--c1),var(--c2));color:#fff!important;box-shadow:0 4px 10px -4px rgba(0,0,0,.6)}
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
/* HOME PAGE ONLY (his 8 Dec 2026 19:24 + 19:28 word): the sidebar edge line CONTINUES along the top edge of the Dashboard, from the sidebar edge to the right edge of the page; never over the logo, never on another page. Same colours and timing as the sidebar line, drawn sideways; the same switch (Sidebar light) turns it off. */
@keyframes dskedgeX{0%{background-position:0 0,0 0;--sb1:#f5f8fb;--sb2:#9db8ea;--sbg:rgba(157,184,234,.65)}30%{--sb1:#8FB8FF;--sb2:#4a76c4;--sbg:rgba(143,184,255,.65)}55%{--sb1:#a78bfa;--sb2:#6d5bd0;--sbg:rgba(109,91,208,.7)}100%{background-position:100% 0,0 0;--sb1:#4a76c4;--sb2:#2c4f93;--sbg:rgba(44,79,147,.7)}}
.dsk .dsk-topedge{display:none}
/* HIS 8 Dec 2026 20:34 WORD: the Anexomail end (left, at the sidebar edge) is a NEEDLE point, long, like the right end which already fades to a point. The colours, the glow and the moving shimmer are the installed ones, untouched. The bar is drawn in ::before (clip-path point), the glow is a drop-shadow of the same size on the element. */
html:not([data-hub-sidelight="off"]) .dsk .dsk-topedge{display:block;position:fixed;top:0;left:0;right:0;height:4px;z-index:19;pointer-events:none;opacity:1;filter:drop-shadow(0 0 16px var(--sbg)) drop-shadow(0 0 4px var(--sb2));animation:dskedgeX 6s ease-in-out infinite alternate}
html:not([data-hub-sidelight="off"]) .dsk .dsk-topedge::before{content:"";position:absolute;inset:0;background:linear-gradient(90deg,transparent,var(--sb1) 35%,var(--sb2) 65%,transparent) 0 0/26% 100% no-repeat,linear-gradient(90deg,#4a76c4 0%,var(--sb2) 45%,#4a76c4 80%,transparent 100%);clip-path:polygon(0 50%,18% 0,100% 0,100% 100%,18% 100%);animation:dskedgeX 6s ease-in-out infinite alternate}
@media (min-width:820px){html:not([data-hub-sidelight="off"]) .dsk .dsk-topedge{left:230px}}
@media (prefers-reduced-motion:reduce){html .dsk .dsk-rail::after,html .dsk .dsk-topedge{animation:none}html .dsk .dsk-nav::after{animation:none!important}}
html[data-hub-reduce="on"] .dsk .dsk-rail::after,html[data-hub-reduce="on"] .dsk .dsk-topedge{animation:none}
html[data-hub-reduce="on"] .dsk .dsk-topedge::before{animation:none}
@media (prefers-reduced-motion:reduce){html .dsk .dsk-topedge::before{animation:none}}
`;
