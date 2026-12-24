/**
 * Business Max Settings Center (approved demo v4 of 24 Dec 2026, SQL E270, Rust setx doors).
 * Transport and pure rules only. Every value is checked by the database again (setting_save270); the screen never
 * decides alone. Device-only settings live in this browser (ax.maxdevice.v1) and are painted on <html>.
 * No Bun road: the doors are Rust only (rpc, never rpcOrRest). Awam code only; nothing of the Hub or Founder.
 */
import { forgetPhotoSettings } from "@/lib/photo-strip";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useCallback, useEffect, useState } from "react";

import { rpc } from "@/lib/rpc";

export type CenterTab = { tab: string; label: string; meaning: string; can_change: boolean; resettable: boolean };
export type CenterRow = {
  key: string;
  tab: string;
  group: number;
  group_label: string;
  source: "setting" | "device" | "place" | "door";
  rule: "def" | "zone" | "zones3" | "clocks" | "people" | "mailbox" | "pause";
  is_new: boolean;
  label: string | null;
  help: string | null;
  kind: "toggle" | "choice" | "number" | "text" | null;
  options: { value: string; label: string }[] | null;
  default_value: string | null;
  value: string | null;
  is_default: boolean;
};
export type CenterPage = { ok: boolean; tabs: CenterTab[]; rows: CenterRow[]; manager: boolean; server_ms: number; clock_allowance_ms: number };

/** The tab order of the approved demo v4 (the server sends the same order; a test keeps both equal). */
export const CENTER_TAB_ORDER = ["personal", "time", "notifications", "appearance", "privacy", "mailkey", "workspace", "history", "health"] as const;
/** His 24 Dec 2026 04:30 word: AI is a separate product and NEVER part of the awam workspace; no AI tab, ever. */
export const NO_AI_IN_AWAM = true;

/** Tabs that keep their own page (the page already exists and is GREEN); the center links to it. */
export const OWN_PAGE: Record<string, string> = {
  mailkey: "/app/settings/mailkey",
  history: "/app/settings/history",
  health: "/app/settings/health",
};

/** Rows that live on another page of the workspace: one short way there, never a copy of that page. */
export const PLACE_LINK: Record<string, { label: string; to: string; hint: string }> = {
  "place.photo": { label: "Your photo", to: "/app/account", hint: "Change it on your Account page." },
  "place.language": { label: "Language", to: "/app/account", hint: "The language of the workspace is set on your Account page." },
  "place.home_city": { label: "Home city", to: "/app/calendar", hint: "Your home city is chosen in the calendar." },
  "place.time_format": { label: "Time format", to: "/app/calendar", hint: "Automatic, 12 hour or 24 hour, in the calendar." },
  "place.working_hours": { label: "Working hours", to: "/app/calendar", hint: "Your working days and hours, in the calendar." },
  "place.key_directory": { label: "Mail key and key directory", to: "/app/settings/mailkey", hint: "Your key and who may find it." },
  "place.company_footer": { label: "Company footer", to: "/app/settings/mailkey", hint: "The footer added to every company mail." },
  "place.setting_history": { label: "Setting history", to: "/app/settings/history", hint: "Every change, and a way back." },
  "place.safe_defaults": { label: "Safe defaults", to: "/app/settings/health", hint: "Settings that differ from the safe choice." },
  "place.scheduled_changes": { label: "Scheduled changes", to: "/app/settings/health", hint: "Changes waiting for their time, with Cancel." },
};

// ---------------------------------------------------------------------------------------------------------------
// Pure rules
// ---------------------------------------------------------------------------------------------------------------
export const isOnText = (v: string | null | undefined) => typeof v === "string" && /^(true|on|1|yes)$/i.test(v.trim());

/** "/" search: label, help and group, case and accents ignored. An empty search shows everything. */
export function matchRow(row: Pick<CenterRow, "label" | "help" | "group_label" | "key">, query: string): boolean {
  const q = fold(query);
  if (!q) return true;
  const hay = fold(`${row.label ?? ""} ${row.help ?? ""} ${row.group_label} ${deviceLabel(row.key) ?? ""} ${PLACE_LINK[row.key]?.label ?? ""}`);
  return q.split(/\s+/).every((w) => hay.includes(w));
}
function fold(s: string) {
  return s.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
}

