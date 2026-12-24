/**
 * Time & clock, Business Max Settings Center (his 24 Dec 2026 05:55 word: "EK BHI MOCK DATA NAHI HO FAKE TIME NAHI SETTINGS CENTER
 * TIME AND CLOCK MAIN OPTION 12 HOURS 24 HOURS AUR JO BHI JIS CITY MAIN HOGA AUTO DECTECT HOGA CITY AUR AREA").
 * Pure rules only: the time shown is the device's own clock, the city and area come from the device's own time zone (no permission
 * needed) or, when the person presses Detect, the nearest city of the bundled list worked out ON THE DEVICE. Nothing is made up.
 */
import { placeForZone, type Place } from "@/lib/places";

export type DetectedPlace = { city: string; area: string; source: "home" | "device" | "none"; iana: string };

/** The region part of a time zone, in words: "Asia/Karachi" -> "Asia", "America/Argentina/Salta" -> "America". */
export function zoneRegion(iana: string): string {
  const head = (iana || "").split("/")[0] ?? "";
  if (!head || head === "Etc" || head === "UTC" || head === "GMT") return "";
  return head.replace(/_/g, " ");
}

/** The place this person is in: the saved home city first, else the device time zone, never an invented city. */
export function detectPlace(iana: string, home: Pick<Place, "city" | "country" | "iana"> | null | undefined): DetectedPlace {
  if (home && home.city) return { city: home.city, area: home.country || zoneRegion(home.iana), source: "home", iana: home.iana };
  if (!iana) return { city: "", area: "", source: "none", iana: "" };
  const p = placeForZone(iana);
  if (p) return { city: p.city, area: p.country, source: "device", iana };
  const last = iana.split("/").pop() ?? "";
  return { city: last.replace(/_/g, " "), area: zoneRegion(iana), source: "device", iana };
}

/** The real time of the device, written the chosen way ("3:30 PM" or "15:30"). */
export function timePreview(now: Date, h12: boolean, timeZone?: string): string {
  try {
    return new Intl.DateTimeFormat("en-GB", { hour: "numeric", minute: "2-digit", hour12: h12, timeZone: timeZone || undefined }).format(now).replace(/\s?(am|pm)$/i, (m) => m.toUpperCase());
  } catch {
    return "";
  }
}

/** The offset from GMT of a zone at this moment, in plain words: "GMT+5", "GMT-3:30". */
export function gmtOffset(now: Date, iana: string): string {
  try {
    const part = new Intl.DateTimeFormat("en-GB", { timeZone: iana || undefined, timeZoneName: "shortOffset" }).formatToParts(now).find((x) => x.type === "timeZoneName");
    return part?.value ?? "";
  } catch {
    return "";
  }
}
