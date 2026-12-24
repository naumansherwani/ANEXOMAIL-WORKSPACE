/**
 * Business Max Settings Center: the approved demo v4 (24 Dec 2026) in real code. Server data only (SQL E270 through
 * the Rust setx doors); device settings stay in this browser. Plain words, no technology words, no mock data.
 */
import { Link } from "@tanstack/react-router";
import { useEffect, useMemo, useRef, useState } from "react";

import { MaxSwitch } from "@/components/app/settings/MaxSwitch";
import { MaxLookSettings } from "@/components/app/settings/MaxLookSettings";
import { MaxHomeCityRow, MaxTimeFormatRow } from "@/components/app/settings/MaxTimePlace";
import {
  PLACE_LINK,
  type CenterRow,
  type FullHead,
  checkClock,
  checkSettingHead,
  deviceHelp,
  deviceLabel,
  isOnText,
  listToValue,
  matchRow,
  pauseValue,
  pendingChanges,
  reasonOk,
  useCenter,
  useCenterReset,
  useCenterSave,
  useDevicePrefs,
  usePrivacyRecord,
  usePrivacyTips,
  useSignedHead,
  useTipIgnore,
  valueToList,
} from "@/lib/max-settings-center";
import { cn } from "@/lib/utils";

export const CENTER_TABS_STATIC: { tab: string; label: string }[] = [
  { tab: "personal", label: "Personal" },
  { tab: "time", label: "Time & clock" },
  { tab: "notifications", label: "Notifications" },
  { tab: "appearance", label: "Appearance" },
  { tab: "privacy", label: "Privacy" },
  { tab: "mailkey", label: "Mail security" },
  { tab: "workspace", label: "Workspace" },
  { tab: "history", label: "Time machine" },
  { tab: "health", label: "Drift & schedule" },
];

// Demo v4 classes (src/lib/max-settings-look.ts holds the rules, copied from the approved demo).
const box = "mxs-card";
const btn = "ax-press mxs-btn mxs-ghost";
const primary = "ax-press mxs-btn";

// The ONE Max switch (demo v4 .sw values); the same component is used on every Max settings page.
function Switch(props: { on: boolean; onChange: (v: boolean) => void; label: string; disabled?: boolean }) {
  return <MaxSwitch {...props} />;
}