/** The changes waiting to be saved: only a value that differs from what the server holds. */
export function pendingChanges(rows: CenterRow[], draft: Record<string, string>): { key: string; value: string }[] {
  const byKey = new Map(rows.map((r) => [r.key, r]));
  return Object.entries(draft)
    .filter(([k, v]) => byKey.has(k) && byKey.get(k)?.source === "setting" && (byKey.get(k)?.value ?? "") !== v)
    .map(([key, value]) => ({ key, value }));
}

/** A reason is needed for every save, 3 to 500 characters (the database refuses anything else too). */
export function reasonOk(reason: string): boolean {
  const r = reason.replace(/\s+/g, " ").trim();
  return r.length >= 3 && r.length <= 500;
}

/** The device clock against the server clock. Signed answers need it within two minutes. */
export function clockState(serverMs: number, sentAt: number, gotAt: number, allowanceMs = 120000) {
  const mid = sentAt + (gotAt - sentAt) / 2;
  const drift = Math.round(mid - serverMs);
  return { driftMs: drift, ok: Math.abs(drift) <= allowanceMs, words: clockWords(drift, allowanceMs) };
}
export function clockWords(driftMs: number, allowanceMs = 120000): string {
  const s = Math.round(Math.abs(driftMs) / 1000);
  if (Math.abs(driftMs) <= 2000) return "Your device clock is right.";
  const amount = s < 120 ? `${s} seconds` : `${Math.round(s / 60)} minutes`;
  const way = driftMs > 0 ? "ahead" : "behind";
  return Math.abs(driftMs) <= allowanceMs
    ? `Your device clock is ${amount} ${way}. That is fine.`
    : `Your device clock is ${amount} ${way}. Set it to automatic, or some pages will show Data unavailable.`;
}

/** List rules: what a person types (one per line) to the JSON the database checks, and back. */
export function listToValue(rule: CenterRow["rule"], text: string): string {
  const lines = text.split(/\n|,/).map((l) => l.trim()).filter(Boolean);
  if (rule === "zones3") {
    return JSON.stringify(
      text.split("\n").map((l) => l.trim()).filter(Boolean).map((l) => {
        const [zone, ...label] = l.split(/\s+/);
        return { zone, label: label.join(" ").slice(0, 12) };
      }),
    );
  }
  return JSON.stringify(rule === "people" ? lines.map((x) => x.toLowerCase()) : lines);
}
export function valueToList(rule: CenterRow["rule"], value: string | null): string {
  try {
    const j = JSON.parse(value ?? "[]") as unknown;
    if (!Array.isArray(j)) return "";
    if (rule === "zones3") return j.map((e) => `${(e as { zone?: string }).zone ?? ""} ${(e as { label?: string }).label ?? ""}`.trim()).join("\n");
    return j.map((e) => String(e)).join("\n");
  } catch {
    return "";
  }
}

/** Pause: the choices of the demo (1 hour, until tomorrow 8 AM, until I turn it back on) to the value the database takes. */
export function pauseValue(choice: "off" | "1h" | "morning" | "on", now = new Date()): string {
  if (choice === "off") return "";
  if (choice === "on") return "on";
  const t = new Date(now);
  if (choice === "1h") t.setTime(t.getTime() + 3600_000);
  else {
    t.setDate(t.getDate() + 1);
    t.setHours(8, 0, 0, 0);
    if (t.getTime() - now.getTime() > 24 * 3600_000) t.setTime(now.getTime() + 24 * 3600_000 - 60_000);
  }
  t.setSeconds(0, 0);
  return t.toISOString().replace(/\.\d{3}Z$/, "Z");
}

