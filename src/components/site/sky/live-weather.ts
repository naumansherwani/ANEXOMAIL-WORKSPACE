import { placeForZone } from "@/lib/places";
import { rpc } from "@/lib/rpc";
import { VIEW_EVENT } from "./view-choice";

/**
 * The live weather of the visitor's city (his 31 Dec 2026 05:45 word). The device names its time zone, our own engine knows the city of that zone and asks an
 * open public weather service; the answer comes back signed and is checked in the browser like every other answer. No address, no exact position and nothing
 * about the visitor goes out. Without an answer the picture keeps its own round, and nothing is made up.
 */
export type LiveKind = "clear" | "cloud" | "mist" | "rain" | "storm" | "snow";
export type LiveWeather = { zone: string; city: string; kind: LiveKind; degrees: number; at: number };
export const LIVE_WORDS: Record<LiveKind, string> = { clear: "clear sky", cloud: "clouds", mist: "fog", rain: "rain", storm: "thunderstorm", snow: "snow" };
export const LIVE_KEY = "anx.weather";
/** How long one answer is used before the engine is asked again, and how old it may ever be. */
export const FRESH_S = 1800;
const OLD_S = 4 * 3600;

let live: LiveWeather | null = null;
let asked = 0;

/** Only a whole and possible answer becomes weather. */
export function cleanLive(raw: unknown, zone: string, city: string, nowS: number): LiveWeather | null {
  const v = (raw && typeof raw === "object" ? raw : {}) as Record<string, unknown>;
  const { kind, degrees, at } = v;
  if (typeof kind !== "string" || !Object.hasOwn(LIVE_WORDS, kind)) return null;
  if (typeof degrees !== "number" || !Number.isInteger(degrees) || degrees < -90 || degrees > 60) return null;
  if (typeof at !== "number" || !Number.isInteger(at) || at < nowS - OLD_S || at > nowS + 600) return null;
  return { zone, city, kind: kind as LiveKind, degrees, at };
}

export const liveNow = (): LiveWeather | null => (live && live.at >= Date.now() / 1000 - OLD_S ? live : null);

export async function askLiveWeather(): Promise<void> {
  const place = placeForZone(Intl.DateTimeFormat().resolvedOptions().timeZone || "");
  const nowS = Date.now() / 1000;
  if (!place || (live && live.zone === place.iana && nowS - live.at < FRESH_S) || nowS - asked < 300) return;
  const use = (w: LiveWeather | null) => {
    if (!w) return false;
    live = w;
    window.dispatchEvent(new CustomEvent(VIEW_EVENT));
    return true;
  };
  try {
    const kept = JSON.parse(sessionStorage.getItem(LIVE_KEY) || "null") as { zone?: string } | null;
    const w = kept?.zone === place.iana ? cleanLive(kept, place.iana, place.city, nowS) : null;
    if (w && nowS - w.at < FRESH_S && use(w)) return;
  } catch {
    /* nothing kept in this visit */
  }
  asked = nowS;
  try {
    const w = cleanLive(await rpc("sky.weather", { zone: place.iana }), place.iana, place.city, nowS);
    if (use(w)) sessionStorage.setItem(LIVE_KEY, JSON.stringify(w));
  } catch {
    /* no weather now: the picture goes on with its own round */
  }
}