export function MaxSettingsCenter({ tab, tabs }: { tab: string; tabs?: React.ReactNode }) {
  const center = useCenter(true);
  const save = useCenterSave();
  const [draft, setDraft] = useState<Record<string, string>>({});
  const [reason, setReason] = useState("");
  const [query, setQuery] = useState("");
  const [note, setNote] = useState<string | null>(null);
  const search = useRef<HTMLInputElement | null>(null);

  useEffect(() => {
    const on = (e: KeyboardEvent) => {
      const t = e.target as HTMLElement | null;
      if (e.key === "/" && !(t && (t.tagName === "INPUT" || t.tagName === "TEXTAREA" || t.isContentEditable))) {
        e.preventDefault();
        search.current?.focus();
      }
    };
    window.addEventListener("keydown", on);
    return () => window.removeEventListener("keydown", on);
  }, []);

  const data = center.data;
  const rows = data?.rows ?? [];
  const tabInfo = data?.tabs.find((t) => t.tab === tab);
  const pending = useMemo(() => pendingChanges(rows, draft), [rows, draft]);
  const visible = rows.filter((r) => (query ? true : r.tab === tab)).filter((r) => matchRow(r, query));
  const groups = useMemo(() => {
    const m = new Map<string, CenterRow[]>();
    for (const r of visible) {
      const k = query ? `${r.tab}:${r.group_label}` : r.group_label;
      m.set(k, [...(m.get(k) ?? []), r]);
    }
    return [...m.entries()];
  }, [visible, query]);

  const searchBox = (
    <label className="mxs-search">
      <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true"><circle cx="11" cy="11" r="7" /><path d="m20 20-3.5-3.5" /></svg>
      <input ref={search} value={query} onChange={(e) => setQuery(e.target.value)} placeholder="Find a setting" aria-label="Find a setting" />
      <kbd aria-hidden="true">/</kbd>
    </label>
  );
  if (center.isLoading || center.isError || !data?.ok) {
    return (
      <div className="min-h-0 flex-1 overflow-y-auto pb-28 pt-ax-4">
        <div className="mxs-wrap">
          <MaxSettingsHead />
          {tabs}
          <p className="mxs-empty">{center.isLoading ? "Loading your settings…" : "Data unavailable. Please try again in a moment."}</p>
        </div>
      </div>
    );
  }

  const doSave = async () => {
    if (!reasonOk(reason)) {
      setNote("Write a few words about why you changed it.");
      return;
    }
    const r = await save.mutateAsync({ changes: pending, reason }).catch((e: Error) => ({ ok: false, message: e.message }) as const);
    if (r.ok) {
      setDraft({});
      setReason("");
      setNote(`Saved. ${"count" in r ? r.count : pending.length} change${pending.length === 1 ? "" : "s"} written to your setting history.`);
    } else setNote(("message" in r && r.message) || "Not saved. Nothing was changed.");
  };

  return (
    <div className="flex min-h-0 flex-1 flex-col">
      <div className="min-h-0 flex-1 overflow-y-auto pb-28 pt-ax-4">
        <div className="mxs-wrap">
          <MaxSettingsHead />
          {searchBox}
          {tabs}
          <div className="mxs-meaning">
            <span>{query ? `Results for “${query}” in every tab` : tabInfo?.meaning ?? ""}</span>
            {tabInfo?.resettable && !query ? <ResetTab tab={tab} label={tabInfo.label} /> : null}
          </div>

          {groups.length > 0 ? (
            <section className={box} aria-label={query ? "Search results" : tabInfo?.label ?? "Settings"}>
              {groups.map(([g, list]) => (
                <div key={g}>
                  <h2 className="mxs-grp">{g.includes(":") ? `${data.tabs.find((t) => t.tab === g.split(":")[0])?.label ?? ""} · ${g.split(":")[1]}` : g}</h2>
                  {list.map((r) => (
                    <Row key={r.key} row={r} draft={draft} setDraft={setDraft} canChange={data.tabs.find((t) => t.tab === r.tab)?.can_change ?? false} />
                  ))}
                </div>
              ))}
            </section>
          ) : null}
          {query && groups.length === 0 ? <p className="mxs-empty">No setting matches “{query}”. Try another word.</p> : null}

          {tab === "appearance" && !query ? <MaxLookSettings /> : null}
          {!query ? <SignedHistory /> : null}

          {pending.length > 0 || note ? (
            <div className="sticky bottom-3 z-10 mt-4">
              <div className="mxs-savebar">
                {pending.length > 0 ? (
                  <>
                    <span className="text-[13px] font-semibold">{pending.length} change{pending.length === 1 ? "" : "s"}</span>
                    <input value={reason} onChange={(e) => setReason(e.target.value)} maxLength={500} placeholder="Why did you change it? (one line, written to your setting history)" aria-label="Why did you change it?" className="mxs-in" />
                    <button type="button" className={primary} disabled={save.isPending || !reasonOk(reason)} onClick={() => void doSave()}>
                      {save.isPending ? "Saving…" : "Save"}
                    </button>
                    <button type="button" className={btn} onClick={() => { setDraft({}); setNote(null); }}>Discard</button>
                  </>
                ) : null}
                {note ? <p role="status" className="w-full text-[13px] text-[var(--mxs-mute)]">{note}</p> : null}
              </div>
            </div>
          ) : null}
        </div>
      </div>
    </div>
  );
}

/** Demo v4 head: the page name and one line under it. */
export function MaxSettingsHead() {
  return (
    <div>
      <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Montserrat:wght@600&display=swap" precedence="default" />
      <h1 className="mxs-h1">Settings</h1>
      <p className="mxs-sub">Business Max · your own and your company&apos;s settings in one place.</p>
    </div>
  );
}

