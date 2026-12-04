# AURORA RING (navy, blue, violet) - PRESERVED BY HIS WORD (4 Dec 2026)

His word: he liked these colours very much; they may be used on the awam side too, same to same. NEVER change the colours or the ring shape without his word. Founder source of truth: founder-web/src/command_center.css (classes .cc-ring, .cc-aurora) and CommandCenter.tsx (Ring). A test (command_center_pure.test.ts) locks the colour values.

Colours: #1b2f66 navy, #2c4f93, #4a76c4 blue, #6d5bd0 violet, #4a3a9a (no white).

## Copy of the code (CSS)
```css
.cc-ring{position:relative;width:150px;height:150px;flex:none;border-radius:50%}
.cc-ring::before{content:"";position:absolute;inset:0;border-radius:50%;border:8px solid rgba(143,180,255,.16);animation:ccbreath 4.5s ease-in-out infinite}
.cc-aurora{position:absolute;inset:0;border-radius:50%;background:conic-gradient(from 0deg,#1b2f66,#2c4f93,#4a76c4,#6d5bd0,#4a3a9a,#1b2f66);-webkit-mask:radial-gradient(circle,transparent 62%,#000 63%,#000 70%,transparent 71%);mask:radial-gradient(circle,transparent 62%,#000 63%,#000 70%,transparent 71%);animation:ccaurora 6s linear infinite;will-change:transform;filter:drop-shadow(0 0 8px rgba(109,91,208,.55))}
@keyframes ccbreath{50%{border-color:rgba(143,180,255,.3);box-shadow:0 0 24px rgba(74,118,196,.22)}}@keyframes ccaurora{to{transform:rotate(360deg)}}
```

## Copy of the code (React)
```tsx
function Ring({ c }: { c: P.Conn }) {   // his pick 4 Dec 2026: glass orb always; Off = zero arc, link open = the aurora ring (navy, blue, violet of the page lights) turning round it; no white
  return (
    <div className={"cc-ring cc-orb-" + c.tone} role="img" aria-label={`${c.text}. ${c.sub}`}>
      {c.tone === "ok" && <i className="cc-aurora" aria-hidden="true" />}
      <span className="cc-orb"><b className="cc-ring-t">{c.text.length > 14 ? c.text.slice(0, 13) + "…" : c.text}</b></span>
    </div>
  );
}
```

## Connection panel (order + toggle), his word 4 Dec 2026: preserved
Demo: docs/claude/anexomail-command-center/admin-desk/demo/CONNECTION-PANEL-ORDER-TOGGLE-DEMO-04DEC.html. Never change the order, the toggle or the wording without his word.
```tsx
          <div className="cc-top">
            <h2 id="cc-h-conn">{P.connHeadline(conn)}</h2>
            <span className={"cc-sw" + (conn.tone === "ok" ? " on" : "")} role="img" aria-label={conn.tone === "ok" ? "Connection is on" : "Connection is off"} title="Shows the state of the connection. It is opened and closed in the Hub by the administrator."><span>{conn.tone === "ok" ? "On" : "Off"}</span><i /></span>
          </div>
          <p role="status" aria-live="polite">{conn.sub}</p>
          <span className="cc-eyebrow">Command Center connection</span>
```
```css
.cc-top{display:flex;flex-wrap:wrap;width:100%;align-items:center;justify-content:space-between;gap:12px}
.cc-sw{display:flex;align-items:center;gap:8px;min-height:44px;color:var(--dim,#8da4cc);font-weight:600}
.cc-sw i{position:relative;width:52px;height:30px;border-radius:99px;border:1px solid rgba(110,162,255,.4);background:rgba(143,180,255,.12);display:block}
.cc-sw i::after{content:"";position:absolute;top:3px;left:3px;width:22px;height:22px;border-radius:50%;background:#8da4cc;transition:transform .2s}
.cc-sw.on i{background:linear-gradient(90deg,#2c4f93,#4a76c4);border-color:#4a76c4}.cc-sw.on i::after{transform:translateX(22px);background:#eaf2ff}
.cc-sw.on{color:#9cc0ff}
```