/** The interrupt rule, the same as setting_notify_rule270 in SQL (a test proves both over all 256 cases). */
export function mayInterrupt(i: {
  security: boolean;
  paused: boolean;
  focus: boolean;
  allowedInFocus: boolean;
  repeat: boolean;
  repeatThrough: boolean;
  quietHours: boolean;
  vipOnly: boolean;
  vip?: boolean;
}): boolean {
  if (i.security) return true;
  if (i.paused) return false;
  if (i.focus) return i.allowedInFocus || (i.repeat && i.repeatThrough);
  if (i.quietHours) return false;
  if (i.vipOnly) return Boolean(i.vip);
  return true;
}

// ---------------------------------------------------------------------------------------------------------------
// Device-only settings (this browser), painted on <html>; a damaged value falls back to the default
// ---------------------------------------------------------------------------------------------------------------
export const DEVICE_KEY = "ax.maxdevice.v1";
export type DevicePrefs = {
  eye_comfort: boolean;
  eye_level: number;
  eye_schedule: "always" | "evening";
  grey_after_hours: boolean;
  text_size: "small" | "normal" | "large";
  transitions: "fast" | "normal" | "slow";
  slim_sidebar: boolean;
};
export const DEVICE_DEFAULTS: DevicePrefs = {
  eye_comfort: false,
  eye_level: 40,
  eye_schedule: "evening",
  grey_after_hours: false,
  text_size: "normal",
  transitions: "normal",
  slim_sidebar: false,
};
const DEVICE_WORDS: Record<string, { label: string; help: string }> = {
  "device.eye_comfort": { label: "Eye comfort", help: "A warm tint that is easier on the eyes in the evening." },
  "device.eye_level": { label: "Warmth", help: "How warm the tint is." },
  "device.eye_schedule": { label: "When", help: "All day, or from 7 PM to 7 AM." },
  "device.grey_after_hours": { label: "Grey after hours", help: "The workspace turns grey outside 8 AM to 8 PM, to help you stop." },
  "device.text_size": { label: "Text size", help: "Smaller or larger text on this device." },
  "device.transitions": { label: "Animation speed", help: "How fast panels open and close." },
  "device.slim_sidebar": { label: "Slim sidebar", help: "Icons only in the side menu, more room for your work." },
  "device.running_light": { label: "Running light on the top line", help: "Switch it in Business Max look below." },
  "device.icon_tiles": { label: "Coloured icon tiles", help: "Switch it in Business Max look below." },
};
export const deviceLabel = (key: string) => DEVICE_WORDS[key]?.label ?? null;
export const deviceHelp = (key: string) => DEVICE_WORDS[key]?.help ?? null;

export function parseDevice(raw: string | null | undefined): DevicePrefs {
  try {
    const j = JSON.parse(raw ?? "{}") as Partial<Record<keyof DevicePrefs, unknown>>;
    const pick = <K extends keyof DevicePrefs>(k: K, ok: (v: unknown) => boolean): DevicePrefs[K] =>
      (ok(j[k]) ? j[k] : DEVICE_DEFAULTS[k]) as DevicePrefs[K];
    return {
      eye_comfort: pick("eye_comfort", (v) => typeof v === "boolean"),
      eye_level: pick("eye_level", (v) => typeof v === "number" && v >= 10 && v <= 90),
      eye_schedule: pick("eye_schedule", (v) => v === "always" || v === "evening"),
      grey_after_hours: pick("grey_after_hours", (v) => typeof v === "boolean"),
      text_size: pick("text_size", (v) => v === "small" || v === "normal" || v === "large"),
      transitions: pick("transitions", (v) => v === "fast" || v === "normal" || v === "slow"),
      slim_sidebar: pick("slim_sidebar", (v) => typeof v === "boolean"),
    };
  } catch {
    return { ...DEVICE_DEFAULTS };
  }
}

/** Which attributes go on <html> at a given hour. Only a change from the default is painted. */
export function deviceAttrs(p: DevicePrefs, hour: number): Record<string, string | null> {
  const evening = hour >= 19 || hour < 7;
  const afterHours = hour >= 20 || hour < 8;
  return {
    "data-ax-eye": p.eye_comfort && (p.eye_schedule === "always" || evening) ? String(Math.round(p.eye_level / 10) * 10) : null,
    "data-ax-grey": p.grey_after_hours && afterHours ? "on" : null,
    "data-ax-textsize": p.text_size === "normal" ? null : p.text_size,
    "data-ax-speed": p.transitions === "normal" ? null : p.transitions,
    "data-ax-slim": p.slim_sidebar ? "on" : null,
  };
}

