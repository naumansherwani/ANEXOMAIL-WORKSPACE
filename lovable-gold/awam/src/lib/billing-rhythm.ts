/**
 * Business Max billing rhythm + the billing day counter of EVERY package (his 22 Dec 2026 03:46 PKT words, R1, R6, R12, row 11 P8 AW-BILL).
 *
 * R1  Max yearly area = ONE dropdown: "Every 3 months" first, "Every 6 months" second; the card price and one note line change, features stay.
 * R2  Max monthly stays intact (this file never touches the monthly key).
 * R6  The month starts on the purchase day; the billing page counts Day N of M and the days left; a Settings switch turns it off and on.
 * R8  "best value" is never written: both rhythms save exactly 25% against monthly.
 * R12 Strict alternation: after 3 months the next period must be 6, after 6 the next must be 3. The server decides (SQL E256 wall, Rust door,
 *     the Polar engine); the screen only shows the block sign and the reason, it never decides alone.
 *
 * The answer comes from the signed door billing.rhythm (Ed25519 AND ML-DSA-65, HMAC, SHA-512 seal checked by the Rust WASM kernel, see
 * answer-verify.ts PRICE_VERIFIED). A failed check shows nothing (Data unavailable), never a guessed date. Pure helpers first, hooks last.
 */
import { useQuery } from "@tanstack/react-query";
import { useCallback, useEffect, useState } from "react";

import type { ApiError } from "@/lib/api";
import { rpc } from "@/lib/rpc";

export type MaxRhythm = "quarterly" | "six_monthly";

/** The two Business Max rhythms, in his order (3 months first). Prices = 2.25x and 4.5x the monthly £125,000 (25% saving each). */
export const MAX_RHYTHMS: { id: MaxRhythm; label: string; months: number; price: number; productKey: string; note: string }[] = [
  {
    id: "quarterly",
    label: "Every 3 months",
    months: 3,
    price: 281250,
    productKey: "POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH",
    note: "Billed every 3 months · save 25% against monthly billing",
  },
  {
    id: "six_monthly",
    label: "Every 6 months",
    months: 6,
    price: 562500,
    productKey: "POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH",
    note: "Billed every 6 months · save 25% against monthly billing",
  },
];

export const MAX_MONTHLY_PRICE = 125000;

export function rhythmById(id: MaxRhythm) {
  return MAX_RHYTHMS.find((r) => r.id === id) ?? (MAX_RHYTHMS[0] as (typeof MAX_RHYTHMS)[number]);
}

/** The saving of one rhythm period against paying monthly for the same months (whole pounds). */
export function rhythmSaving(id: MaxRhythm): number {
  const r = rhythmById(id);
  return r.months * MAX_MONTHLY_PRICE - r.price;
}

export type RhythmAnswer = {
  ok: boolean;
  period?: {
    known: boolean;
    source?: "paid_period" | "subscription" | "payment";
    plan?: string | null;
    cycle?: string | null;
    renews?: boolean;
    paid_until?: string | null;
    advance_paid?: boolean;
    period_start?: string | null;
    period_end?: string | null;
    period_days?: number | null;
    day?: number | null;
    days_left?: number | null;
    month?: number | null;
    months?: number | null;
    month_days?: number | null;
    month_day?: number | null;
    month_days_left?: number | null;
  } | null;
  rhythm?: {
    has_periods: boolean;
    last_cycle: MaxRhythm | null;
    next_cycle: MaxRhythm | null;
    blocked_cycle: MaxRhythm | null;
    paid_until?: string | null;
  } | null;
  stopped?: boolean;
  /** His 22 Dec 2026 04:49 word: 5, 3, 2, 1 days before; then 3 grace days (purple, yellow, red); "stopped" = frozen from 12:00 UTC of day 3. Never closed. */
  alert?: AlertLevel;
  due_at?: string | null;
  freeze_at?: string | null;
  plan?: string | null;
  plan_ahead?: { rows: { cycle: MaxRhythm; starts: string; ends: string; amount_gbp: number; paid: boolean }[]; total_gbp: number; saving_gbp: number } | null;
  chain_ok?: boolean;
};

/** R12: is this rhythm blocked for this buyer right now? Unknown answer = not blocked on screen (the server still refuses). */
export function rhythmBlocked(a: RhythmAnswer | undefined | null, id: MaxRhythm): boolean {
  return !!a?.ok && a.rhythm?.has_periods === true && a.rhythm.blocked_cycle === id;
}

/** The plain sentence under a blocked choice. */
export function blockedNote(id: MaxRhythm): string {
  return id === "quarterly"
    ? "Your last Business Max period was 3 months, so your next period is 6 months. You can pay it now, in advance."
    : "Your last Business Max period was 6 months, so your next period is 3 months. You can pay it now, in advance.";
}

/** The first rhythm a buyer may choose (the one not blocked), so the dropdown never opens on a blocked choice. */
export function firstAllowed(a: RhythmAnswer | undefined | null): MaxRhythm {
  if (rhythmBlocked(a, "quarterly")) return "six_monthly";
  return "quarterly";
}

export type AlertLevel = "none" | "days_5" | "days_3" | "days_2" | "day_1" | "grace_1" | "grace_2" | "grace_3" | "stopped";

/** His exact popup line for a frozen workspace (22 Dec 2026 04:49). */
export const FREEZE_POPUP = "Please pay your bill and continue your services.";

