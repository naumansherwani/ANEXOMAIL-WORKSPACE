import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { decideAlert, isNewMail, newestUnread, outsideWork, pausedNow, type AlertThread } from "./max-mail-alerts";
import { openedThread } from "./mail-receipts";

const t = (id: string, from: string, at: string, unread = true): AlertThread => ({ id, from_address: from, from_name: null, subject: "s", unread, last_message_at: at });
const base = { now: Date.parse("2026-12-24T10:00:00Z"), minuteOfDay: 600, win: { start: 540, end: 1020 }, vips: new Set<string>(), recentFrom: [] };

describe("O-83: new mail alerts follow the person's own settings", () => {
  test("the newest unread thread is found, the first look gives no alert", () => {
    const a = t("a", "x@y.com", "2026-12-24T09:00:00Z"), b = t("b", "z@y.com", "2026-12-24T09:30:00Z");
    expect(newestUnread([a, b, t("c", "q@y.com", "2026-12-24T09:59:00Z", false)])?.id).toBe("b");
    expect(isNewMail(null, b)).toBe(false);
    expect(isNewMail({ id: "a", at: Date.parse(a.last_message_at) }, b)).toBe(true);
  });
  test("working hours: shown, sound only when New mail sound is on", () => {
    expect(decideAlert({ ...base, thread: t("a", "x@y.com", "x"), s: {} })).toEqual({ show: true, sound: false });
    expect(decideAlert({ ...base, thread: t("a", "x@y.com", "x"), s: { "notify.sound": "true" } })).toEqual({ show: true, sound: true });
  });
  test("quiet hours (default on) keep it silent outside work, off lets it through", () => {
    const night = { ...base, minuteOfDay: 23 * 60 };
    expect(decideAlert({ ...night, thread: t("a", "x@y.com", "x"), s: {} }).show).toBe(false);
    expect(decideAlert({ ...night, thread: t("a", "x@y.com", "x"), s: { "notifications.quiet_hours": "false" } }).show).toBe(true);
  });
  test("Only VIPs: a VIP gets through, others do not", () => {
    const s = { "notifications.vip_only": "true" };
    expect(decideAlert({ ...base, thread: t("a", "x@y.com", "x"), s }).show).toBe(false);
    expect(decideAlert({ ...base, vips: new Set(["x@y.com"]), thread: t("a", "X@y.com", "x"), s }).show).toBe(true);
  });
  test("pause and Focus with the allowed people", () => {
    expect(pausedNow("on", 0)).toBe(true);
    expect(decideAlert({ ...base, thread: t("a", "x@y.com", "x"), s: { "notify.pause_until": "on" } }).show).toBe(false);
    const focus = { "notify.focus": "work", "notify.focus_people": JSON.stringify(["boss@y.com"]) };
    expect(decideAlert({ ...base, thread: t("a", "x@y.com", "x"), s: focus }).show).toBe(false);
    expect(decideAlert({ ...base, thread: t("a", "boss@y.com", "x"), s: focus }).show).toBe(true);
    expect(outsideWork(null, 600)).toBe(true);
  });
  test("mounted only on Business Max", () => {
    const shell = readFileSync("src/components/app/AppShell.tsx", "utf8");
    expect(shell).toContain("{isMax ? <MaxMailAlerts /> : null}");
  });
});

describe("O-85: read receipts are asked once when a conversation is opened", () => {
  test("only a real mail reading address gives a conversation id", () => {
    expect(openedThread("/app/mail/inbox/8671b949-cb02-4b1a-9c1e-1234567890ab")).toBe("8671b949-cb02-4b1a-9c1e-1234567890ab");
    expect(openedThread("/app/mail/inbox")).toBeNull();
    expect(openedThread("/app/mail/inbox/not-an-id")).toBeNull();
    expect(openedThread("/app/people/8671b949-cb02-4b1a-9c1e-1234567890ab")).toBeNull();
  });
  test("the shell asks the engine on every page change", () => {
    expect(readFileSync("src/components/app/AppShell.tsx", "utf8")).toContain("useEffect(() => sendDueReceipts(pathname), [pathname]);");
  });
});
