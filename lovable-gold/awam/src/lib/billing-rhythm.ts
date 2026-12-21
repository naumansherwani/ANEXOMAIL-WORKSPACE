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
  alert?: "none" | "days_14" | "days_7" | "days_3" | "day_1" | "stopped";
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

const ALERT_TEXT: Record<string, string> = {
  days_14: "Your paid period ends in 14 days. Pay the next period to keep working without a break.",
  days_7: "Your paid period ends in 7 days. Pay the next period to keep working without a break.",
  days_3: "Your paid period ends in 3 days. Pay the next period to keep working without a break.",
  day_1: "Your paid period ends tomorrow. Pay the next period to keep working without a break.",
  stopped: "Your paid period has ended, so your workspace is paused. Your mail is kept safe. Pay the next period to open it again.",
};

export function alertText(alert: string | undefined | null): string | null {
  return alert && alert !== "none" ? (ALERT_TEXT[alert] ?? null) : null;
}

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