export function readDevice(): DevicePrefs {
  try {
    return parseDevice(localStorage.getItem(DEVICE_KEY));
  } catch {
    return { ...DEVICE_DEFAULTS };
  }
}
export function paintDevice(p: DevicePrefs, el: HTMLElement = document.documentElement, hour = new Date().getHours()) {
  for (const [k, v] of Object.entries(deviceAttrs(p, hour))) {
    if (v === null) el.removeAttribute(k);
    else el.setAttribute(k, v);
  }
}
export function useDevicePrefs() {
  const [p, setP] = useState<DevicePrefs>(() => (typeof window === "undefined" ? { ...DEVICE_DEFAULTS } : readDevice()));
  useEffect(() => {
    paintDevice(p);
    const t = window.setInterval(() => paintDevice(p), 60_000);
    return () => window.clearInterval(t);
  }, [p]);
  const set = useCallback(<K extends keyof DevicePrefs>(k: K, v: DevicePrefs[K]) => {
    setP((old) => {
      const next = { ...old, [k]: v };
      try {
        localStorage.setItem(DEVICE_KEY, JSON.stringify(next));
      } catch {
        /* private window: the change still applies to this page */
      }
      return next;
    });
  }, []);
  return [p, set] as const;
}

/** CSS of the device settings, scoped to the Max look only (body[data-axplan=business_max]). */
export const DEVICE_CSS = `
html[data-ax-eye] body[data-axplan="business_max"]::after{content:"";position:fixed;inset:0;pointer-events:none;z-index:2147483000;background:rgba(255,150,60,var(--ax-eye-a,.12));mix-blend-mode:multiply}
html[data-ax-eye="10"]{--ax-eye-a:.04}html[data-ax-eye="20"]{--ax-eye-a:.07}html[data-ax-eye="30"]{--ax-eye-a:.1}html[data-ax-eye="40"]{--ax-eye-a:.13}html[data-ax-eye="50"]{--ax-eye-a:.16}html[data-ax-eye="60"]{--ax-eye-a:.19}html[data-ax-eye="70"]{--ax-eye-a:.22}html[data-ax-eye="80"]{--ax-eye-a:.25}html[data-ax-eye="90"]{--ax-eye-a:.28}
html[data-ax-grey="on"] body[data-axplan="business_max"]{filter:grayscale(1)}
html[data-ax-textsize="small"] body[data-axplan="business_max"]{font-size:13px}
html[data-ax-textsize="large"] body[data-axplan="business_max"]{font-size:16px}
html[data-ax-speed="fast"] body[data-axplan="business_max"] *{transition-duration:90ms!important}
html[data-ax-speed="slow"] body[data-axplan="business_max"] *{transition-duration:420ms!important}
html[data-ax-slim="on"] body[data-axplan="business_max"] [data-ax-rail]{width:3.5rem!important}
html[data-ax-slim="on"] body[data-axplan="business_max"] [data-ax-rail] a{justify-content:center;padding-left:.5rem;padding-right:.5rem}
html[data-ax-slim="on"] body[data-axplan="business_max"] [data-ax-rail] a > span.truncate{display:none}
`;