function Row({ row, draft, setDraft, canChange }: { row: CenterRow; draft: Record<string, string>; setDraft: (f: (d: Record<string, string>) => Record<string, string>) => void; canChange: boolean }) {
  if (row.key === "place.time_format") return <MaxTimeFormatRow />;
  if (row.key === "place.home_city") return <MaxHomeCityRow />;
  if (row.source === "place") {
    const p = PLACE_LINK[row.key];
    return (
      <div className="mxs-row">
        <div className="mxs-text">
          <p className="mxs-t">{p?.label ?? row.key}</p>
          <p className="mxs-d">{p?.hint}</p>
        </div>
        {p ? <Link to={p.to} className={btn}>Open</Link> : null}
      </div>
    );
  }
  if (row.source === "device") return <DeviceRow k={row.key} />;
  if (row.source === "door") return <DoorRow k={row.key} />;

  const value = draft[row.key] ?? row.value ?? row.default_value ?? "";
  const set = (v: string) => setDraft((d) => ({ ...d, [row.key]: v }));
  const changed = draft[row.key] !== undefined && draft[row.key] !== (row.value ?? "");
  return (
    <div className="mxs-row">
      <div className="mxs-text">
        <p className="mxs-t">
          {row.label}
          {changed ? <span className="mxs-changed">Changed</span> : null}
        </p>
        {row.help ? <p className="mxs-d">{row.help}</p> : null}
      </div>
      <Control row={row} value={value} set={set} disabled={!canChange} />
    </div>
  );
}

function Control({ row, value, set, disabled }: { row: CenterRow; value: string; set: (v: string) => void; disabled: boolean }) {
  if (row.rule === "pause") {
    const now = value === "on" ? "on" : value ? "until" : "off";
    return (
      <div className="flex flex-wrap items-center gap-2">
        {now === "until" ? <span className="mxs-d">Until {new Date(value).toLocaleTimeString([], { hour: "numeric", minute: "2-digit" })}</span> : null}
        <select aria-label={row.label ?? ""} disabled={disabled} value="" onChange={(e) => e.target.value && set(pauseValue(e.target.value as "off" | "1h" | "morning" | "on"))} >
          <option value="">{now === "off" ? "Not paused" : now === "on" ? "Paused" : "Paused"}</option>
          <option value="1h">For 1 hour</option>
          <option value="morning">Until 8 AM</option>
          <option value="on">Until I turn it back on</option>
          <option value="off">Turn off the pause</option>
        </select>
      </div>
    );
  }
  if (row.rule === "zones3" || row.rule === "clocks" || row.rule === "people") {
    const hint = row.rule === "zones3" ? "One per line: Europe/London Office" : row.rule === "clocks" ? "One per line: Asia/Tokyo" : "One address per line";
    return (
      <textarea
        aria-label={row.label ?? ""}
        disabled={disabled}
        defaultValue={valueToList(row.rule, value)}
        onBlur={(e) => set(listToValue(row.rule, e.target.value))}
        placeholder={hint}
        rows={3}
        className="w-full sm:w-64"
      />
    );
  }
  if (row.kind === "toggle") return <Switch on={isOnText(value)} onChange={(v) => set(v ? "true" : "false")} label={row.label ?? ""} disabled={disabled} />;
  if (row.kind === "choice" && row.options) {
    return (
      <select aria-label={row.label ?? ""} disabled={disabled} value={value} onChange={(e) => set(e.target.value)} >
        {row.options.map((o) => <option key={o.value} value={o.value}>{o.label}</option>)}
      </select>
    );
  }
  if (row.rule === "zone") {
    const zones = typeof Intl.supportedValuesOf === "function" ? Intl.supportedValuesOf("timeZone") : [];
    return (
      <select aria-label={row.label ?? ""} disabled={disabled} value={value} onChange={(e) => set(e.target.value)} className="max-w-64">
        <option value="">Use my device</option>
        {zones.map((z) => <option key={z} value={z}>{z.replace(/_/g, " ")}</option>)}
      </select>
    );
  }
  return (
    <input aria-label={row.label ?? ""} disabled={disabled} value={value} inputMode={row.kind === "number" ? "numeric" : undefined} onChange={(e) => set(e.target.value)} className="w-full sm:w-56" />
  );
}

