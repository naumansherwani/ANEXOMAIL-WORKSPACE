import { useSyncExternalStore } from "react";
import { readShowSpeed, setShowSpeed } from "./desk_speed_pure";
import { LANGS, THEMES, readLang, readTheme, setLang, setTheme } from "./desk_header_pure";
import { VERSION_LINE } from "./desk_plain_pure";
import { LOOKS, SPEEDS, breathSeconds, readLight, readLook, readSpeed, setLight, setLook, setSpeed } from "./desk_account_pure";
const css = `
.dst{max-width:760px;margin:0 auto;display:grid;gap:14px}.dst h3{margin:0;font-size:15px}
.dst-box{border:1px solid var(--line);border-radius:18px;background:rgba(11,20,48,.7);padding:6px 16px}
.dst-row{display:flex;align-items:center;justify-content:space-between;gap:14px;flex-wrap:wrap;padding:14px 0;border-top:1px solid var(--line)}.dst-row:first-child{border-top:0}
.dst-row b{display:block;font-size:14px}.dst-row small{color:var(--mute)}.dst-row>div:first-child{min-width:0;flex:1 1 220px}
.dst-seg{display:inline-flex;border:1px solid var(--line);border-radius:12px;overflow:hidden;flex-wrap:wrap}
.dst-seg button{min-height:44px;padding:0 16px;border:0;background:transparent;color:var(--mute);font-weight:600;font-size:13px;font-family:inherit;cursor:pointer}
.dst-seg button[aria-pressed="true"]{background:rgba(74,118,196,.28);color:var(--ink)}
.dst-sw{position:relative;width:52px;height:44px;border:0;background:transparent;padding:0;cursor:pointer}
.dst-sw::before{content:"";position:absolute;left:0;top:7px;width:52px;height:30px;border-radius:15px;border:1px solid var(--line);background:rgba(255,255,255,.06)}
.dst-sw::after{content:"";position:absolute;top:10px;left:3px;width:22px;height:22px;border-radius:50%;background:var(--mute);transition:transform .2s}
.dst-sw[aria-pressed="true"]::before{background:rgba(74,118,196,.45)}.dst-sw[aria-pressed="true"]::after{transform:translateX(23px);background:#f5f8fb}
`;
const sub = (cb: () => void) => { window.addEventListener("hub-account-change", cb); return () => window.removeEventListener("hub-account-change", cb); };
/** Hub Settings, page Appearance: per device, apart from every other animation setting. */
export function DeskSettings() {
  const look = useSyncExternalStore(sub, readLook, readLook), light = useSyncExternalStore(sub, readLight, readLight), speed = useSyncExternalStore(sub, readSpeed, readSpeed), showSpeed = useSyncExternalStore(sub, readShowSpeed, readShowSpeed), theme = useSyncExternalStore(sub, readTheme, readTheme), lang = useSyncExternalStore(sub, readLang, readLang);
  return (
    <div className="dst"><style>{css}</style>
      <h3>Appearance · This device</h3>
      <div className="dst-box">
        <div className="dst-row"><div><b>Account button look</b><small>Which look the account button at the top right uses.</small></div>
          <div className="dst-seg" role="group" aria-label="Account button look">{LOOKS.map((l) => <button key={l.value} type="button" aria-pressed={look === l.value} onClick={() => setLook(l.value)}>{l.label}</button>)}</div></div>
        <div className="dst-row"><div><b>Account button light</b><small>A soft light fades round the button. Off keeps it still. This device only.</small></div>
          <button type="button" className="dst-sw" aria-pressed={light} aria-label="Account button light" onClick={() => setLight(!light)} /></div>
        <div className="dst-row"><div><b>Account button light speed</b><small>One soft breath takes {breathSeconds(speed)} s at {SPEEDS.find((s) => s.value === speed)?.label}. The light only fades, so it stays smooth.</small></div>
          <div className="dst-seg" role="group" aria-label="Account button light speed">{SPEEDS.map((s) => <button key={s.value} type="button" aria-pressed={speed === s.value} onClick={() => setSpeed(s.value)}>{s.label}</button>)}</div></div>
        <div className="dst-row"><div><b>Show speed number</b><small>The number beside Live verified shows how fast the Command Center OS answers. Off hides it; the tooltip still tells it. This device only.</small></div>
          <button type="button" className="dst-sw" aria-pressed={showSpeed} aria-label="Show speed number" onClick={() => setShowSpeed(!showSpeed)} /></div>
        <div className="dst-row"><div><b>Appearance</b><small>Dark is the default. Light changes the shell colours; some inner screens are still dark. This device only.</small></div>
          <div className="dst-seg" role="group" aria-label="Appearance">{THEMES.map((t) => <button key={t.value} type="button" aria-pressed={theme === t.value} onClick={() => setTheme(t.value)}>{t.label}</button>)}</div></div>
        <div className="dst-row"><div><b>Language</b><small>Urdu turns the page right to left. Screen words stay English until they are translated. This device only.</small></div>
          <div className="dst-seg" role="group" aria-label="Language">{LANGS.map((l) => <button key={l.value} type="button" aria-pressed={lang === l.value} onClick={() => setLang(l.value)}>{l.label}</button>)}</div></div>
      </div>
      <h3>About</h3>
      <div className="dst-box"><div className="dst-row"><div><b>Version</b><small>{VERSION_LINE}</small></div></div></div>
    </div>
  );
}