// ---------------------------------------------------------------------------------------------------------------
// Doors (Rust only)
// ---------------------------------------------------------------------------------------------------------------
export function useCenter(enabled: boolean) {
  return useQuery({ queryKey: ["max-center"], queryFn: () => rpc<CenterPage>("settings.center"), enabled, staleTime: 15_000 });
}
export function useCenterSave() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (v: { changes: { key: string; value: string }[]; reason: string }) =>
      rpc<{ ok: boolean; count: number; last_seq: number | null; message?: string; error?: string; key?: string }>("settings.centerSave", v),
    onSuccess: () => {
      forgetPhotoSettings();
      return qc.invalidateQueries({ queryKey: ["max-center"] });
    },
  });
}
export function useCenterReset() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (v: { tab: string; reason: string; apply: boolean }) =>
      rpc<{ ok: boolean; applied: boolean; rows: { key: string; from: string | null; to: string | null }[] | null; message?: string }>("settings.centerReset", v),
    onSuccess: (r) => {
      if (r.applied) void qc.invalidateQueries({ queryKey: ["max-center"] });
    },
  });
}
export type PrivacyRow = { at: string; who: string; kind: string; what: string; device: string | null };
export function usePrivacyRecord(enabled: boolean) {
  return useQuery({ queryKey: ["max-privacy-record"], queryFn: () => rpc<{ ok: boolean; complete: boolean; rows: PrivacyRow[] }>("settings.privacyRecord"), enabled });
}
export type PrivacyTip = { tip: string; title: string; text: string; to: string };
export function usePrivacyTips(enabled: boolean) {
  return useQuery({ queryKey: ["max-privacy-tips"], queryFn: () => rpc<{ ok: boolean; tips: PrivacyTip[] }>("settings.privacyTips"), enabled });
}
export function useTipIgnore() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (tip: string) => rpc<{ ok: boolean; stopped: boolean }>("settings.tipIgnore", { tip }),
    onSuccess: () => qc.invalidateQueries({ queryKey: ["max-privacy-tips"] }),
  });
}
export async function checkClock(): Promise<ReturnType<typeof clockState>> {
  const sent = Date.now();
  const r = await rpc<{ server_ms: number; clock_allowance_ms: number }>("settings.clock");
  return clockState(r.server_ms, sent, Date.now(), r.clock_allowance_ms);
}
export type SignedHead = { tree_size: number; root?: string; text?: string; sig?: string | null } | null;
export function useSignedHead(enabled: boolean) {
  return useQuery({ queryKey: ["max-setting-head"], queryFn: () => rpc<{ head: SignedHead }>("settings.head"), enabled, staleTime: 30_000 });
}

// ---------------------------------------------------------------------------------------------------------------
// The signed head of a person's setting history, checked on this device (kernel answer@1, method STATEMENT)
// ---------------------------------------------------------------------------------------------------------------
export const SETTING_HEAD_DOMAIN = "anexomail-setting-head-v1";
export const SETTING_HEAD_PATH = "/settings/head";
export type FullHead = { tree_size: number; root: string; last512: string; text: string; sig: string; nonce: string; path: string };

export function settingHeadText(size: number, root: string, last512: string): string {
  return `${SETTING_HEAD_DOMAIN}\n${size}\n${root}\n${last512}`;
}

/** Both signatures of the head, the text rebuilt by the device, the time taken from inside the signature. */
export function settingHeadOk(
  k: { answerVerify: (a: { edPub: Uint8Array; pqPub: Uint8Array; method: string; path: string; nonce: string; nowS: number; skewS: number; body: Uint8Array; header: string }) => number },
  keys: { edPub: Uint8Array; pqPub: Uint8Array },
  h: FullHead,
): boolean {
  if (!/^[0-9a-f]{64}$/.test(h.root) || !/^[0-9a-f]{128}$/.test(h.last512) || h.nonce !== h.root.slice(0, 32) || h.path !== SETTING_HEAD_PATH) return false;
  if (h.text !== settingHeadText(h.tree_size, h.root, h.last512)) return false;
  const parts = h.sig.split(".");
  if (parts.length !== 5 || !Number.isFinite(Number(parts[2]))) return false;
  return k.answerVerify({ edPub: keys.edPub, pqPub: keys.pqPub, method: "STATEMENT", path: SETTING_HEAD_PATH, nonce: h.nonce, nowS: Number(parts[2]), skewS: 1, body: new TextEncoder().encode(h.text), header: h.sig }) === 0;
}

export async function checkSettingHead(h: FullHead): Promise<boolean> {
  try {
    const [{ getKernel }, { statementKeys }] = await Promise.all([import("@/lib/kernel/boot"), import("@/lib/answer-verify")]);
    const [k, keys] = await Promise.all([getKernel(), statementKeys()]);
    if (!k || !keys) return false;
    return settingHeadOk(k as never, keys, h);
  } catch {
    return false;
  }
}