const ALERT_TEXT: Record<string, string> = {
  days_5: "Your payment is due in 5 days. Pay now to keep working without a break.",
  days_3: "Your payment is due in 3 days. Pay now to keep working without a break.",
  days_2: "Your payment is due in 2 days. Pay now to keep working without a break.",
  day_1: "Your payment is due tomorrow. Pay now to keep working without a break.",
  grace_1: "Your payment is due. Grace day 1 of 3: your workspace keeps working. Pay now to continue without a break.",
  grace_2: "Grace day 2 of 3: your payment is still due. Your workspace keeps working. Pay now to continue without a break.",
  grace_3: "Last grace day: your workspace freezes at 12:00 UTC until your bill is paid. Pay now to continue your services.",
  stopped: "Your workspace is frozen until your bill is paid. Nothing is deleted and your incoming mail is kept safe. " + FREEZE_POPUP,
};

/** The freeze time in plain words, e.g. "12:00 UTC on 24 December" (only from the signed answer). */
export function freezeWords(freezeAt: string | null | undefined): string | null {
  if (!freezeAt) return null;
  const d = new Date(freezeAt);
  if (Number.isNaN(d.getTime())) return null;
  const day = new Intl.DateTimeFormat("en-GB", { day: "numeric", month: "long", timeZone: "UTC" }).format(d);
  return `12:00 UTC on ${day}`;
}

export function alertText(alert: string | undefined | null, freezeAt?: string | null): string | null {
  if (!alert || alert === "none") return null;
  if (alert === "grace_3") {
    const w = freezeWords(freezeAt);
    if (w) return `Last grace day: your workspace freezes at ${w} until your bill is paid. Pay now to continue your services.`;
  }
  return ALERT_TEXT[alert] ?? null;
}

/** His colours: grace day 1 purple, day 2 yellow, day 3 red; frozen red; the days before amber. */
export function alertTone(alert: string | undefined | null): "purple" | "yellow" | "red" | "amber" | null {
  if (!alert || alert === "none") return null;
  if (alert === "grace_1") return "purple";
  if (alert === "grace_2") return "yellow";
  if (alert === "grace_3" || alert === "stopped") return "red";
  return "amber";
}

export const TONE_CLASS: Record<"purple" | "yellow" | "red" | "amber", string> = {
  purple: "border-violet-500/50 text-violet-300",
  yellow: "border-yellow-400/60 text-yellow-300",
  red: "border-red-500/60 text-red-400",
  amber: "border-amber-500/40 text-amber-400",
};

/** "Day 12 of 31 · 19 days left" — only from real numbers; anything missing gives nothing. */
export function dayLine(p: RhythmAnswer["period"] | undefined | null): string | null {
  if (!p || !p.known) return null;
  const day = p.month_day ?? p.day;
  const of = p.month_days ?? p.period_days;
  const left = p.month_days_left ?? p.days_left;
  if (!Number.isInteger(day) || !Number.isInteger(of) || !Number.isInteger(left) || (day as number) < 1 || (of as number) < 1) return null;
  return `Day ${day} of ${of} · ${left} ${left === 1 ? "day" : "days"} left`;
}

/** "Month 2 of 6" for a period longer than one month. */
export function monthLine(p: RhythmAnswer["period"] | undefined | null): string | null {
  if (!p || !p.known || !Number.isInteger(p.month) || !Number.isInteger(p.months) || (p.months as number) < 2) return null;
  return `Month ${p.month} of ${p.months}`;
}

export function cycleWords(c: string | null | undefined): string {
  switch (c) {
    case "monthly":
      return "Monthly";
    case "yearly":
      return "Yearly";
    case "quarterly":
      return "Every 3 months";
    case "six_monthly":
      return "Every 6 months";
    default:
      return "";
  }
}

/* ── the Settings switch for the day counter (device only, instant, default ON; R6) ─────────────────────────────── */
export const DAY_COUNTER_KEY = "ax.billingdays.v1";

export function parseDayCounter(raw: string | null | undefined): boolean {
  return raw !== "off";
}

export function readDayCounter(): boolean {
  if (typeof window === "undefined") return true;
  try {
    return parseDayCounter(window.localStorage.getItem(DAY_COUNTER_KEY));
  } catch {
    return true;
  }
}

const EVT = "ax-billingdays-change";

export function useDayCounter(): [boolean, (on: boolean) => void] {
  const [on, setOn] = useState<boolean>(true);
  useEffect(() => {
    setOn(readDayCounter());
    const sync = () => setOn(readDayCounter());
    window.addEventListener(EVT, sync);
    window.addEventListener("storage", sync);
    return () => {
      window.removeEventListener(EVT, sync);
      window.removeEventListener("storage", sync);
    };
  }, []);
  const set = useCallback((v: boolean) => {
    try {
      window.localStorage.setItem(DAY_COUNTER_KEY, v ? "on" : "off");
    } catch {
      /* private window: the switch still works for this page */
    }
    setOn(v);
    window.dispatchEvent(new Event(EVT));
  }, []);
  return [on, set];
}

/* ── the signed door ─────────────────────────────────────────────────────────────────────────────────────────────── */
function deviceZone(): string {
  try {
    return Intl.DateTimeFormat().resolvedOptions().timeZone || "UTC";
  } catch {
    return "UTC";
  }
}

/** billing.rhythm, the caller's own account only. Signed-in screens only (the server answers 401 to a visitor). */
export function useBillingRhythm(enabled = true) {
  return useQuery<RhythmAnswer, ApiError>({
    queryKey: ["billing", "rhythm"],
    queryFn: () => rpc<RhythmAnswer>("billing.rhythm", { tz: deviceZone() }),
    enabled,
    retry: false,
    staleTime: 60_000,
  });
}
