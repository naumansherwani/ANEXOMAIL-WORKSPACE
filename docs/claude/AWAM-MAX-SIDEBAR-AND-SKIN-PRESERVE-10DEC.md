# AWAM BUSINESS MAX: APPROVED SIDEBAR + MAX COLOUR SKIN, PRESERVED (his 10 Dec 2026 17:5x PKT word)

HIS WORDS: the coloured sidebar of the demo is APPROVED, ITS CODES STAY INTACT; the rest of the dashboard is the ORIGINAL Lovable awam code as it is built (Business Pro data and widgets), NOT redrawn; the colours of the rest follow Max; Business Pro is never mixed in; the packages already built are extended by price, nothing new is invented.

DECISION (colours question, 17:52): YES, the original widgets get the Max colours. It is done by a COLOUR TOKEN OVERRIDE only (CSS variables --background, --card, --border, --primary, --muted-foreground, --ring, --sidebar*), applied only under the Max plan. The widgets, their code and their words are not touched, the same way Hub and Founder took the awam pattern and changed only colours.

DEMO FILES (this folder): AWAM-MAX-DASHBOARD-ICONS-DEMO-10DEC.html (v1, hand-drawn, kept) and AWAM-MAX-DASHBOARD-SKIN-DEMO-V2-10DEC.html (v2: the REAL dashboard route rendered by the sandbox harness on an empty account, plus the approved sidebar, plus the Max token block).

HOW V2 WAS MADE (sandbox only, nothing shipped): a scratch copy of docs/cursor-work/frontend/ui-harness with (1) entry-routes.tsx reduced to the real DashboardRoute, (2) an alias stub for ComposeOverlay, (3) keepPreviousData added to the query stub, (4) business_max added to the plan regexes and limits in the stubs (storage 15 GB binary = 16.1 GB, seats_used 1 on an empty account, display name Business, domain hosted), (5) react and react-dom aliased to one copy. URL hash used: dashboard?empty=1&plan=business_max&nofounder, with localStorage ax-setup-checklist=off (his photo shows no setup checklist). Then the page DOM and the compiled src/styles.css were put into one HTML page next to the approved sidebar.

## APPROVED SIDEBAR + MAX TOKENS (CSS of the v2 demo, copy of the code)