function DeviceRow({ k }: { k: string }) {
  const [p, set] = useDevicePrefs();
  const label = deviceLabel(k) ?? k;
  let control: React.ReactNode = null;
  if (k === "device.eye_comfort") control = <Switch on={p.eye_comfort} onChange={(v) => set("eye_comfort", v)} label={label} />;
  else if (k === "device.eye_level") control = <input type="range" aria-label={label} min={10} max={90} step={10} value={p.eye_level} onChange={(e) => set("eye_level", Number(e.target.value))} />;
  else if (k === "device.eye_schedule")
    control = (
      <select aria-label={label} value={p.eye_schedule} onChange={(e) => set("eye_schedule", e.target.value as "always" | "evening")} >
        <option value="evening">7 PM to 7 AM</option>
        <option value="always">All day</option>
      </select>
    );
  else if (k === "device.grey_after_hours") control = <Switch on={p.grey_after_hours} onChange={(v) => set("grey_after_hours", v)} label={label} />;
  else if (k === "device.text_size")
    control = (
      <select aria-label={label} value={p.text_size} onChange={(e) => set("text_size", e.target.value as "small" | "normal" | "large")} >
        <option value="small">Small</option>
        <option value="normal">Normal</option>
        <option value="large">Large</option>
      </select>
    );
  else if (k === "device.transitions")
    control = (
      <select aria-label={label} value={p.transitions} onChange={(e) => set("transitions", e.target.value as "fast" | "normal" | "slow")} >
        <option value="fast">Fast</option>
        <option value="normal">Normal</option>
        <option value="slow">Slow</option>
      </select>
    );
  else if (k === "device.slim_sidebar") control = <Switch on={p.slim_sidebar} onChange={(v) => set("slim_sidebar", v)} label={label} />;
  return (
    <div className="mxs-row">
      <div className="mxs-text">
        <p className="mxs-t">{label}</p>
        <p className="mxs-d">{deviceHelp(k)} {control ? "This device only." : ""}</p>
      </div>
      {control}
    </div>
  );
}

function DoorRow({ k }: { k: string }) {
  if (k === "door.clock_check") return <ClockCheck />;
  if (k === "door.security_alerts")
    return (
      <div className="mxs-row mxs-col">
        <p className="mxs-t">Security alerts</p>
        <p className="mxs-d">Always shown, even in Focus or a pause. You can not turn them off.</p>
      </div>
    );
  if (k === "door.privacy_record") return <PrivacyRecord />;
  if (k === "door.privacy_tips") return <PrivacyTips />;
  return null;
}

function ClockCheck() {
  const [state, setState] = useState<{ ok: boolean; words: string } | null>(null);
  const [busy, setBusy] = useState(false);
  const run = async () => {
    setBusy(true);
    setState(await checkClock().catch(() => ({ ok: false, words: "The check could not run. Please try again." })));
    setBusy(false);
  };
  useEffect(() => {
    void run();
  }, []);
  return (
    <div className="mxs-row">
      <div className="mxs-text">
        <p className="mxs-t">Device clock</p>
        <p className={cn("mxs-d", state && !state.ok ? "mxs-bad" : "")}>{state?.words ?? "Checking your device clock…"}</p>
      </div>
      <button type="button" className={btn} disabled={busy} onClick={() => void run()}>Check again</button>
    </div>
  );
}

function PrivacyRecord() {
  const q = usePrivacyRecord(true);
  const rows = q.data?.rows ?? [];
  return (
    <div className="mxs-row mxs-col">
      <p className="mxs-t">Who opened your account</p>
      {q.isLoading ? <p className="mxs-d">Loading…</p> : null}
      {q.isError ? <p className="mxs-d">Data unavailable.</p> : null}
      {q.data && rows.length === 0 ? <p className="mxs-d">Nothing recorded yet.</p> : null}
      <ul className="mt-2 flex flex-col gap-1">
        {rows.slice(0, 20).map((r, i) => (
          <li key={i} className="flex flex-wrap justify-between gap-2 text-[12px]">
            <span>{r.what}{r.device ? ` · ${r.device}` : ""}</span>
            <span className="text-[var(--mxs-mute)]">{new Date(r.at).toLocaleString()}</span>
          </li>
        ))}
      </ul>
    </div>
  );
}

