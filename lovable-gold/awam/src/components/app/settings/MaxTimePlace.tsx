/**
 * Business Max Settings Center, Time & clock (his 24 Dec 2026 05:55 word): 12 hour or 24 hour right here, and the city and area
 * found by themselves. The time is the device's own clock; the city comes from the device's time zone, or from Detect, which asks
 * the browser once and picks the nearest city ON THIS DEVICE (the exact position is never sent and never stored).
 */
import { useEffect, useState } from "react";

import { useCalPrefs, useSaveCalPrefs } from "@/lib/calprefs";
import { detectPlace, gmtOffset, timePreview } from "@/lib/max-time-place";
import { nearestPlace, placeLabel, type Place } from "@/lib/places";
import { use12h, useClockPref, type ClockPref } from "@/lib/timeFormat";

function useNow(ms = 15_000): Date {
  const [now, setNow] = useState(() => new Date());
  useEffect(() => {
    const t = window.setInterval(() => setNow(new Date()), ms);
    return () => window.clearInterval(t);
  }, [ms]);
  return now;
}

function deviceZone(): string {
  try {
    return Intl.DateTimeFormat().resolvedOptions().timeZone || "";
  } catch {
    return "";
  }
}

export function MaxTimeFormatRow() {
  const [pref, setPref] = useClockPref();
  const now = useNow();
  const shown = timePreview(now, use12h(pref));
  return (
    <div className="mxs-row">
      <div className="mxs-text">
        <p className="mxs-t">Time format</p>
        <p className="mxs-d">
          Right now: <b>{shown}</b>. Your clocks, calendar and mail times follow this, on every device you sign in on.
        </p>
      </div>
      <select aria-label="Time format" value={pref} onChange={(e) => setPref(e.target.value as ClockPref)}>
        <option value="auto">Automatic (my country)</option>
        <option value="12">12 hour (3:30 PM)</option>
        <option value="24">24 hour (15:30)</option>
      </select>
    </div>
  );
}

export function MaxHomeCityRow() {
  const prefs = useCalPrefs();
  const save = useSaveCalPrefs();
  const now = useNow(60_000);
  const zone = deviceZone();
  const here = detectPlace(zone, prefs.home ?? null);
  const device = detectPlace(zone, null);
  const [busy, setBusy] = useState(false);
  const [note, setNote] = useState<string | null>(null);

  const keep = (p: Place) =>
    save.mutate({ home: p }, { onSuccess: () => setNote(`${placeLabel(p)} saved as your city.`), onError: () => setNote("Could not save. Please try again.") });

  const detect = () => {
    setNote(null);
    if (!("geolocation" in navigator)) {
      setNote("This browser can not find your city. Your time zone city is used.");
      return;
    }
    setBusy(true);
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        setBusy(false);
        const n = nearestPlace(pos.coords.latitude, pos.coords.longitude);
        if (n) keep(n.place);
        else setNote("Could not work out a city. Your time zone city is used.");
      },
      (err) => {
        setBusy(false);
        setNote(err.code === 1 ? "Location is blocked for this site. Your time zone city is used." : "Could not find your city. Your time zone city is used.");
      },
      { enableHighAccuracy: false, timeout: 12_000, maximumAge: 10 * 60_000 },
    );
  };

  const where = here.city ? `${here.city}${here.area ? `, ${here.area}` : ""}` : "Not known on this device";
  const off = gmtOffset(now, here.iana);
  return (
    <div className="mxs-row">
      <div className="mxs-text">
        <p className="mxs-t">Your city and area</p>
        <p className="mxs-d">
          <b>{where}</b>
          {off ? ` · ${off}` : ""} · {here.source === "home" ? "saved" : "found from this device"}.
          {here.source === "home" && device.city && device.iana !== here.iana ? ` This device is now in ${device.city}.` : ""}
          {note ? ` ${note}` : ""}
        </p>
      </div>
      <div className="flex flex-wrap gap-2">
        <button type="button" className="mxs-btn mxs-ghost" disabled={busy || save.isPending} onClick={detect}>
          {busy ? "Finding…" : "Detect my city"}
        </button>
        {prefs.home ? (
          <button type="button" className="mxs-btn mxs-ghost" disabled={save.isPending} onClick={() => save.mutate({ home: null }, { onSuccess: () => setNote("Your device decides your city again.") })}>
            Use my device
          </button>
        ) : null}
      </div>
    </div>
  );
}
