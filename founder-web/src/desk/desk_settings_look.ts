// HUB SETTINGS, CINEMATIC LOOK (his 8 Dec 2026 word: demo V3 approved, toggle size stays as in the Hub = 46 x 26). Hub palette only: navy, blue, violet, platinum. No green.
// The light on the settings box, the title line and the ring have their OWN switch (Settings page light, key appearance.setlight), apart from every other animation setting.
export const SETTINGS_LOOK_CSS = `
@property --dsa{syntax:'<angle>';inherits:false;initial-value:0deg}
@keyframes dsthue{0%,100%{--sb1:#f5f8fb;--sb2:#9db8ea;--sbg:rgba(157,184,234,.65)}30%{--sb1:#8FB8FF;--sb2:#4a76c4;--sbg:rgba(143,184,255,.65)}55%{--sb1:#a78bfa;--sb2:#6d5bd0;--sbg:rgba(109,91,208,.7)}80%{--sb1:#4a76c4;--sb2:#2c4f93;--sbg:rgba(44,79,147,.7)}}
@keyframes dstrail{from{background-position:-20% 0}to{background-position:120% 0}}@keyframes dstrise{from{opacity:0;transform:translateY(12px)}to{opacity:1;transform:none}}@keyframes dstang{to{--dsa:360deg}}@keyframes dstsw{to{transform:translateX(320%)}}
.dst-top{display:flex;gap:10px;flex-wrap:wrap;align-items:center;margin:0 0 14px}
.dst-srch{flex:1 1 260px;min-height:44px;background:rgba(6,11,25,.55);color:var(--ink);border:1px solid var(--line);border-radius:12px;padding:0 14px;font:inherit;box-shadow:inset 0 1px 0 rgba(255,255,255,.06)}
.dst-srch:focus-visible{outline:0;border-color:#8FB8FF;box-shadow:0 0 0 1px #8FB8FF,0 0 18px rgba(74,118,196,.5)}
.dst-chip{border:1px solid var(--line);border-radius:99px;padding:6px 12px;font-size:12.5px;color:var(--mute)}.dst-chip b{color:#FFD9A8}
.dst-nav{background:linear-gradient(180deg,rgba(18,24,44,.72),rgba(10,14,28,.6));border:1px solid var(--line);border-radius:16px;padding:8px;position:relative;backdrop-filter:blur(18px) saturate(150%);-webkit-backdrop-filter:blur(18px) saturate(150%);box-shadow:0 20px 50px rgba(2,6,16,.45),inset 0 1px 0 rgba(255,255,255,.07)}
html[data-hub-setlight="on"] .dst-nav::after{content:"";position:absolute;right:0;top:0;bottom:0;width:2px;pointer-events:none;background:linear-gradient(180deg,transparent,var(--sb1) 35%,var(--sb2) 65%,transparent) 0 0/100% 26% no-repeat,linear-gradient(180deg,transparent,#2c4c79 20%,var(--sb2) 50%,#2c4c79 80%,transparent);box-shadow:0 0 12px var(--sbg);animation:dskedge 6s ease-in-out infinite alternate,dsthue 6s linear infinite}
.dst-item{position:relative;overflow:hidden;isolation:isolate;color:#6f86a8}
.dst-item::before{content:"";position:absolute;inset:0;z-index:-1;opacity:0;background:linear-gradient(90deg,rgba(44,76,121,.55),rgba(20,38,74,.25) 70%,transparent);transition:opacity .3s}
.dst-item::after{content:"";position:absolute;top:0;bottom:0;left:0;width:40%;z-index:-1;opacity:0;background:linear-gradient(100deg,transparent,rgba(238,243,251,.2),transparent);transform:translateX(-120%)}
.dst-item:not([aria-current=page]):hover{background:transparent;color:#eef3fb}.dst-item:not([aria-current=page]):hover::before{opacity:1}
html[data-hub-setlight="on"] .dst-item:not([aria-current=page]):hover::after{opacity:1;animation:dstsw 1.1s ease-out 1}
.dst-item[aria-current="page"]{color:#eef3fb;background:linear-gradient(90deg,#1b3157,#14264a);border-color:transparent;box-shadow:inset 0 0 0 1px rgba(120,160,230,.25),0 0 14px rgba(74,118,196,.35)}
.dst-dot{display:inline-block;width:7px;height:7px;border-radius:50%;background:#FFD9A8;margin-left:6px;vertical-align:1px}
.dst-box{position:relative;overflow:hidden;background:linear-gradient(180deg,rgba(14,26,58,.72),rgba(8,16,38,.66));backdrop-filter:blur(16px);-webkit-backdrop-filter:blur(16px);box-shadow:0 24px 60px rgba(2,6,16,.45),inset 0 1px 0 rgba(255,255,255,.08)}
html[data-hub-setlight="on"] .dst-box::before{content:"";position:absolute;left:0;top:0;width:100%;height:2px;pointer-events:none;background:linear-gradient(90deg,transparent,#2c4f93,#8FB8FF,#eaf2ff,#8FB8FF,#2c4f93,transparent);background-size:40% 100%;background-repeat:no-repeat;opacity:.9;animation:dstrail 5s ease-in-out infinite alternate}
.dst-row{position:relative;transition:background .25s}
.dst-row::before{content:"";position:absolute;left:-16px;top:18%;bottom:18%;width:3px;border-radius:3px;background:linear-gradient(180deg,#4a76c4,#8FB8FF,#f5f8fb);opacity:0;transform:scaleY(.3);transition:opacity .25s,transform .25s}
.dst-row:hover{background:linear-gradient(90deg,rgba(74,118,196,.10),transparent 70%)}.dst-row:hover::before{opacity:1;transform:scaleY(1)}
.dst-chg{display:inline-flex;align-items:center;gap:6px;font-size:11.5px;color:#FFD9A8;margin-left:8px;font-weight:600}.dst-chg i{width:6px;height:6px;border-radius:50%;background:#FFD9A8}
.dst-rs{background:none;border:0;color:#8FB8FF;font:inherit;font-size:12.5px;cursor:pointer;min-height:44px;padding:0 6px;text-decoration:underline}.dst-rs:hover{background:none;color:#cfe0ff}
.dst-ctl{display:flex;align-items:center;gap:2px}
.dst-sw[aria-pressed="true"]::before{box-shadow:0 0 14px rgba(74,118,196,.75)}.dst-sw[aria-pressed="true"]::after{box-shadow:0 0 8px rgba(234,242,255,.9)}
.dst-seg{background:rgba(6,11,25,.5)}.dst-seg button[aria-pressed="true"]{background:linear-gradient(135deg,#2c4f93,#1b3157);color:#fff;box-shadow:inset 0 0 0 1px rgba(143,184,255,.35),0 0 12px rgba(74,118,196,.4)}
.dst-sum{display:flex;gap:20px;flex-wrap:wrap;align-items:center;border:1px solid var(--line);border-radius:16px;padding:14px 16px;background:linear-gradient(135deg,rgba(14,26,58,.78),rgba(8,16,38,.7));box-shadow:0 20px 50px rgba(2,6,16,.45),inset 0 1px 0 rgba(255,255,255,.08)}
.dst-ringw{position:relative;width:84px;height:84px;flex:none}
.dst-ring{position:absolute;inset:0;border-radius:50%;background:conic-gradient(from var(--dsa),#f5f8fb,#8FB8FF,#a78bfa,#4a76c4,#f5f8fb);-webkit-mask:radial-gradient(farthest-side,transparent 74%,#000 76%);mask:radial-gradient(farthest-side,transparent 74%,#000 76%);box-shadow:0 0 22px rgba(74,118,196,.5)}
.dst-ringw[data-z="1"] .dst-ring{background:conic-gradient(rgba(143,184,255,.35),rgba(143,184,255,.15));box-shadow:none}
html[data-hub-setlight="on"] .dst-ring{animation:dstang 8s linear infinite}
.dst-n2{position:absolute;inset:0;display:grid;place-items:center;font-size:24px;font-weight:700;background:linear-gradient(90deg,#fff,#8FB8FF);-webkit-background-clip:text;background-clip:text;color:transparent}
.dst-empty{padding:20px;text-align:center;color:var(--mute)}
.dst-soon{border:1px dashed rgba(255,217,168,.45);border-radius:14px;padding:12px 14px;display:flex;justify-content:space-between;gap:10px;flex-wrap:wrap;color:var(--mute)}.dst-soon b{color:var(--ink);display:block;font-size:14px}.dst-soon span{font-size:12px;color:#FFD9A8}
html[data-hub-setlight="on"] .dst-grid>div>*{animation:dstrise .45s cubic-bezier(.2,.7,.2,1) both}
@media (prefers-reduced-motion:reduce){html .dst-nav::after,html .dst-box::before,html .dst-ring,html .dst-grid>div>*,html .dst-item::after{animation:none!important}}
html[data-hub-reduce="on"] .dst-nav::after,html[data-hub-reduce="on"] .dst-box::before,html[data-hub-reduce="on"] .dst-ring{animation:none}

.dst{position:relative;isolation:isolate}
.dst-aurw{position:absolute;inset:-60px -40px;overflow:hidden;z-index:-1;pointer-events:none}
.dst-aur{position:absolute;width:720px;height:720px;border-radius:50%;display:none;will-change:transform}
.dst-aur.a1{left:-220px;top:-280px;background:radial-gradient(circle,rgba(74,118,196,.30),transparent 62%)}.dst-aur.a2{right:-260px;bottom:-300px;background:radial-gradient(circle,rgba(109,91,208,.26),transparent 62%)}
html[data-hub-setlight="on"] .dst-aur{display:block}html[data-hub-setlight="on"] .dst-aur.a1{animation:dstd1 38s ease-in-out infinite alternate}html[data-hub-setlight="on"] .dst-aur.a2{animation:dstd2 46s ease-in-out infinite alternate}
@keyframes dstd1{to{transform:translate(120px,100px)}}@keyframes dstd2{to{transform:translate(-130px,-90px)}}
html[data-hub-setlight="on"] .dst-top::after{content:"";flex-basis:100%;height:2px;border-radius:2px;background:linear-gradient(90deg,transparent,var(--sb1),var(--sb2),transparent);box-shadow:0 0 10px var(--sbg);animation:dsthue 7s linear infinite}
/* His 8 Dec word: ONLY the Settings title text colour of the demo (E8EEF9 to 8FB8FF); nothing else. */
html[data-hub-setlight="on"] .dcp[aria-label="Settings"] .dcp-title{background:linear-gradient(90deg,#E8EEF9,#8FB8FF);-webkit-background-clip:text;background-clip:text;color:transparent;width:fit-content}
@media (prefers-reduced-motion:reduce){html .dst-aur,html .dst-top::after{animation:none!important}}
`;
