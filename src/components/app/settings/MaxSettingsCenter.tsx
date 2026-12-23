/**
 * Business Max Settings Center: the approved demo v4 (24 Dec 2026) in real code. Server data only (SQL E270 through
 * the Rust setx doors); device settings stay in this browser. Plain words, no technology words, no mock data.
 */
import { Link } from "@tanstack/react-router";
import { useEffect, useMemo, useRef, useState } from "react";

import { MaxLookSettings } from "@/components/app/settings/MaxLookSettings";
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
  { tab: "ai", label: "AI settings" },
];

const box = "rounded-xl border border-border bg-card/70 p-4";
const btn = "ax-press inline-flex min-h-9 items-center justify-center rounded-lg border border-border px-3 text-[13px] font-semibold hover:bg-muted/40 disabled:opacity-50 max-lg:min-h-11";
const primary = "ax-press inline-flex min-h-9 items-center justify-center rounded-lg bg-primary px-4 text-[13px] font-semibold text-primary-foreground disabled:opacity-50 max-lg:min-h-11";

function Switch({ on, onChange, label, disabled }: { on: boolean; onChange: (v: boolean) => void; label: string; disabled?: boolean }) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={on}
      aria-label={label}
      disabled={disabled}
      onClick={() => onChange(!on)}
      className={cn("relative h-6 w-11 shrink-0 rounded-full transition-colors disabled:opacity-50", on ? "bg-primary" : "bg-muted")}
    >
      <span className={cn("absolute top-0.5 h-5 w-5 rounded-full bg-white transition-transform", on ? "translate-x-5" : "translate-x-0.5")} />
    </button>
  );
}

export function MaxSettingsCenter({ tab }: { tab: string }) {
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

  if (center.isLoading) return <p className="px-ax-5 py-ax-5 text-sm text-muted-foreground">Loading your settings…</p>;
  if (center.isError || !data?.ok) {
    return <p className="px-ax-5 py-ax-5 text-sm text-muted-foreground">Data unavailable. Please try again in a moment.</p>;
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
      <div className="min-h-0 flex-1 overflow-y-auto px-ax-5 pb-28 pt-ax-4">
        <div className="mx-auto flex max-w-3xl flex-col gap-ax-4">
          <div className="flex flex-wrap items-center gap-3">
            <p className="min-w-0 flex-1 text-sm text-muted-foreground">{query ? `Results for “${query}” in every tab` : tabInfo?.meaning ?? "Coming soon."}</p>
            <label className="relative w-full sm:w-64">
              <span className="sr-only">Find a setting</span>
              <input
                ref={search}
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder="Find a setting   /"
                className="h-9 w-full rounded-lg border border-border bg-background px-3 text-sm max-lg:h-11"
              />
            </label>
          </div>

          {tab === "ai" && !query ? (
            <section className={box}>
              <h2 className="text-sm font-semibold">AI settings</h2>
              <p className="mt-1 text-sm text-muted-foreground">Coming soon.</p>
            </section>
          ) : null}

          {groups.map(([g, list]) => (
            <section key={g} className={box}>
              <h2 className="mb-2 text-[13px] font-semibold text-muted-foreground">{g.includes(":") ? g.split(":")[1] : g}</h2>
              <div className="flex flex-col divide-y divide-border">
                {list.map((r) => (
                  <Row key={r.key} row={r} draft={draft} setDraft={setDraft} canChange={data.tabs.find((t) => t.tab === r.tab)?.can_change ?? false} />
                ))}
              </div>
            </section>
          ))}
          {query && groups.length === 0 ? <p className="text-sm text-muted-foreground">No setting matches “{query}”.</p> : null}

          {tab === "appearance" && !query ? <MaxLookSettings /> : null}
          {tabInfo?.resettable && !query ? <ResetTab tab={tab} label={tabInfo.label} /> : null}
          {!query ? <SignedHistory /> : null}
        </div>
      </div>

      {pending.length > 0 || note ? (
        <div className="sticky bottom-0 z-10 border-t border-border bg-background/95 px-ax-5 py-3 backdrop-blur">
          <div className="mx-auto flex max-w-3xl flex-wrap items-center gap-2">
            {pending.length > 0 ? (
              <>
                <span className="text-[13px] font-semibold">{pending.length} change{pending.length === 1 ? "" : "s"}</span>
                <label className="min-w-0 flex-1">
                  <span className="sr-only">Why did you change it?</span>
                  <input value={reason} onChange={(e) => setReason(e.target.value)} maxLength={500} placeholder="Why did you change it?" className="h-9 w-full rounded-lg border border-border bg-background px-3 text-sm max-lg:h-11" />
                </label>
                <button type="button" className={btn} onClick={() => { setDraft({}); setNote(null); }}>Discard</button>
                <button type="button" className={primary} disabled={save.isPending || !reasonOk(reason)} onClick={() => void doSave()}>
                  {save.isPending ? "Saving…" : "Save"}
                </button>
              </>
            ) : null}
            {note ? <p role="status" className="w-full text-[13px] text-muted-foreground">{note}</p> : null}
          </div>
        </div>
      ) : null}
    </div>
  );
}

