/**
 * Phase 23 — Settings Center (transport only).
 *
 * NO DUPLICATE: validation, policy resolution, blast-radius math, version
 * history, scheduled apply aur auto-rollback sab server par (Server 2 -> Supabase 4).
 * NO MOCK: endpoint missing = honest "not wired" state.
 * AI LOCK: "Explain this setting" ka text Leo se aata hai, lekin woh sirf
 * ai.anexomail.com / founder surface par visible hota hai.
 */

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";

import type { ApiError } from "@/lib/api";
import { rpc, rpcOrRest } from "@/lib/rpc";

export type Scope = "personal" | "workspace" | "appearance" | "notifications" | "privacy" | "ai";

export type SettingKind = "toggle" | "choice" | "number" | "text";

export type Setting = {
  key: string;
  scope: Scope;
  label: string;
  help: string;
  kind: SettingKind;
  value: string | number | boolean | null;
  default_value: string | number | boolean | null;
  options: { value: string; label: string }[] | null;
  /** Org policy is winning — user cannot change it. */
  locked_by_policy: string | null;
  /** Server-side recommendation drift: how far this is from the safe baseline. */
  drift: "aligned" | "loose" | "risky" | null;
  updated_at: string | null;
  updated_by: string | null;
};

export type SettingVersion = {
  id: string;
  key: string;
  from_value: string | null;
  to_value: string | null;
  changed_by: string;
  changed_at: string;
  reason: string | null;
  reverted: boolean;
};

export type BlastRadius = {
  key: string;
  members_affected: number;
  mailboxes_affected: number;
  automations_affected: number;
  severity: "low" | "medium" | "high";
  breaks: string[];
  reversible: boolean;
};

export type Explanation = {
  key: string;
  plain: string;
  example: string;
  tradeoff: string | null;
  source: "leo" | "server";
};

export type DriftReport = {
  score: number;
  aligned: number;
  loose: number;
  risky: number;
  items: { key: string; label: string; drift: "loose" | "risky"; recommended: string }[];
};

export type ScheduledChange = {
  id: string;
  key: string;
  to_value: string;
  apply_at: string;
  auto_rollback_minutes: number | null;
  state: "scheduled" | "applied" | "rolled_back" | "cancelled";
  requested_by: string;
};

export type FounderSettings = {
  tenants: number;
  changes_24h: number;
  reverts_7d: number;
  risky_tenants: { tenant: string; risky: number; score: number }[];
  most_changed: { key: string; changes: number }[];
  pending_scheduled: number;
};

// 24 Dec 2026 (his word "YEH BUN SE HATA DO RULE 52 KI ADVANCE TECHNOLOGY PE LE JAO"): every awam settings door is answered ONLY by the Rust setx engine
// (signed settings. area, WebTransport first, signed HTTP/3 fallback, checked by the Rust WASM kernel); the old Bun road is never asked, on any package.
// The path stays as the name of the screen's request for the error panel only.
const get = <T>(procedure: string, _path: string, input?: unknown) => rpc<T>(procedure, input);
const post = <T>(procedure: string, _path: string, body: unknown) => rpc<T>(procedure, body);
// The founder overview is founder code and keeps its own road (never mixed with awam).
const founderGet = <T>(procedure: string, path: string, input?: unknown) => rpcOrRest<T>(procedure, { path }, input);

export function useSettings(scope: Scope) {
  return useQuery<{ settings: Setting[] }, ApiError>({
    queryKey: ["settings", scope],
    queryFn: () => get<{ settings: Setting[] }>("settings.list", `/api/settings/${scope}`, { scope }),
    retry: false,
  });
}

/** Feature 3 — blast radius: save se PEHLE sach. */
export function useBlastRadius(key: string | null) {
  return useQuery<BlastRadius, ApiError>({
    queryKey: ["settings", "blast", key],
    queryFn: () =>
      get<BlastRadius>("settings.blastRadius", `/api/settings/blast-radius?key=${key!}`),
    enabled: Boolean(key),
    retry: false,
  });
}

/** Feature 2 — Explain this setting (Leo, plain language + real example). */
export function useExplain(key: string | null) {
  return useQuery<Explanation, ApiError>({
    queryKey: ["settings", "explain", key],
    queryFn: () => get<Explanation>("settings.explain", `/api/settings/explain?key=${key!}`, { key }),
    enabled: Boolean(key),
    retry: false,
  });
}

export function useSaveSetting() {
  const qc = useQueryClient();
  return useMutation<
    Setting,
    ApiError,
    { key: string; value: string | number | boolean; reason?: string }
  >({
    mutationFn: (body) => post("settings.save", "/api/settings/save", body),
    // Foran dikhe (pehle 2–3 second purani halat dikhti thi, doosra click ulta kaam karta tha). Fail => wapas.
    onMutate: async (body) => {
      await qc.cancelQueries({ queryKey: ["settings"] });
      const before = qc.getQueriesData<{ settings: Setting[] }>({ queryKey: ["settings"] });
      for (const [key, data] of before) {
        if (!data?.settings) continue;
        qc.setQueryData(key, {
          ...data,
          settings: data.settings.map((x) =>
            x.key === body.key ? { ...x, value: body.value } : x,
          ),
        });
      }
      return { before };
    },
    onError: (_e, _body, ctx) => {
      const c = ctx as { before?: [readonly unknown[], unknown][] } | undefined;
      for (const [key, data] of c?.before ?? []) qc.setQueryData(key, data);
    },
    onSettled: () => void qc.invalidateQueries({ queryKey: ["settings"] }),
  });
}

