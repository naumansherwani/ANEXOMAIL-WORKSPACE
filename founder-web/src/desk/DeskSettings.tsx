import { useState, useSyncExternalStore } from "react";
import { PAGES, ROWS, SETTINGS_CSS, changedOn, changedRows, drift, isChanged, readLog, readRow, resetAll, resetPage, resetRow, rowOf, rowsOf, searchRows, setRow, undoChange, valueWord, type PageId, type Row } from "./desk_settings_pure";
import { SETTINGS_LOOK_CSS } from "./desk_settings_look";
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
.dst-seg button:hover{background:transparent;color:var(--ink)}.dst-seg button[aria-pressed="true"]:hover{background:rgba(74,118,196,.28)}.dst-seg button[aria-pressed="true"]{background:rgba(74,118,196,.28);color:var(--ink)}
.dst-sw{position:relative;width:46px;height:44px;border:0;background:transparent;padding:0;cursor:pointer}
.dst-sw::before{content:"";position:absolute;left:0;top:9px;width:46px;height:26px;box-sizing:border-box;border-radius:99px;border:1px solid rgba(110,162,255,.4);background:rgba(143,180,255,.12)}
.dst-sw::after{content:"";position:absolute;top:12px;left:3px;width:20px;height:20px;border-radius:50%;background:#8da4cc;transition:transform .2s}
.dst-sw[aria-pressed="true"]::before{background:linear-gradient(90deg,#2c4f93,#4a76c4);border-color:#4a76c4}.dst-sw[aria-pressed="true"]::after{transform:translateX(20px);background:#eaf2ff}
.dst-sw:hover,.dst-sw:focus-visible{background:transparent}.dst-sw:focus-visible{outline:2px solid #9cc0ff;outline-offset:2px}

.dst{max-width:1000px}.dst-grid{display:grid;grid-template-columns:260px minmax(0,1fr);gap:18px;align-items:start}
.dst-nav{display:flex;flex-direction:column;gap:4px;position:sticky;top:12px}
.dst-item{display:flex;flex-direction:column;align-items:flex-start;gap:1px;min-height:44px;padding:9px 12px;background:transparent;color:var(--mute);border:1px solid transparent;border-radius:12px;font:inherit;text-align:left;cursor:pointer}
.dst-item b{font-size:14px;font-weight:600}.dst-item small{font-size:12px}.dst-item:hover{background:rgba(255,255,255,.05);color:var(--ink)}
.dst-item[aria-current="page"]{background:rgba(111,166,242,.16);border-color:rgba(111,166,242,.35);color:#fff}
.dst-fld{min-height:44px;min-width:200px;max-width:100%;background:rgba(255,255,255,.05);color:var(--ink);border:1px solid var(--line);border-radius:12px;padding:0 12px;font:inherit}
.dst-btn{min-height:44px;padding:0 18px;border:1px solid var(--line);border-radius:12px;background:rgba(255,255,255,.05);color:var(--ink);font:600 13px inherit;font-family:inherit;cursor:pointer}
.dst-later{display:block;margin-top:2px;color:#FFD9A8;font-size:12.5px}
.dst-hist{list-style:none;margin:0;padding:0}.dst-hist li{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;padding:10px 0;border-top:1px solid var(--line)}
@media (max-width:820px){.dst-grid{grid-template-columns:minmax(0,1fr)}.dst-nav{position:static;flex-direction:row;overflow-x:auto;flex-wrap:nowrap;scrollbar-width:none}.dst-item{flex:none}.dst-item small{display:none}}
`;
const sub = (cb: () => void) => { window.addEventListener("hub-account-change", cb); window.addEventListener("hub-settings-change", cb); return () => { window.removeEventListener("hub-account-change", cb); window.removeEventListener("hub-settings-change", cb); }; };
const Switch = ({ on, label, set }: { on: boolean; label: string; set: (v: boolean) => void }) => <button type="button" className="dst-sw" aria-pressed={on} aria-label={label} onClick={() => set(!on)} />;
const Seg = ({ value, options, label, set }: { value: string; options: readonly (readonly [string, string])[]; label: string; set: (v: string) => void }) => <div className="dst-seg" role="group" aria-label={label}>{options.map(([v, t]) => <button key={v} type="button" aria-pressed={value === v} onClick={() => set(v)}>{t}</button>)}</div>;
/** One stored row of the Hub Settings pages: the control follows the row kind, the change goes through setRow (applied, logged, undoable). */
function RowView({ r, v }: { r: Row; v: string }) {
  const [draft, setDraft] = useState<string | null>(null);
  return (
    <div className="dst-row"><div><b>{r.title}{isChanged(r) && <span className="dst-chg"><i aria-hidden="true" />Changed</span>}</b><small>{r.text}</small>{r.later && <small className="dst-later">{r.later}</small>}</div>
      <div className="dst-ctl">
      {r.kind === "toggle" && <Switch on={v === "1"} label={r.title} set={(x) => setRow(r.key, x ? "1" : "0")} />}
      {r.kind === "choice" && <Seg value={v} options={r.options ?? []} label={r.title} set={(x) => setRow(r.key, x)} />}
      {r.kind === "text" && <span><input className="dst-fld" aria-label={r.title} value={draft ?? v} maxLength={r.max} onChange={(e) => setDraft(e.target.value)} /> <button type="button" className="dst-btn" disabled={draft === null || draft === v} onClick={() => { setRow(r.key, draft ?? ""); setDraft(null); }}>Save</button></span>}
      {isChanged(r) && <button type="button" className="dst-rs" aria-label={"Reset " + r.title} onClick={() => resetRow(r.key)}>Reset</button>}
      </div>
    </div>
  );
}
const COMING: readonly (readonly [string, string, string])[] = [["Profile photo", "A photo for the account button and next to your actions, for every employee.", "part 3f"], ["Apply later", "Schedule a change for a time you choose; it returns by itself unless you confirm.", "part 3e"]];
/** Hub Settings: the list of pages on the left, the open page on the right (the pattern of the existing Settings, in the Hub look). AI settings do not exist here. */
export function DeskSettings({ nav }: { nav?: (to: string) => void }) {
  const [page, setPage] = useState<PageId>("appearance");
  const [q, setQ] = useState("");
  useSyncExternalStore(sub, () => JSON.stringify([readLog().length, changedRows().length]), () => "");
  const look = useSyncExternalStore(sub, readLook, readLook), light = useSyncExternalStore(sub, readLight, readLight), speed = useSyncExternalStore(sub, readSpeed, readSpeed), showSpeed = useSyncExternalStore(sub, readShowSpeed, readShowSpeed), theme = useSyncExternalStore(sub, readTheme, readTheme), lang = useSyncExternalStore(sub, readLang, readLang);
  const rows = (p: PageId) => rowsOf(p).map((r) => <RowView key={r.key} r={r} v={readRow(r.key)} />);
  const log = readLog(), d = drift(), hits = searchRows(q), searching = q.trim().length >= 2, shown = (id: PageId) => !searching && page === id, SUM: PageId[] = ["personal", "workspace", "appearance", "notifications", "privacy"], nOn = changedOn(page);
  return (
    <div className="dst"><style>{css + SETTINGS_CSS + SETTINGS_LOOK_CSS}</style><div className="dst-aurw" aria-hidden="true"><span className="dst-aur a1" /><span className="dst-aur a2" /></div>
      <div className="dst-top"><input className="dst-srch" type="search" aria-label="Find a setting" placeholder="Find a setting, for example text size" value={q} onChange={(e) => setQ(e.target.value)} /><span className="dst-chip" role="status">{d.changed > 0 ? <><b>{d.changed}</b> of {d.total} settings differ from the safe default</> : "All settings are at the safe default"}</span></div>
      <div className="dst-grid">
        <nav className="dst-nav" aria-label="Settings sections">{PAGES.map((p) => <button key={p.id} type="button" className="dst-item" aria-current={page === p.id ? "page" : undefined} onClick={() => { setPage(p.id); setQ(""); }}><b>{p.title}{changedOn(p.id) > 0 && <span className="dst-dot" title={changedOn(p.id) + " changed"} />}</b><small>{p.note}</small></button>)}</nav>
        <div style={{ display: "grid", gap: 14, minWidth: 0 }}>
          {searching && <><h3>{hits.length} found</h3><div className="dst-box">{hits.length === 0 ? <div className="dst-empty">No setting matches. Try a shorter word.</div> : hits.map((r) => <RowView key={r.key} r={r} v={readRow(r.key)} />)}</div></>}
          {!searching && SUM.includes(page) && <div className="dst-sum"><span className="dst-ringw" data-z={nOn ? 0 : 1}><span className="dst-ring" /><span className="dst-n2">{rowsOf(page).length}</span></span><span>settings on this page{nOn > 0 ? <> · <b style={{ color: "#FFD9A8" }}>{nOn} changed</b> <button type="button" className="dst-rs" onClick={() => resetPage(page)}>Reset this page</button></> : " · all at the safe default"}</span></div>}
          {shown("personal") && <><h3>Profile</h3><div className="dst-box">{rows("personal").slice(0, 1)}<div className="dst-row"><div><b>Sign-in address</b><small>The address you sign in with. Only the Chairman can change it.</small></div><span>resolutionhub@anexomail.com</span></div></div><h3>Time zone</h3><div className="dst-box">{rows("personal").slice(1, 2)}</div><h3>Sending</h3><div className="dst-box">{rows("personal").slice(2)}</div></>}
          {shown("personal") && <>{COMING.map((c) => <div className="dst-soon" key={c[0]}><div><b>{c[0]}</b>{c[1]}</div><span>Coming · {c[2]}</span></div>)}</>}
          {shown("workspace") && <><h3>Company-wide behaviour</h3><div className="dst-box">{rows("workspace")}</div></>}
          {shown("appearance") && <><h3>This device</h3><div className="dst-box">
            <div className="dst-row"><div><b>Account button look</b><small>Which look the account button at the top right uses.</small></div><Seg value={look} options={LOOKS.map((l) => [l.value, l.label] as const)} label="Account button look" set={(v) => setLook(v as "glass" | "seal")} /></div>
            <div className="dst-row"><div><b>Account button light</b><small>A soft light fades round the button. Off keeps it still. This device only.</small></div><Switch on={light} label="Account button light" set={setLight} /></div>
            <div className="dst-row"><div><b>Account button light speed</b><small>One soft breath takes {breathSeconds(speed)} s at {SPEEDS.find((x) => x.value === speed)?.label}. The light only fades, so it stays smooth.</small></div><Seg value={speed} options={SPEEDS.map((x) => [x.value, x.label] as const)} label="Account button light speed" set={(v) => setSpeed(v as "slow" | "medium" | "fast" | "max")} /></div>
            <div className="dst-row"><div><b>Show speed number</b><small>The number beside Live verified shows how fast the Command Center OS answers. Off hides it; the tooltip still tells it. This device only.</small></div><button type="button" className="dst-sw" aria-pressed={showSpeed} aria-label="Show speed number" onClick={() => setShowSpeed(!showSpeed)} /></div>
            <div className="dst-row"><div><b>Appearance</b><small>Dark is the default. Light changes the shell colours; some inner screens are still dark. This device only.</small></div><div className="dst-seg" role="group" aria-label="Appearance">{THEMES.map((t) => <button key={t.value} type="button" aria-pressed={theme === t.value} onClick={() => setTheme(t.value)}>{t.label}</button>)}</div></div>
            <div className="dst-row"><div><b>Language</b><small>Urdu turns the page right to left. Screen words stay English until they are translated. This device only.</small></div><Seg value={lang} options={LANGS.map((l) => [l.value, l.label] as const)} label="Language" set={(v) => setLang(v as "en" | "ur")} /></div>
            {rows("appearance")}</div></>}
          {shown("notifications") && <><h3>Who may interrupt you</h3><div className="dst-box">{rows("notifications")}</div></>}
          {shown("privacy") && <><h3>Tracking and read receipts</h3><div className="dst-box"><div className="dst-row"><div><b>Read receipts</b><small>The Command Center OS never tells a sender when you open their mail. There is nothing to switch on.</small></div><span>Never sent</span></div>{rows("privacy")}</div><h3>Your keys and session</h3><div className="dst-box"><div className="dst-row"><div><b>Security keys</b><small>Add or check the keys that open the Security Vault.</small></div><button type="button" className="dst-btn" onClick={() => nav?.("/dashboard/security")}>Open Security Vault</button></div><div className="dst-row"><div><b>Devices and sessions</b><small>Every device that holds a session for this account. Coming soon.</small></div><span>Coming soon</span></div></div></>}
          {shown("history") && <><h3>Every change, one click to undo</h3><div className="dst-box">{log.length === 0 ? <div className="dst-row"><div><b>No changes yet</b><small>When you change a setting on this device it shows here with its old value.</small></div></div> : <ul className="dst-hist">{log.map((c, i) => { const r = rowOf(c.key); return r ? <li key={c.at + c.key}><span><b>{r.title}</b><small> {valueWord(r, c.from)} to {valueWord(r, c.to)} · {new Date(c.at).toLocaleString()}</small></span><button type="button" className="dst-btn" onClick={() => undoChange(i)}>Undo</button></li> : null; })}</ul>}</div></>}
          {shown("drift") && <><h3>How far you are from the safe defaults</h3><div className="dst-box"><div className="dst-row"><div><b>{d.word}</b><small>{d.changed} of {d.total} settings on this device differ from the safe default.</small></div><button type="button" className="dst-btn" disabled={d.changed === 0} onClick={() => resetAll()}>Back to safe defaults</button></div>{changedRows().map((r) => <div className="dst-row" key={r.key}><div><b>{r.title}</b><small>Now {valueWord(r, readRow(r.key))}, safe default {valueWord(r, r.def)}</small></div><button type="button" className="dst-btn" onClick={() => setRow(r.key, r.def)}>Put back</button></div>)}</div></>}
          {shown("about") && <><h3>About</h3><div className="dst-box"><div className="dst-row"><div><b>Version</b><small>{VERSION_LINE}</small></div></div></div></>}
        </div>
      </div>
    </div>
  );
}