```css
:root{color-scheme:dark}
html,body{background:oklch(0.135 0.005 265);color:oklch(0.955 0.004 250)}
body{margin:0;padding:0}

/* MAX SKIN = colour tokens only, applied only under the Max wrapper. The widgets, their code and their words are the original ones. */
.dxs-app{--background:#060B19;--foreground:#E8EEF9;--card:rgba(10,23,48,.78);--card-foreground:#E8EEF9;--popover:#0A1730;--popover-foreground:#E8EEF9;
 --secondary:#0F2347;--muted:#0F2347;--accent:#0F2347;--surface-2:#0F2347;--border:rgba(156,203,255,.18);--input:rgba(156,203,255,.22);
 --primary:#2F6FD0;--primary-foreground:#fff;--muted-foreground:#A9BAD6;--ring:#5FA8FF;
 --sidebar:#070E20;--sidebar-border:rgba(156,203,255,.16);--sidebar-accent:rgba(95,168,255,.16);--sidebar-accent-foreground:#fff;--sidebar-foreground:#E8EEF9;
 background:radial-gradient(120% 60% at 85% -10%,#0F3460 0%,transparent 55%),linear-gradient(170deg,#0A1730,#060B19);position:relative}
.dxs-app::before{content:"";position:absolute;left:0;right:0;top:0;height:2px;z-index:3;background:linear-gradient(90deg,transparent,#5FA8FF,#9CCBFF,rgba(255,170,70,.4),transparent)}
html,body{background:#060B19}
.dxs-note{padding:10px max(16px,env(safe-area-inset-left,0px));font:13px/1.5 Inter,system-ui,sans-serif;color:oklch(0.665 0.014 253);border-bottom:1px solid rgba(156,203,255,.18);background:#060B19}
.dxs-note b{color:oklch(0.955 0.004 250)}
.dxs-app{display:grid;grid-template-columns:240px minmax(0,1fr);min-height:100vh;padding-left:env(safe-area-inset-left,0px);padding-right:env(safe-area-inset-right,0px)}
.dxs-side{background:var(--sidebar);border-right:1px solid var(--sidebar-border);padding:16px 12px;display:flex;flex-direction:column;gap:14px;min-width:0}
.dxs-brand{display:flex;align-items:center;gap:10px;padding:0 6px}
.dxs-mark{width:34px;height:34px;border-radius:9px;display:grid;place-items:center;border:1.5px solid oklch(0.885 0.008 250);color:oklch(0.885 0.008 250);font:800 18px/1 Inter,system-ui,sans-serif}
.dxs-brand b{display:block;font-size:13px;letter-spacing:.08em}.dxs-brand small{display:block;font-size:9px;letter-spacing:.42em;color:oklch(0.665 0.014 253)}
.dxs-rail{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:2px}
.dxs-rail li{display:flex;align-items:center;gap:10px;min-height:40px;padding:0 10px;border-radius:10px;color:oklch(0.665 0.014 253);font-size:13px;font-weight:500;white-space:nowrap}
.dxs-rail li.on{background:var(--sidebar-accent);color:var(--sidebar-accent-foreground)}
.dxs-ic{width:24px;height:24px;border-radius:7px;display:grid;place-items:center;flex:none;background:linear-gradient(145deg,var(--c1),var(--c2));color:#fff;box-shadow:0 4px 10px -4px rgba(0,0,0,.6)}
.dxs-ic svg{width:17px;height:17px;fill:none;stroke:currentColor;stroke-width:1.7;stroke-linecap:round;stroke-linejoin:round}
.dxs-plan{margin-top:auto;border:1px solid var(--sidebar-border);border-radius:12px;padding:10px 12px;font-size:12px;line-height:1.45;color:oklch(0.665 0.014 253)}
.dxs-plan b{display:flex;justify-content:space-between;color:oklch(0.955 0.004 250);font-size:13px}.dxs-plan b i{font-style:normal;font-weight:500;color:oklch(0.735 0.121 213)}
.dxs-col{font-size:12px;color:oklch(0.665 0.014 253);padding:0 10px}
.dxs-main{min-width:0;display:flex;flex-direction:column}
.dxs-top{display:flex;align-items:center;gap:12px;padding:12px 20px;border-bottom:1px solid rgba(156,203,255,.16)}
.dxs-search{flex:1;min-width:0;max-width:520px;min-height:40px;display:flex;align-items:center;gap:8px;padding:0 14px;border-radius:999px;border:1px solid rgba(156,203,255,.18);background:rgba(10,23,48,.78);color:#A9BAD6;font-size:13px}
.dxs-search svg{width:16px;height:16px;fill:none;stroke:currentColor;stroke-width:1.8;flex:none}
.dxs-lang{margin-left:auto;font-size:12px;color:oklch(0.665 0.014 253);white-space:nowrap}
.dxs-page{padding:24px 24px 40px;min-width:0}
@media (max-width:860px){
 .dxs-app{grid-template-columns:minmax(0,1fr)}
 .dxs-side{border-right:0;border-bottom:1px solid var(--sidebar-border);padding:10px}
 .dxs-rail{flex-direction:row;overflow-x:auto;gap:4px}
 .dxs-plan,.dxs-col{display:none}
 .dxs-page{padding:16px}
}
```

## APPROVED SIDEBAR ICON COLOURS AND GLYPH GENERATOR (copy of the code)