function Row({ row, draft, setDraft, canChange }: { row: CenterRow; draft: Record<string, string>; setDraft: (f: (d: Record<string, string>) => Record<string, string>) => void; canChange: boolean }) {
  if (row.source === "place") {
    const p = PLACE_LINK[row.key];
    return (
      <div className="flex items-center justify-between gap-3 py-3">
        <div className="min-w-0">
          <p className="text-sm font-medium">{p?.label ?? row.key}</p>
          <p className="text-[12px] text-muted-foreground">{p?.hint}</p>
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
    <div className="flex flex-wrap items-center justify-between gap-3 py-3">
      <div className="min-w-0 flex-1 basis-56">
        <p className="text-sm font-medium">
          {row.label}
          {changed ? <span className="ml-2 text-[11px] font-semibold text-primary">Changed</span> : null}
        </p>
        {row.help ? <p className="text-[12px] text-muted-foreground">{row.help}</p> : null}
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
        {now === "until" ? <span className="text-[12px] text-muted-foreground">Until {new Date(value).toLocaleTimeString([], { hour: "numeric", minute: "2-digit" })}</span> : null}
        <select aria-label={row.label ?? ""} disabled={disabled} value="" onChange={(e) => e.target.value && set(pauseValue(e.target.value as "off" | "1h" | "morning" | "on"))} className="h-9 rounded-lg border border-border bg-background px-2 text-sm max-lg:h-11">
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
        className="w-full rounded-lg border border-border bg-background px-3 py-2 text-sm sm:w-64"
      />
    );
  }
  if (row.kind === "toggle") return <Switch on={isOnText(value)} onChange={(v) => set(v ? "true" : "false")} label={row.label ?? ""} disabled={disabled} />;
  if (row.kind === "choice" && row.options) {
    return (
      <select aria-label={row.label ?? ""} disabled={disabled} value={value} onChange={(e) => set(e.target.value)} className="h-9 rounded-lg border border-border bg-background px-2 text-sm max-lg:h-11">
        {row.options.map((o) => <option key={o.value} value={o.value}>{o.label}</option>)}
      </select>
    );
  }
  if (row.rule === "zone") {
    const zones = typeof Intl.supportedValuesOf === "function" ? Intl.supportedValuesOf("timeZone") : [];
    return (
      <select aria-label={row.label ?? ""} disabled={disabled} value={value} onChange={(e) => set(e.target.value)} className="h-9 max-w-64 rounded-lg border border-border bg-background px-2 text-sm max-lg:h-11">
        <option value="">Use my device</option>
        {zones.map((z) => <option key={z} value={z}>{z.replace(/_/g, " ")}</option>)}
      </select>
    );
  }
  return (
    <input aria-label={row.label ?? ""} disabled={disabled} value={value} inputMode={row.kind === "number" ? "numeric" : undefined} onChange={(e) => set(e.target.value)} className="h-9 w-full rounded-lg border border-border bg-background px-3 text-sm sm:w-56 max-lg:h-11" />
  );
}

function DeviceRow({ k }: { k: string }) {
  const [p, set] = useDevicePrefs();
  const label = deviceLabel(k) ?? k;
  let control: React.ReactNode = null;
  if (k === "device.eye_comfort") control = <Switch on={p.eye_comfort} onChange={(v) => set("eye_comfort", v)} label={label} />;
  else if (k === "device.eye_level") control = <input type="range" aria-label={label} min={10} max={90} step={10} value={p.eye_level} onChange={(e) => set("eye_level", Number(e.target.value))} className="w-40" />;
  else if (k === "device.eye_schedule")
    control = (
      <select aria-label={label} value={p.eye_schedule} onChange={(e) => set("eye_schedule", e.target.value as "always" | "evening")} className="h-9 rounded-lg border border-border bg-background px-2 text-sm max-lg:h-11">
        <option value="evening">7 PM to 7 AM</option>
        <option value="always">All day</option>
      </select>
    );
  else if (k === "device.grey_after_hours") control = <Switch on={p.grey_after_hours} onChange={(v) => set("grey_after_hours", v)} label={label} />;
  else if (k === "device.text_size")
    control = (
      <select aria-label={label} value={p.text_size} onChange={(e) => set("text_size", e.target.value as "small" | "normal" | "large")} className="h-9 rounded-lg border border-border bg-background px-2 text-sm max-lg:h-11">
        <option value="small">Small</option>
        <option value="normal">Normal</option>
        <option value="large">Large</option>
      </select>
    );
  else if (k === "device.transitions")
    control = (
      <select aria-label={label} value={p.transitions} onChange={(e) => set("transitions", e.target.value as "fast" | "normal" | "slow")} className="h-9 rounded-lg border border-border bg-background px-2 text-sm max-lg:h-11">
        <option value="fast">Fast</option>
        <option value="normal">Normal</option>
        <option value="slow">Slow</option>
      </select>
    );
  else if (k === "device.slim_sidebar") control = <Switch on={p.slim_sidebar} onChange={(v) => set("slim_sidebar", v)} label={label} />;
  return (
    <div className="flex flex-wrap items-center justify-between gap-3 py-3">
      <div className="min-w-0 flex-1 basis-56">
        <p className="text-sm font-medium">{label}</p>
        <p className="text-[12px] text-muted-foreground">{deviceHelp(k)} {control ? "This device only." : ""}</p>
      </div>
      {control}
    </div>
  );
}

