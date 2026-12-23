/**
 * New mail alerts on Business Max (his 24 Dec 2026 04:36 word: the Lovable settings Quiet hours, Only VIPs and the new mail
 * sound must really work). The server already pushes a live "mail" event the moment an incoming mail lands (deliver_bin
 * push_mail_event); every mail query refreshes on it. This file finds the NEW incoming mail (newest unread inbox thread
 * newer than the one already seen), then asks ONE rule (mayInterrupt, equal to SQL setting_notify_rule270) whether it may
 * interrupt: a small notice on screen, and the sound only when "New mail sound" is on. Nothing leaves the browser.
 */
import { mayInterrupt, isOnText } from "@/lib/max-settings-center";

export type AlertThread = { id: string; from_address: string; from_name: string | null; subject: string; unread: boolean; last_message_at: string; snoozed_until?: string | null };
export type AlertSettings = Record<string, string | null | undefined>;
export type WorkWindow = { start: number; end: number } | null;

/** The newest unread inbox thread, or null. */
export function newestUnread(threads: AlertThread[]): AlertThread | null {
  let best: AlertThread | null = null;
  for (const t of threads) {
    if (!t.unread) continue;
    if (!best || Date.parse(t.last_message_at) > Date.parse(best.last_message_at)) best = t;
  }
  return best;
}

/** Is this a new mail compared with the last one seen? The first look only sets the starting point (no alert for old mail). */
export function isNewMail(seen: { id: string; at: number } | null, t: AlertThread | null): boolean {
  if (!seen || !t) return false;
  const at = Date.parse(t.last_message_at);
  return Number.isFinite(at) && at > seen.at;
}

export function pausedNow(v: string | null | undefined, now: number): boolean {
  if (!v) return false;
  if (v === "on") return true;
  const t = Date.parse(v);
  return Number.isFinite(t) && t > now;
}

/** Quiet hours = outside the person's own working window today (no window saved = the 9 to 5 default of the calendar). */
export function outsideWork(win: WorkWindow, minuteOfDay: number): boolean {
  if (!win) return true;
  return minuteOfDay < win.start || minuteOfDay >= win.end;
}

export function peopleList(v: string | null | undefined): string[] {
  try {
    const j = JSON.parse(v ?? "[]") as unknown;
    return Array.isArray(j) ? j.map((x) => String(x).toLowerCase()) : [];
  } catch {
    return [];
  }
}

/** The whole decision for one new mail. */
export function decideAlert(i: {
  thread: AlertThread;
  s: AlertSettings;
  now: number;
  minuteOfDay: number;
  win: WorkWindow;
  vips: Set<string>;
  recentFrom: { from: string; at: number }[];
}): { show: boolean; sound: boolean } {
  const from = i.thread.from_address.toLowerCase();
  const focusOn = (i.s["notify.focus"] ?? "off") !== "off";
  const allowed = peopleList(i.s["notify.focus_people"]).includes(from);
  const repeat = i.recentFrom.some((r) => r.from === from && i.now - r.at <= 15 * 60_000);
  const quiet = isOnText(i.s["notifications.quiet_hours"] ?? "true") && outsideWork(i.win, i.minuteOfDay);
  const show = mayInterrupt({
    security: false,
    paused: pausedNow(i.s["notify.pause_until"], i.now),
    focus: focusOn,
    allowedInFocus: allowed,
    repeat,
    repeatThrough: isOnText(i.s["notify.repeat_through"] ?? "false"),
    quietHours: quiet,
    vipOnly: isOnText(i.s["notifications.vip_only"] ?? "false"),
    vip: i.vips.has(from),
  });
  return { show, sound: show && isOnText(i.s["notify.sound"] ?? "false") };
}

/** A short, quiet two-note chime made in the browser (no file is downloaded). Silent if the browser blocks sound. */
export function chime(): void {
  try {
    const Ctx = (window.AudioContext ?? (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext) as typeof AudioContext | undefined;
    if (!Ctx) return;
    const ctx = new Ctx();
    const g = ctx.createGain();
    g.gain.value = 0.05;
    g.connect(ctx.destination);
    [880, 1320].forEach((f, n) => {
      const o = ctx.createOscillator();
      o.type = "sine";
      o.frequency.value = f;
      o.connect(g);
      o.start(ctx.currentTime + n * 0.12);
      o.stop(ctx.currentTime + n * 0.12 + 0.1);
    });
    window.setTimeout(() => void ctx.close(), 600);
  } catch {
    /* no sound allowed: the notice on screen still shows */
  }
}