function PrivacyTips() {
  const q = usePrivacyTips(true);
  const ignore = useTipIgnore();
  const tips = q.data?.tips ?? [];
  return (
    <div className="mxs-row mxs-col">
      <p className="mxs-t">Privacy tips</p>
      {q.data && tips.length === 0 ? <p className="mxs-d">No tips right now. Your settings look good.</p> : null}
      {q.isError ? <p className="mxs-d">Data unavailable.</p> : null}
      <ul className="mt-2 flex flex-col gap-2">
        {tips.map((t) => (
          <li key={t.tip} className="rounded-[12px] border border-[var(--mxs-line)] p-3">
            <p className="text-[13px] font-semibold">{t.title}</p>
            <p className="mxs-d">{t.text}</p>
            <div className="mt-2 flex gap-2">
              <Link to={t.to} className={btn}>Fix it</Link>
              <button type="button" className={btn} disabled={ignore.isPending} onClick={() => ignore.mutate(t.tip)}>Not now</button>
            </div>
          </li>
        ))}
      </ul>
    </div>
  );
}

function ResetTab({ tab, label }: { tab: string; label: string }) {
  // Demo v4: "Reset this tab" is a link on the right of the meaning line; the confirm box opens under it, on this page.
  const reset = useCenterReset();
  const [preview, setPreview] = useState<{ key: string; from: string | null; to: string | null; label?: string }[] | null>(null);
  const [reason, setReason] = useState("");
  const [msg, setMsg] = useState<string | null>(null);
  useEffect(() => {
    setPreview(null);
    setMsg(null);
  }, [tab]);
  const look = async () => {
    setMsg(null);
    const r = await reset.mutateAsync({ tab, reason: "", apply: false }).catch(() => null);
    if (!r?.ok) setMsg(r?.message ?? "The check could not run.");
    else if (!r.rows || r.rows.length === 0) setMsg("Nothing to reset: this tab already uses the defaults.");
    else setPreview(r.rows as never);
  };
  const apply = async () => {
    const r = await reset.mutateAsync({ tab, reason: reason.trim() || `Reset ${label}`, apply: true }).catch(() => null);
    setPreview(null);
    setMsg(r?.ok ? "Done. This tab uses the defaults again." : r?.message ?? "Not reset. Nothing was changed.");
  };
  return (
    <>
      {!preview ? <button type="button" className="mxs-link" disabled={reset.isPending} onClick={() => void look()}>Reset this tab</button> : null}
      {preview ? (
        <div className="mxs-confirm" role="group" aria-label="Reset this tab">
          <span>Every setting of {label} goes back to its default. These go back to their default:</span>
          <ul className="list-disc pl-5 text-[12.5px] text-[var(--mxs-mute)]">
            {preview.map((p) => <li key={p.key}>{p.label ?? p.key}</li>)}
          </ul>
          <input value={reason} onChange={(e) => setReason(e.target.value)} placeholder="Why? (optional)" maxLength={500} aria-label="Why reset this tab?" className="mxs-in" />
          <div className="flex flex-wrap gap-2">
            <button type="button" className={primary} disabled={reset.isPending} onClick={() => void apply()}>Yes, reset</button>
            <button type="button" className={btn} onClick={() => setPreview(null)}>Keep it</button>
          </div>
        </div>
      ) : null}
      {msg ? <p role="status" className="basis-full text-[12.5px] text-[var(--mxs-mute)]">{msg}</p> : null}
    </>
  );
}

function SignedHistory() {
  const q = useSignedHead(true);
  const [ok, setOk] = useState<boolean | null>(null);
  const head = q.data?.head as FullHead | null | undefined;
  useEffect(() => {
    setOk(null);
    if (head && head.sig) void checkSettingHead(head).then(setOk);
  }, [head?.root, head?.sig]);
  if (!head || !head.tree_size) return null;
  return (
    <section className={cn(box, "mt-[14px] py-4")}>
      <h2 className="mxs-t">Your setting history is signed</h2>
      <p className="mxs-d mt-1">
        {head.tree_size} change{head.tree_size === 1 ? "" : "s"} recorded.{" "}
        {ok === null ? "Checking on this device…" : ok ? "Both signatures checked on this device." : "The check on this device did not pass, so no tick is shown."}
      </p>
      <Link to="/app/settings/history" className={cn(btn, "mt-3")}>Open setting history</Link>
    </section>
  );
}