The icon colours are the launcher colours of src/lib/max-dashboard-pure.ts (Dashboard #6C7BF2/#4651C4, Mail #F0654D/#C23B2A, People #27B28A/#17806B, Calendar #E8A23A/#BD7A12, Work #6C7BF2/#4651C4, CRM #B35CE0/#8036B0, Analytics #5BBF5A/#3B8D3A, Domains #2BB5B0/#1B827E, Org #2FA6C9/#1B7491, Safety #E2557B/#B02F55, ANEXOChat #7A68F0/#5143C2). Each icon is a 24 px rounded tile with a gradient (145deg, --c1 to --c2) and a white line glyph.

```python
import re
ts=open("src/lib/max-dashboard-pure.ts").read()
g={}
for m in re.finditer(r"^\s{2}(\w+): '(.*)',$", ts, re.M): g[m.group(1)]=m.group(2)
g.update({
 "inbox":'<path d="M4 13l2-8h12l2 8v6H4z"/><path d="M4 13h5l1 2h4l1-2h5"/>',
 "clock":'<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
 "send":'<path d="M4 12l16-8-6 16-3-7z"/>',
 "assign":'<circle cx="9" cy="8" r="3.2"/><path d="M3 20c0-3.3 2.7-5.5 6-5.5s6 2.2 6 5.5M16 11l2 2 4-4"/>',
 "dash":'<rect x="3.5" y="3.5" width="7" height="8" rx="1.5"/><rect x="13.5" y="3.5" width="7" height="5" rx="1.5"/><rect x="3.5" y="14.5" width="7" height="6" rx="1.5"/><rect x="13.5" y="11.5" width="7" height="9" rx="1.5"/>',
 "plus":'<path d="M12 5v14M5 12h14"/>',
 "search":'<circle cx="11" cy="11" r="6.5"/><path d="M20 20l-4-4"/>'})
def svg(k): return f'<svg viewBox="0 0 24 24" aria-hidden="true">{g[k]}</svg>'
def ic(k,c): return f'<span class="ic" style="--c1:{c[0]};--c2:{c[1]}">{svg(k)}</span>'
side=[("dash","Dashboard",["#6C7BF2","#4651C4"]),("mail","Mail",["#F0654D","#C23B2A"]),("people","People",["#27B28A","#17806B"]),("cal","Calendar",["#E8A23A","#BD7A12"]),("work","Work",["#6C7BF2","#4651C4"]),("crm","CRM",["#B35CE0","#8036B0"]),("org","Org",["#2FA6C9","#1B7491"]),("bars","Analytics",["#5BBF5A","#3B8D3A"]),("globe","Domains",["#2BB5B0","#1B827E"]),("shield","Safety",["#E2557B","#B02F55"]),("chat","ANEXOChat",["#7A68F0","#5143C2"])]
sidebar="".join(f'<li{" class=on" if i==0 else ""}>{ic(k,c)}<span>{n}</span></li>' for i,(k,n,c) in enumerate(side))
cnt=[("inbox","Unread",["#F0654D","#C23B2A"]),("clock","Waiting",["#E8A23A","#BD7A12"]),("send","Sent today",["#5FA8FF","#2C6CC9"]),("assign","Assigned to me",["#7A68F0","#5143C2"])]
counters="".join(f'<div class="card ctr">{ic(k,c)}<div><div class="lbl">{n}</div><div class="val">0</div></div></div>' for k,n,c in cnt)
groups=[("Talk",[("mail","Mail",["#F0654D","#C23B2A"]),("people","People",["#27B28A","#17806B"]),("cal","Calendar",["#E8A23A","#BD7A12"]),("chat","ANEXOChat",["#7A68F0","#5143C2"])]),
 ("Work",[("work","Work",["#6C7BF2","#4651C4"]),("crm","CRM",["#B35CE0","#8036B0"]),("bars","Analytics",["#5BBF5A","#3B8D3A"]),("globe","Domains",["#2BB5B0","#1B827E"])]),
 ("Company",[("org","Org",["#2FA6C9","#1B7491"]),("shield","Safety and sign-in",["#E2557B","#B02F55"]),("movein","Move-In",["#F08A3C","#BF5F17"]),("store","Storage",["#5E86C9","#3D5F9E"]),("card","Billing",["#D4A82E","#9C7A12"]),("gear","Settings",["#8A94A8","#5B6579"])])]
launch=""
for gn,items in groups:
    tiles="".join(f'<li class="tile">{ic(k,c)}<span class="n">{n}</span>'+('<span class="r">Not available yet</span>' if n=="ANEXOChat" else '')+'</li>' for k,n,c in items)
    launch+=f'<div class="grp"><h3>{gn}</h3><ul class="tiles">{tiles}</ul></div>'
quick="".join(f'<li>{ic(k,c)}<span>{n}</span></li>' for k,n,c in [("plus","New email",["#F0654D","#C23B2A"]),("inbox","Open inbox",["#5FA8FF","#2C6CC9"]),("search","Search everything",["#2BB5B0","#1B827E"])])
tpl=open(SP+"/skin_tpl.html").read() if False else open(__import__("os").environ["TPL"]).read()
out=tpl.replace("%%SIDEBAR%%",sidebar).replace("%%COUNTERS%%",counters).replace("%%LAUNCH%%",launch).replace("%%QUICK%%",quick)
open(__import__("os").environ["OUT"],"w").write(out); print("built",len(out))
```

## CODE STEP THAT WAITS FOR HIS HAAN
Real code later, plan-driven and only for business_max: (a) AppShell rail icons wrapped in the same gradient tile, (b) the Max token override scoped by a plan attribute on the app root. No widget file is edited.