function DoorRow({ k }: { k: string }) {
  if (k === "door.clock_check") return <ClockCheck />;
  if (k === "door.security_alerts")
    return (
      <div className="py-3">
        <p className="text-sm font-medium">Security alerts</p>
        <p className="text-[12px] text-muted-foreground">Always shown, even in Focus or a pause. You can not turn them off.</p>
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
    <div className="flex flex-wrap items-center justify-between gap-3 py-3">
      <div className="min-w-0 flex-1 basis-56">
        <p className="text-sm font-medium">Device clock</p>
        <p className={cn("text-[12px]", state && !state.ok ? "text-destructive" : "text-muted-foreground")}>{state?.words ?? "Checking your device clock…"}</p>
      </div>
      <button type="button" className={btn} disabled={busy} onClick={() => void run()}>Check again</button>
    </div>
  );
}

function PrivacyRecord() {
  const q = usePrivacyRecord(true);
  const rows = q.data?.rows ?? [];
  return (
    <div className="py-3">
      <p className="text-sm font-medium">Who opened your account</p>
      {q.isLoading ? <p className="text-[12px] text-muted-foreground">Loading…</p> : null}
      {q.isError ? <p className="text-[12px] text-muted-foreground">Data unavailable.</p> : null}
      {q.data && rows.length === 0 ? <p className="text-[12px] text-muted-foreground">Nothing recorded yet.</p> : null}
      <ul className="mt-2 flex flex-col gap-1">
        {rows.slice(0, 20).map((r, i) => (
          <li key={i} className="flex flex-wrap justify-between gap-2 text-[12px]">
            <span>{r.what}{r.device ? ` · ${r.device}` : ""}</span>
            <span className="text-muted-foreground">{new Date(r.at).toLocaleString()}</span>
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
    <div className="py-3">
      <p className="text-sm font-medium">Privacy tips</p>
      {q.data && tips.length === 0 ? <p className="text-[12px] text-muted-foreground">No tips right now. Your settings look good.</p> : null}
      {q.isError ? <p className="text-[12px] text-muted-foreground">Data unavailable.</p> : null}
      <ul className="mt-2 flex flex-col gap-2">
        {tips.map((t) => (
          <li key={t.tip} className="rounded-lg border border-border p-3">
            <p className="text-[13px] font-semibold">{t.title}</p>
            <p className="text-[12px] text-muted-foreground">{t.text}</p>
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
  const reset = useCenterReset();
  const [preview, setPreview] = useState<{ key: string; from: string | null; to: string | null; label?: string }[] | null>(null);
  const [reason, setReason] = useState("");
  const [msg, setMsg] = useState<string | null>(null);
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
    <section className={box}>
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h2 className="text-sm font-semibold">Reset this tab</h2>
          <p className="text-[12px] text-muted-foreground">Puts every setting of {label} back to its default. You see what changes first.</p>
        </div>
        {!preview ? <button type="button" className={btn} disabled={reset.isPending} onClick={() => void look()}>Reset this tab</button> : null}
      </div>
      {preview ? (
        <div className="mt-3 rounded-lg border border-border p-3">
          <p className="text-[13px] font-semibold">These go back to their default:</p>
          <ul className="mt-1 list-disc pl-5 text-[12px] text-muted-foreground">
            {preview.map((p) => <li key={p.key}>{p.label ?? p.key}</li>)}
          </ul>
          <input value={reason} onChange={(e) => setReason(e.target.value)} placeholder="Why? (optional)" maxLength={500} className="mt-2 h-9 w-full rounded-lg border border-border bg-background px-3 text-sm max-lg:h-11" />
          <div className="mt-2 flex gap-2">
            <button type="button" className={primary} disabled={reset.isPending} onClick={() => void apply()}>Reset</button>
            <button type="button" className={btn} onClick={() => setPreview(null)}>Cancel</button>
          </div>
        </div>
      ) : null}
      {msg ? <p role="status" className="mt-2 text-[12px] text-muted-foreground">{msg}</p> : null}
    </section>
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
    <section className={box}>
      <h2 className="text-sm font-semibold">Your setting history is signed</h2>
      <p className="mt-1 text-[12px] text-muted-foreground">
        {head.tree_size} change{head.tree_size === 1 ? "" : "s"} recorded.{" "}
        {ok === null ? "Checking on this device…" : ok ? "Both signatures checked on this device." : "The check on this device did not pass, so no tick is shown."}
      </p>
      <Link to="/app/settings/history" className={cn(btn, "mt-2")}>Open setting history</Link>
    </section>
  );
}
