/**
 * Business Max mailbox look = approved demo v3 (his 23 Dec 2026 00:05 word "DEMO V3 APPROVED HAI"; 00:55 "UI TOH DEMO WALA HOGA").
 * The demo's own CSS (the approved demo v3 file of 23 Dec 2026), word for word in its
 * values (colours, sizes, radii, glow, tiles, tabs, chips, store card, rows), scoped under .mxv3 so it never reaches another package or another page.
 * Animations stop with the system Reduce motion setting and with his own Settings switches (graphics off, calm, no motion).
 */
export const MAX_MAILBOX_CSS = `
.mxv3{--bg:#060B19;--fg:#E8EEF9;--dim:#A9BAD6;--faint:#7286A8;--card:rgba(10,23,48,.78);--pop:#0A1730;--sec:#0F2347;--line:rgba(156,203,255,.18);--line2:rgba(156,203,255,.3);
  --pri:#2F6FD0;--pri2:#5FA8FF;--pri3:#9CCBFF;--amber:#FFAA46;--ok:#4FD1A1;--warn:#F2B45A;--bad:#F07A7A;--r:16px;
  position:relative;flex:1 1 auto;min-width:0;min-height:0;display:grid;grid-template-columns:240px minmax(300px,400px) minmax(0,1fr);grid-template-rows:minmax(0,1fr);gap:12px;padding:12px;color:var(--fg);
  font:14px/1.5 Inter,system-ui,-apple-system,"Segoe UI",sans-serif;-webkit-font-smoothing:antialiased;isolation:isolate;overflow:hidden}
/* His 23 Dec 2026 05:31 word (founder mailbox pattern, read only: mailbox.css .mbx-body min-height): on tablet and computer the
   mailbox is never squeezed into one screen height; it is at least 920 px tall and the page scrolls with the scroll bar on the side. */
@media (min-width:761px){.mxv3{min-height:920px}}
/* His 23 Dec 2026 06:05 word: the folder list has its OWN scroll bar (its features scroll inside it) and the page scroll bar stays for
   the inbox side. The rail sticks below the top bar at one screen height; overflow:clip (not hidden) keeps the aurora clipped without
   making the mailbox a scroll box, so the sticky rail follows the page scroll. */
@media (min-width:761px){
  .mxv3{overflow:clip}
  .mxv3 .mxv3-rail{position:sticky;top:12px;align-self:start;max-height:calc(100dvh - 100px);overflow-y:auto;overscroll-behavior:contain;scrollbar-width:thin;scrollbar-color:rgba(95,168,255,.55) transparent}
  .mxv3 .mxv3-rail::-webkit-scrollbar{width:8px}
  .mxv3 .mxv3-rail::-webkit-scrollbar-thumb{background:rgba(95,168,255,.5);border-radius:8px}
  .mxv3 .mxv3-rail::-webkit-scrollbar-track{background:transparent}
}
.mxv3::before{content:"";position:absolute;inset:-30%;z-index:-1;pointer-events:none;mix-blend-mode:screen;background:radial-gradient(40% 40% at 20% 25%,rgba(95,168,255,.26),transparent),radial-gradient(35% 35% at 80% 15%,rgba(156,203,255,.16),transparent),radial-gradient(50% 30% at 50% 100%,rgba(255,170,70,.10),transparent);animation:mxv3drift 22s ease-in-out infinite alternate}
@keyframes mxv3drift{from{transform:translate3d(-3%,-2%,0)}to{transform:translate3d(3%,2%,0) scale(1.08)}}
@keyframes mxv3spin{to{--mxv3a:360deg}}
@keyframes mxv3rot{to{transform:rotate(360deg)}}
@property --mxv3a{syntax:"<angle>";initial-value:0deg;inherits:false}
@media (prefers-reduced-motion:reduce){.mxv3 *,.mxv3::before,.mxv3 *::before,.mxv3 *::after{animation:none!important;transition:none!important}}
html[data-ax-graphics="off"] .mxv3::before,html[data-ax-motion="none"] .mxv3::before,html[data-ax-calm="on"] .mxv3::before{animation:none}
html[data-ax-motion="none"] .mxv3 .mxv3-new::before,html[data-ax-graphics="off"] .mxv3 .mxv3-new::before{animation:none}
@layer base{:where(.mxv3) button,:where(.mxv3) input{font:inherit;color:inherit}:where(.mxv3) button{cursor:pointer}}
.mxv3 :focus-visible{outline:2px solid var(--pri2);outline-offset:2px;border-radius:10px}
.mxv3 .mxv3-pane{border:1px solid var(--line);border-radius:var(--r);background:var(--card);backdrop-filter:blur(18px) saturate(1.2);min-width:0;min-height:0}
.mxv3 .mxv3-rail{display:flex;flex-direction:column;gap:2px;padding:10px;background:rgba(7,14,32,.82);overflow:auto}
.mxv3 .mxv3-new{position:relative;isolation:isolate;display:flex;align-items:center;justify-content:center;gap:10px;min-height:48px;margin-bottom:10px;border:0;border-radius:12px;font-weight:600;font-size:14.5px;color:#fff;background:linear-gradient(180deg,#4b8fe8,#2F6FD0);box-shadow:0 10px 26px rgba(47,111,208,.45),inset 0 1px 0 rgba(255,255,255,.3);flex:none}
.mxv3 .mxv3-new::before{content:"";position:absolute;inset:-1.5px;border-radius:inherit;padding:1.5px;z-index:-1;pointer-events:none;opacity:.7;background:conic-gradient(from var(--mxv3a),#5FA8FF,#9CCBFF,#FFAA46,#5FA8FF);animation:mxv3spin 4.5s linear infinite;-webkit-mask:linear-gradient(#000 0 0) content-box,linear-gradient(#000 0 0);-webkit-mask-composite:xor;mask:linear-gradient(#000 0 0) content-box exclude,linear-gradient(#000 0 0)}
.mxv3 .mxv3-new svg{width:18px;height:18px}
.mxv3 .mxv3-cap{margin:10px 8px 4px;font-size:11px;letter-spacing:.09em;text-transform:uppercase;color:var(--faint);font-weight:600}
.mxv3 .mxv3-f{display:flex;align-items:center;gap:11px;min-height:44px;padding:0 8px;border:0;background:transparent;color:var(--dim);border-radius:11px;font-size:14px;text-align:left;width:100%;text-decoration:none;flex:none}
.mxv3 .mxv3-f:hover{background:rgba(95,168,255,.08);color:var(--fg)}
.mxv3 .mxv3-f[aria-current=true],.mxv3 .mxv3-f[aria-current=page]{background:rgba(95,168,255,.16);color:#fff;font-weight:600}
.mxv3 .mxv3-f .mxv3-l{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.mxv3 .mxv3-f .mxv3-n{font-size:12px;color:var(--faint);font-variant-numeric:tabular-nums}
.mxv3 .mxv3-f[aria-current=true] .mxv3-n,.mxv3 .mxv3-f[aria-current=page] .mxv3-n{color:var(--pri3)}
.mxv3 .mxv3-f.mxv3-sub{min-height:40px;font-size:13.5px}
.mxv3 .mxv3-ico{width:26px;display:grid;place-items:center;color:var(--faint);flex:none}
.mxv3 .mxv3-ico svg{width:17px;height:17px}
.mxv3 .mxv3-tile{width:26px;height:26px;border-radius:8px;display:inline-grid;place-items:center;flex:none;color:#fff;background:linear-gradient(145deg,var(--c1),var(--c2));box-shadow:0 4px 10px -4px rgba(0,0,0,.6)}
.mxv3 .mxv3-tile svg{width:16px;height:16px}
.mxv3 .mxv3-lbl{width:10px;height:10px;border-radius:3px;background:var(--c,#5FA8FF);margin:0 8px}
.mxv3 .mxv3-box{margin-top:auto;padding:12px;border:1px solid var(--line);border-radius:12px;background:rgba(6,11,25,.5);font-size:12.5px;color:var(--dim);flex:none}
.mxv3 .mxv3-box b{color:var(--fg)}
.mxv3 .mxv3-meter{height:6px;border-radius:6px;background:var(--sec);margin:8px 0 6px;overflow:hidden}
.mxv3 .mxv3-meter i{display:block;height:100%;width:var(--w,0%);border-radius:6px;background:linear-gradient(90deg,var(--pri2),var(--amber))}
.mxv3 .mxv3-tools{margin:4px 0}
.mxv3 .mxv3-tools button{color:var(--dim)}
.mxv3 .mxv3-list{display:flex;flex-direction:column;overflow:hidden}
.mxv3 .mxv3-chips{display:none;gap:6px;overflow-x:auto;padding:10px 10px 0;flex:none}
.mxv3 .mxv3-chips a{flex:none;display:inline-flex;align-items:center;min-height:40px;padding:0 13px;border:1px solid var(--line);border-radius:999px;background:transparent;color:var(--dim);font-size:13px;text-decoration:none}
.mxv3 .mxv3-chips a[aria-current=page]{background:var(--pri);border-color:var(--pri);color:#fff}
.mxv3 .mxv3-lh{display:flex;align-items:center;gap:6px;padding:10px 12px;border-bottom:1px solid var(--line);flex:none}
.mxv3 .mxv3-lh h2{margin:0;font-size:16px;font-weight:650;text-wrap:balance}
.mxv3 .mxv3-lh small{color:var(--faint);font-size:12px}
.mxv3 .mxv3-sp{flex:1}
.mxv3 .mxv3-ib{width:40px;height:40px;display:grid;place-items:center;border:0;background:transparent;color:var(--dim);border-radius:10px;flex:none}
.mxv3 .mxv3-ib:hover:not(:disabled){background:rgba(95,168,255,.1);color:var(--fg)}
.mxv3 .mxv3-ib:disabled{opacity:.4;cursor:default}
.mxv3 .mxv3-ib svg{width:18px;height:18px}
.mxv3 .mxv3-search{display:flex;align-items:center;gap:9px;min-height:44px;margin:8px 10px 0;padding:0 14px;border:1px solid var(--line2);border-radius:14px;background:rgba(6,11,25,.6);color:var(--dim);flex:none}
.mxv3 .mxv3-search input{flex:1;min-width:0;border:0;background:transparent;outline:0;min-height:42px}
.mxv3 .mxv3-search input::placeholder{color:var(--faint)}
.mxv3 .mxv3-search svg{width:18px;height:18px;flex:none}
.mxv3 .mxv3-cats{display:flex;gap:2px;border-bottom:1px solid var(--line);overflow-x:auto;flex:none}
.mxv3 .mxv3-cats button{flex:1 0 auto;display:flex;align-items:center;justify-content:center;gap:7px;min-height:44px;padding:0 12px;border:0;border-bottom:2px solid transparent;background:transparent;color:var(--dim);font-size:13.5px}
.mxv3 .mxv3-cats button[aria-pressed=true]{color:#fff;border-bottom-color:var(--pri2);font-weight:600}
.mxv3 .mxv3-cats em{font-style:normal;font-size:11px;font-weight:700;padding:1px 7px;border-radius:999px;background:var(--amber);color:#1a1000}
.mxv3 .mxv3-tabs{display:flex;gap:4px;padding:8px 10px;border-bottom:1px solid var(--line);flex:none;overflow-x:auto}
.mxv3 .mxv3-tabs button{min-height:36px;padding:0 12px;border:0;border-radius:9px;background:transparent;color:var(--dim);font-size:13px;flex:none}
.mxv3 .mxv3-tabs button[aria-pressed=true]{background:rgba(95,168,255,.16);color:#fff;font-weight:600}
.mxv3 .mxv3-store{display:flex;align-items:flex-start;gap:10px;margin:8px 8px 0;padding:10px 12px;border:1px solid var(--line);border-radius:12px;background:rgba(6,11,25,.55);font-size:13px;color:var(--dim);flex:none}
.mxv3 .mxv3-store b{display:block;color:var(--fg);font-size:13.5px}
.mxv3 .mxv3-store .mxv3-ib{width:32px;height:32px;margin-left:auto}
.mxv3 .mxv3-store>svg{width:20px;height:20px;color:var(--amber);flex:none;margin-top:2px}
.mxv3 .mxv3-rows{flex:1;min-height:0;overflow:auto;padding:6px}
.mxv3 .mxv3-rows .mx-row{border-radius:12px;margin:2px 0;color:var(--dim)}
.mxv3 .mxv3-rows .divide-y>*{border-color:transparent}
.mxv3 .mxv3-rows .mx-row:hover{background:rgba(95,168,255,.07)}
.mxv3 .mxv3-rows .mx-row[data-active=true]{background:rgba(95,168,255,.15)!important;box-shadow:inset 3px 0 0 var(--pri2)}
.mxv3 .mxv3-rows .mx-dot{width:8px;height:8px;border-radius:50%;background:var(--pri2);box-shadow:0 0 0 3px rgba(95,168,255,.2);flex:none}
.mxv3 .mxv3-rows [data-max-file]{border-radius:999px;border-color:var(--line);background:transparent;color:var(--fg);font-size:12px;padding:2px 10px}
.mxv3 .mxv3-rows .mk{color:var(--pri3);border-color:var(--line)}
.mxv3 .mxv3-rows .mk.lock{color:var(--amber);border-color:rgba(255,170,70,.35)}
.mxv3 .mxv3-rows [aria-label="Unstar"] svg{color:var(--amber);fill:var(--amber)}
.mxv3 .mxv3-rows .sticky{background:rgba(10,23,48,.92)}
.mxv3 .mxv3-read{display:flex;flex-direction:column;overflow:hidden;min-height:0}
.mxv3 .mxv3-read>*{min-height:0}
/* the subject of an open mail is always readable (found live 23 Dec 2026: the action buttons squeezed it to "A..."): the subject takes its own line, the actions the next */
.mxv3 .mxv3-read .sticky.top-0>.min-w-0.flex-1{flex:1 1 60%;min-width:min(100%,260px)}
.mxv3 .mxv3-read .sticky.top-0>.min-w-0.flex-1>h2{white-space:normal;overflow:visible;text-wrap:balance;font-size:15px;line-height:1.3}
.mxv3 .mxv3-read .sticky.top-0>.order-last{order:9;flex:1 1 100%;width:100%;max-width:100%;margin-left:0}
/* OPEN READER (his 23 Dec 2026 07:13 word: "Microsoft jaisa khula khula, ghuta huwa nahi"): one calm toolbar line, flat messages
   divided by a thin line instead of boxes inside boxes, more air, the newest mail open and the rest one line (Gmail view). */
.mxv3 .mxv3-read .sticky.top-0{padding:14px 22px 10px;gap:8px 12px;background:rgba(8,16,36,.92)}
.mxv3 .mxv3-read .sticky.top-0>.order-last button{border-color:transparent!important;background:transparent!important;
  min-height:34px;padding:6px 10px!important;border-radius:9px;font-size:12px!important;font-weight:550!important;color:var(--dim)!important;
  display:inline-flex;align-items:center;gap:6px;white-space:nowrap}
.mxv3 .mxv3-read .sticky.top-0>.order-last button:hover{background:rgba(95,168,255,.1)!important;color:var(--fg)!important}
.mxv3 .mxv3-read .sticky.top-0>.order-last button svg{margin:0!important;width:15px;height:15px}
.mxv3 .mxv3-read .sticky.top-0>.order-last button br{display:none}
.mxv3 .mxv3-read>div>div.flex.flex-col.gap-ax-4{padding:18px 26px 28px;gap:10px;max-width:980px}
.mxv3 .mxv3-read section.ax-plane{background:transparent!important;border:0!important;box-shadow:none!important;padding:2px 0 6px!important;
  border-bottom:1px solid var(--line)!important;border-radius:0!important}
.mxv3 .mxv3-read article[data-ax-msg]{background:transparent!important;border:0!important;box-shadow:none!important;border-radius:0!important;
  padding:18px 2px 20px!important;border-bottom:1px solid var(--line)!important;backdrop-filter:none!important}
.mxv3 .mxv3-read article[data-ax-msg] header{align-items:center}
.mxv3 .mxv3-read article[data-ax-msg] header>div:first-child{width:38px;height:38px;font-size:14px}
.mxv3 .mxv3-read article[data-ax-msg] header span.text-\[13px\]{font-size:14.5px}
.mxv3 .mxv3-read article[data-ax-msg] p.ml-11{margin-left:50px}
.mxv3 .mxv3-read article[data-ax-msg] p.whitespace-pre-wrap{font-size:14.5px;line-height:1.65;max-width:72ch}
.mxv3 .mxv3-read [data-ax-msg-line]{padding:12px 4px;border-color:var(--line)}
.mxv3 .mxv3-read [data-ax-msg-line]:hover{background:rgba(95,168,255,.06)}
.mxv3 .mxv3-read [data-ax-older]{color:var(--pri3);border-color:var(--line)}
.mxv3 .mxv3-read iframe[data-ax-mail-dark="0"]{border-radius:12px;border:1px solid var(--line)}
.mxv3 .mxv3-idle{margin:auto;display:flex;flex-direction:column;align-items:center;gap:6px;padding:24px;text-align:center;color:var(--dim)}
.mxv3 .mxv3-idle b{color:var(--fg);font-size:15px}
.mxv3 .mxv3-idle svg{width:28px;height:28px;color:var(--pri2)}
.mxv3 .mxv3-btn{min-height:44px;padding:0 16px;border-radius:12px;border:1px solid var(--line2);background:var(--sec);color:var(--fg);font-weight:500}
.mxv3 .mxv3-btn.pri{background:linear-gradient(180deg,#4b8fe8,#2F6FD0);border-color:transparent;color:#fff;font-weight:600}
.mxv3 .mxv3-btn.sm{min-height:36px;padding:0 12px;font-size:13px}
.mxv3 .mxv3-fab{display:none}
.mxv3-scrim{position:fixed;inset:0;z-index:60;background:rgba(3,6,14,.6);backdrop-filter:blur(3px)}
.mxv3-sheet{position:fixed;z-index:61;left:50%;top:50%;transform:translate(-50%,-50%);width:min(520px,calc(100vw - 32px));max-height:calc(100dvh - 48px);overflow:auto;border:1px solid rgba(156,203,255,.3);border-radius:18px;background:#0A1730;color:#E8EEF9;box-shadow:0 30px 80px rgba(0,0,0,.6);font:14px/1.5 Inter,system-ui,sans-serif}
.mxv3-sheet header{display:flex;align-items:center;gap:8px;padding:10px 12px 10px 16px;border-bottom:1px solid rgba(156,203,255,.18)}
.mxv3-sheet header h2{margin:0;font-size:15px;font-weight:650;flex:1}
.mxv3-sheet .mxv3-sb{padding:6px 16px 16px}
.mxv3-sheet p{color:#A9BAD6;font-size:13px}
.mxv3-sheet ul{list-style:none;margin:0;padding:0}
.mxv3-sheet li{display:flex;align-items:center;gap:10px;min-height:52px;border-bottom:1px solid rgba(156,203,255,.18)}
.mxv3-sheet li span{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.mxv3-sheet li small{color:#7286A8}
.mxv3-sheet button{min-height:36px;padding:0 12px;border-radius:12px;border:1px solid rgba(156,203,255,.3);background:#0F2347;color:#E8EEF9;font:inherit;font-size:13px;cursor:pointer}
.mxv3-sheet button:disabled{opacity:.6;cursor:default}
.mxv3-sheet a{color:#9CCBFF}
@media (max-width:1100px){
  .mxv3{grid-template-columns:72px minmax(260px,340px) minmax(0,1fr)}
  .mxv3 .mxv3-rail .mxv3-l,.mxv3 .mxv3-rail .mxv3-n,.mxv3 .mxv3-rail .mxv3-cap,.mxv3 .mxv3-rail .mxv3-box,.mxv3 .mxv3-rail .mxv3-tools,.mxv3 .mxv3-rail .mxv3-acct,.mxv3 .mxv3-new span{display:none}
  .mxv3 .mxv3-f{justify-content:center;padding:0}
}
/* His 23 Dec 2026 07:36 words: "NEW EMAIL ... CONTANT STEADY RAKHO" and "NEECHAY SE CUT JATA HAI".
   New email stays fixed at the top of the folder list while the folders scroll under it;
   the last folder is never cut: room at the bottom and a soft fade instead of a hard edge. */
.mxv3 .mxv3-rail>.mxv3-new{position:sticky;top:0;z-index:3;flex:none;box-shadow:0 -10px 0 10px rgba(7,14,32,.97),0 10px 14px -6px rgba(3,6,15,.85)}
.mxv3 .mxv3-rail{padding-bottom:28px;scroll-padding-bottom:28px;-webkit-mask-image:linear-gradient(to bottom,#000 calc(100% - 26px),transparent);mask-image:linear-gradient(to bottom,#000 calc(100% - 26px),transparent)}
/* His 07:36 words: "DONO TARF SE BACKGROUD TEXT CUTA CUTA SA". The thread actions wrap onto a second line
   (Outlook's open look) instead of a sideways strip with arrows over the words. */
.mxv3 [data-ax-actions]{flex-wrap:wrap;row-gap:6px}
/* His 23 Dec 2026 09:35 word with a photo of the founder mailbox, and his 09:46 word on the size ("SIRF ITNA SIZE
   ... DEMO CODES DEKHO"): New email at the top of the folder column above FOLDERS at exactly the approved demo v4
   size (48 px, 12 px corners, 14.5 px), its spinning edge, the C key shown (the founder pattern, drawn again
   in the Max colours, nothing imported); it stays steady while the folders scroll (his 07:36 word). */
.mxv3 .mxv3-rail>.mxv3-new{min-height:48px;margin-bottom:10px;border-radius:12px;font-size:14.5px;font-weight:600;box-shadow:0 10px 26px rgba(47,111,208,.45),inset 0 1px 0 rgba(255,255,255,.3),0 -10px 0 10px rgba(7,14,32,.97)}
.mxv3 .mxv3-new .mxv3-key{display:inline-grid;place-items:center;min-width:20px;height:20px;padding:0 5px;border-radius:6px;border:1px solid rgba(255,255,255,.55);background:rgba(255,255,255,.16);font:inherit;font-size:11px;font-weight:700;line-height:1}
@media (max-width:1100px){.mxv3 .mxv3-new .mxv3-key{display:none}}
/* P1 390/820 look (24 Dec 2026, my own iframe look): on a tablet the app sidebar takes its room, so the mailbox itself is narrow and the
   reading pane was squeezed to a column of single words. The rule follows the MAILBOX width (container query), not the screen: below
   760 px of mailbox the reading pane opens in place of the list (the phone way), rail stays, nothing else changes on wide screens. */
:has(> .mxv3){container-type:inline-size}
@container (max-width:760px){
  .mxv3{grid-template-columns:72px minmax(0,1fr)}
  .mxv3 .mxv3-read{display:none}
  .mxv3.mxv3-open .mxv3-list{display:none}
  .mxv3.mxv3-open .mxv3-read{display:flex}
  .mxv3 .mxv3-rail .mxv3-l,.mxv3 .mxv3-rail .mxv3-n,.mxv3 .mxv3-rail .mxv3-cap,.mxv3 .mxv3-rail .mxv3-box,.mxv3 .mxv3-rail .mxv3-tools,.mxv3 .mxv3-rail .mxv3-acct,.mxv3 .mxv3-new span{display:none}
  .mxv3 .mxv3-f{justify-content:center;padding:0}
}
/* His 23 Dec 2026 08:14 word: the floating button covered the mail on the phone; the phone takes the approved
   mobile pattern of the other packages (Pro): Compose sits in the list header, nothing floats over the mail. */
.mxv3 .mxv3-lcompose{display:none}
@media (max-width:760px){
  .mxv3{grid-template-columns:minmax(0,1fr);padding:8px;gap:8px}
  .mxv3 .mxv3-rail{display:none}
  .mxv3 .mxv3-chips{display:flex}
  .mxv3 .mxv3-read{display:none}
  .mxv3.mxv3-open .mxv3-list{display:none}
  .mxv3.mxv3-open .mxv3-read{display:flex}
  .mxv3 .mxv3-store{margin:8px}
  .mxv3 .mxv3-fab{display:grid;place-items:center;position:fixed;z-index:20;right:max(16px,env(safe-area-inset-right,0px));bottom:calc(88px + env(safe-area-inset-bottom,0px));width:56px;height:56px;border:0;border-radius:18px;color:#fff;background:linear-gradient(180deg,#4b8fe8,#2F6FD0);box-shadow:0 14px 34px rgba(47,111,208,.55)}
  .mxv3.mxv3-open .mxv3-fab{display:none}
}
/* His 23 Dec 08:14 word: phone = the approved Pro pattern, Compose in the header, the floating button is not shown. */
@media (max-width:760px){
  .mxv3 .mxv3-fab{display:none}
  .mxv3 .mxv3-lh{flex-wrap:wrap;row-gap:6px}
  .mxv3 .mxv3-lcompose{display:inline-flex;align-items:center;gap:6px;min-height:40px;padding:0 12px;border:1px solid var(--line2);border-radius:10px;background:rgba(15,35,71,.85);color:#E8EEF9;font:inherit;font-size:13px;font-weight:600;cursor:pointer}
  .mxv3 .mxv3-lcompose svg{width:15px;height:15px}
}

/* His 23 Dec 2026 10:05 word: "MIDNIGHT GOLD WALA ... CODES LIKHO ... COMPOSE KE CORNER DEKHO" (approved cinematic demo v4,
   AWAM-MAX-NEW-EMAIL-CINEMATIC-DEMO-V4-PRESERVE-23DEC.html; his 09:57 word: the size of the black area; 09:56: nothing passes over it).
   His 23 Dec 2026 10:34 word: "Sapphire Night ... YEH COMPOSE WALAY KA COLOUR YEH KERO": the colours below are now Sapphire Night
   (deep sapphire, ice light top left, warm amber bottom right, amber hairline); size, corners and place unchanged.
   New email fills the whole top of the folder panel edge to edge, sits over the panel's own border at the two top corners with the same
   16 px radius (no dark ring at the corners), light in layers with a soft grain, ice pen and amber hairline; nothing moves.
   The folders scroll in their own box under it, so it never moves and no strip is left beside it. The C chip is gone. */
.mxv3 .mxv3-rail{padding:0;gap:0;overflow:visible!important;-webkit-mask-image:none;mask-image:none}
.mxv3 .mxv3-rscroll{flex:1;min-height:0;overflow-y:auto;overscroll-behavior:contain;display:flex;flex-direction:column;gap:2px;padding:0 10px 28px;scroll-padding-bottom:28px;scrollbar-width:thin;scrollbar-color:rgba(95,168,255,.5) transparent;-webkit-mask-image:linear-gradient(to bottom,#000 calc(100% - 26px),transparent);mask-image:linear-gradient(to bottom,#000 calc(100% - 26px),transparent)}
.mxv3 .mxv3-rscroll::-webkit-scrollbar{width:8px}
.mxv3 .mxv3-rscroll::-webkit-scrollbar-thumb{background:rgba(95,168,255,.5);border-radius:8px}
.mxv3 .mxv3-rscroll>.mxv3-cap{margin-top:12px}
.mxv3 .mxv3-rail>.mxv3-new{position:relative;top:auto;z-index:2;isolation:isolate;overflow:hidden;flex:none;box-sizing:border-box;width:calc(100% + 2px);height:62px;min-height:62px;margin:-1px -1px 0;padding:0 19px;border:0;border-radius:var(--r) var(--r) 0 0;justify-content:flex-start;gap:11px;font-size:14px;font-weight:600;color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.45);background:radial-gradient(110% 150% at 12% -10%,rgba(156,203,255,.42),transparent 55%),radial-gradient(80% 120% at 105% 120%,rgba(255,170,70,.30),transparent 60%),linear-gradient(160deg,#0D2756 0%,#1A4A99 52%,#0A1F47 100%);box-shadow:inset 0 0 0 1px rgba(200,225,255,.20),inset 0 1px 0 rgba(200,225,255,.30),inset 0 -1px 0 rgba(255,170,70,.65),inset 0 -18px 28px -18px rgba(0,0,0,.6)}
.mxv3 .mxv3-rail>.mxv3-new::before{display:none}
.mxv3 .mxv3-rail>.mxv3-new::after{content:"";position:absolute;inset:0;z-index:-1;pointer-events:none;opacity:.16;mix-blend-mode:soft-light;background-image:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='120' height='120'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='.9' numOctaves='2' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='120' height='120' filter='url(%23n)'/%3E%3C/svg%3E")}
.mxv3 .mxv3-rail>.mxv3-new:hover{filter:brightness(1.08)}
.mxv3 .mxv3-rail>.mxv3-new:focus-visible{outline:2px solid #9CCBFF;outline-offset:-4px}
.mxv3 .mxv3-rail>.mxv3-new svg{width:18px;height:18px;margin:0 4px;color:#CFE3FF}
.mxv3 .mxv3-rail>.mxv3-new span{flex:1;text-align:left}
@media (max-width:1100px){.mxv3 .mxv3-rail>.mxv3-new{justify-content:center;padding:0}.mxv3 .mxv3-rail>.mxv3-new svg{margin:0}.mxv3 .mxv3-rscroll{padding:0 6px 28px}}

/* His 23 Dec 2026 10:35 word: "Search: Cursor jaye: neela roshan ghera aata hai ... aur icon sunehri ho jata hai. Click karein: andar ek
   patli sunehri lakeer bhi aa jati hai YEH DEMO WALA APPROVED HAI" (demo AWAM-MAX-INBOX-HEADER-DEMO-23DEC.html). Only the search part of
   that demo is approved; nothing else of it is built. Max colours, the ring appears only on hover and focus, nothing travels. */
.mxv3 .mxv3-search{transition:border-color .18s,box-shadow .18s}
.mxv3 .mxv3-search svg{transition:color .18s}
.mxv3 .mxv3-search:hover{border-color:rgba(95,168,255,.75);box-shadow:0 0 0 3px rgba(47,111,208,.28),0 0 22px rgba(95,168,255,.35),inset 0 1px 0 rgba(255,255,255,.05)}
.mxv3 .mxv3-search:focus-within{border-color:#5FA8FF;box-shadow:0 0 0 3px rgba(47,111,208,.38),0 0 0 4px rgba(255,200,121,.35),0 0 28px rgba(95,168,255,.45)}
.mxv3 .mxv3-search:hover>svg,.mxv3 .mxv3-search:focus-within>svg{color:#FFC879}
@media (prefers-reduced-motion:reduce){.mxv3 .mxv3-search,.mxv3 .mxv3-search svg{transition:none}}

/* His 23 Dec 2026 10:36 word: "3 Sapphire Glow: Safed harf, gird thehra hua neela halo ... YEH APPROVED HAI" (demo
   AWAM-MAX-INBOX-HEADER-DEMO-23DEC.html, style 3). The folder name at the top of the list (Inbox, Sent, any folder) in white Sora
   with a still blue halo; nothing moves. The Premium face is not used (Premium and Max never mixed). */
.mxv3 .mxv3-lh h2{font:600 20px/1.1 Sora,Inter,system-ui,sans-serif;color:#F4F8FF;letter-spacing:0;text-shadow:0 0 14px rgba(95,168,255,.55),0 0 2px rgba(156,203,255,.6)}
/* His 23 Dec 2026 10:48 and 10:53 words, and 11:02 "IS KE CODES NAHI AYE HAI": the approved royal caps demo
   (AWAM-MAX-ROYAL-CAPS-UNDERLINE-DEMO-23DEC.html) in real code. Royal Line letters (ivory Sora caps, wide spacing),
   the two lines on each side in the colours of the original A logo (public/favicon.svg, BrandMark.tsx), option 1
   Silver over Steel, same distance on both sides. Nothing moves.
   His 11:11 word: the letters are style 6 Ice caps (Montserrat caps, ice blue) of AWAM-MAX-INBOX-TEXT-STYLE-DEMO-23DEC.html;
   his 11:13 word: exactly the last demo, so the Primary underline 1 Steel to Silver stays; New email, search and the rest stay as live.
   The Sapphire Glow rule above stays intact; these later rules take its place on screen. */
.mxv3 .mxv3-lh h2{display:flex;align-items:center;gap:12px;text-transform:uppercase;text-shadow:none;font:600 15px/1 Montserrat,Inter,system-ui,sans-serif;letter-spacing:.3em;color:#9CCBFF}
.mxv3 .mxv3-lh h2::before,.mxv3 .mxv3-lh h2::after{content:"";flex:none;width:24px;height:4px;background:linear-gradient(#E6EBF1,#E6EBF1) top/100% 1px no-repeat,linear-gradient(#3A5F9A,#3A5F9A) bottom/100% 1px no-repeat}
.mxv3 .mxv3-lh h2::before{-webkit-mask:linear-gradient(90deg,transparent,#000);mask:linear-gradient(90deg,transparent,#000)}
.mxv3 .mxv3-lh h2::after{margin-left:-.3em;-webkit-mask:linear-gradient(90deg,#000,transparent);mask:linear-gradient(90deg,#000,transparent)}
.mxv3 .mxv3-cats button{position:relative;border-bottom-color:transparent!important}
.mxv3 .mxv3-cats button[aria-pressed=true]::after{content:"";position:absolute;left:18%;right:18%;bottom:-1px;pointer-events:none;height:3px;border-radius:3px;background:linear-gradient(90deg,#1E3557 0%,#3A5F9A 35%,#C3CCD8 75%,#F5F8FB 100%);box-shadow:0 0 8px rgba(195,204,216,.35)}
`;