/** Feature 1 — Time Machine: har change ka version + one-click revert. */
export function useSettingHistory(key?: string, enabled = true) {
  return useQuery<{ versions: SettingVersion[] }, ApiError>({
    queryKey: ["settings", "history", key ?? "all"],
    queryFn: () =>
      get<{ versions: SettingVersion[] }>(
        "settings.history",
        key ? `/api/settings/history?key=${key}` : "/api/settings/history",
        key ? { key } : {},
      ),
    enabled,
    retry: false,
  });
}

export function useRevertSetting() {
  const qc = useQueryClient();
  return useMutation<Setting, ApiError, { version_id: string }>({
    mutationFn: (body) => post("settings.revert", "/api/settings/revert", body),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["settings"] }),
  });
}

/** Feature 4 — drift baseline: recommended vs yours, ek score. */
export function useDrift() {
  return useQuery<DriftReport, ApiError>({
    queryKey: ["settings", "drift"],
    queryFn: () => get<DriftReport>("settings.drift", "/api/settings/drift"),
    retry: false,
  });
}

/** Feature 5 — scheduled change + auto-rollback agar kuch tootay. */
export function useScheduled() {
  return useQuery<{ changes: ScheduledChange[] }, ApiError>({
    queryKey: ["settings", "scheduled"],
    queryFn: () =>
      get<{ changes: ScheduledChange[] }>("settings.scheduled", "/api/settings/scheduled"),
    retry: false,
  });
}

export function useScheduleChange() {
  const qc = useQueryClient();
  return useMutation<
    ScheduledChange,
    ApiError,
    { key: string; to_value: string; apply_at: string; auto_rollback_minutes?: number }
  >({
    mutationFn: (body) => post("settings.schedule", "/api/settings/schedule", body),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["settings", "scheduled"] }),
  });
}

/** Cancel one scheduled change (every package; the Rust door settings.scheduleCancel, owner only, never the old road). */
export function useScheduleCancel() {
  const qc = useQueryClient();
  return useMutation<{ ok: boolean }, ApiError, string>({
    mutationFn: (id) => rpc<{ ok: boolean }>("settings.scheduleCancel", { id }),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["settings", "scheduled"] }),
  });
}

/** Feature 6 — dry run: kuch save karne se pehle simulate karo, koi write nahi. */
export function useSimulate() {
  return useMutation<
    { ok: boolean; warnings: string[]; blast: BlastRadius | null },
    ApiError,
    { key: string; value: string | number | boolean }
  >({
    mutationFn: (body) => post("settings.simulate", "/api/settings/simulate", body),
  });
}

export function useFounderSettings() {
  return useQuery<FounderSettings, ApiError>({
    queryKey: ["founder", "settings"],
    queryFn: () =>
      founderGet<FounderSettings>("founderSettings.overview", "/api/founder/settings/overview"),
    retry: false,
  });
}

/** Toggle ki asli halat. Server value text mein bhejta hai ("true" / "false") — `!"false"` false hota tha, is liye
 *  koi bhi band toggle kabhi ON nahi hota tha (20 Oct 2026 Basic audit). */
export const isOn = (v: Setting["value"]) =>
  v === true || v === 1 || (typeof v === "string" && /^(true|on|1|yes)$/i.test(v.trim()));

export const shortValue = (v: Setting["value"]) =>
  v === null
    ? "—"
    : typeof v === "boolean" || (typeof v === "string" && /^(true|false)$/i.test(v.trim()))
      ? isOn(v)
        ? "On"
        : "Off"
      : String(v);

/**
 * Setting ki value insani zuban mein (key dekh kar). Pehle "Retention window" sirf "0" dikhata tha — kisi ko samajh nahi aata
 * ke 0 ka matlab kya hai. Retention: 0 = "Keep forever (nothing is deleted automatically)", N = "N days".
 */
export function describeValue(setting: Pick<Setting, "key" | "value">): string {
  const n = typeof setting.value === "string" ? Number(setting.value.trim()) : setting.value;
  if (/retention/i.test(setting.key) && typeof n === "number" && Number.isFinite(n)) {
    return n <= 0
      ? "Keep forever — nothing is deleted automatically"
      : `${n} day${n === 1 ? "" : "s"} then permanently deleted`;
  }
  return shortValue(setting.value);
}

/** "Bahar ki tasveerein khud na kholo" (tracking pixel). Default ON; sirf user ne khud band kiya ho to OFF. */
export function useBlockRemoteImages(): boolean {
  const q = useSettings("privacy");
  const row = q.data?.settings.find((x) => x.key === "privacy.link_tracking");
  return row ? isOn(row.value) : true;
}
