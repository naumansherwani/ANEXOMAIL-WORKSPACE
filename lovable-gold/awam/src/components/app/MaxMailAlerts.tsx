/**
 * Business Max: a small notice (and the chime when "New mail sound" is on) when a NEW mail comes in, decided by the person's
 * own settings (Focus, pause, quiet hours, Only VIPs, repeat senders). Mounted once, next to MaxSkin, only on Business Max.
 */
import { useQuery } from "@tanstack/react-query";
import { useEffect, useRef } from "react";

import { useCalPrefs, workWindow } from "@/lib/calprefs";
import { type AlertThread, chime, decideAlert, isNewMail, newestUnread } from "@/lib/max-mail-alerts";
import { useCenter } from "@/lib/max-settings-center";
import { notify } from "@/lib/notify";
import { rpc } from "@/lib/rpc";

export function MaxMailAlerts() {
  const inbox = useQuery({
    queryKey: ["mail", "max-alerts"],
    queryFn: () => rpc<{ threads: AlertThread[] }>("mail.threads", { folder: "inbox" }),
    staleTime: 0,
    retry: false,
  });
  const vips = useQuery({
    queryKey: ["contacts", "max-alerts-vip"],
    queryFn: () => rpc<{ contacts: { primary_address?: string; addresses?: string[] }[] }>("contacts.list", { filter: "vip" }),
    staleTime: 5 * 60_000,
    retry: false,
  });
  const center = useCenter(true);
  const cal = useCalPrefs();
  const seen = useRef<{ id: string; at: number } | null>(null);
  const recent = useRef<{ from: string; at: number }[]>([]);

  useEffect(() => {
    const threads = inbox.data?.threads;
    if (!threads) return;
    const t = newestUnread(threads);
    if (seen.current === null) {
      // the first look only sets the starting point: old mail never rings
      seen.current = { id: t?.id ?? "", at: t ? Date.parse(t.last_message_at) : Date.now() };
      return;
    }
    if (!t || !isNewMail(seen.current, t)) return;
    seen.current = { id: t.id, at: Date.parse(t.last_message_at) };
    const now = Date.now();
    const d = new Date(now);
    const s: Record<string, string | null> = {};
    for (const r of center.data?.rows ?? []) if (r.source === "setting") s[r.key] = r.value ?? r.default_value;
    const vipSet = new Set(
      (vips.data?.contacts ?? []).flatMap((c) => [c.primary_address ?? "", ...(c.addresses ?? [])]).filter(Boolean).map((a) => a.toLowerCase()),
    );
    const r = decideAlert({ thread: t, s, now, minuteOfDay: d.getHours() * 60 + d.getMinutes(), win: workWindow(d, cal.workHours), vips: vipSet, recentFrom: recent.current });
    recent.current = [...recent.current.filter((x) => now - x.at <= 15 * 60_000), { from: t.from_address.toLowerCase(), at: now }];
    if (!r.show) return;
    notify.info(`New mail from ${t.from_name || t.from_address}`, t.subject);
    if (r.sound) chime();
  }, [inbox.data, center.data, vips.data, cal.workHours]);

  return null;
}
