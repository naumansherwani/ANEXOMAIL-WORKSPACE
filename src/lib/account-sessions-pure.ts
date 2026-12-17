// AW-SIGNIN S1 (13 Dec 2026, SQL E233). Pure rules of the "Signed-in devices" list on the Account page. No React, no network.
// The list comes from the Rust door session.list: one line per sign-in session that is REALLY alive. A session that signed in before device
// names were recorded has no name (known = false); the page never invents one.

export type DeviceSession = {
  id: string;
  device: string | null;
  browser: string | null;
  ip: string | null;
  location: string | null;
  last_seen_at: string;
  created_at?: string;
  current: boolean;
  known?: boolean;
  /** T7 (SQL E239): the sign-in session holds a key in this device's own secure hardware (device bound session). Only Chrome-based browsers can bind today. */
  bound?: boolean;
  /** O-71 (his 17 Dec 2026 word): one of the plan's trusted devices (the oldest devices up to the plan number). Missing = the engine does not say yet. */
  trusted?: boolean;
};

/** What this browser calls itself; the server turns it into "Chrome · Windows". Empty outside a browser. */
export function browserName(): string {
  try {
    return typeof navigator !== "undefined" && typeof navigator.userAgent === "string" ? navigator.userAgent.slice(0, 300) : "";
  } catch {
    return "";
  }
}

export function sessionLooksLikeServer(s: DeviceSession): boolean {
  const blob = `${s.browser || ""} ${s.device || ""}`.toLowerCase();
  return blob.startsWith("bun/") || blob.includes(" bun/") || blob.startsWith("node/");
}

export function sessionTitle(s: DeviceSession): string {
  const blob = `${s.browser || ""} ${s.device || ""}`;
  if (/mozilla\/|applewebkit|win64/i.test(blob)) {
    const u = blob.toLowerCase();
    const browser = u.includes("edg/") ? "Edge" : u.includes("firefox") ? "Firefox" : u.includes("chrome") ? "Chrome" : "Browser";
    const device = u.includes("windows") ? "Windows" : u.includes("mac") ? "Mac" : "Computer";
    return `${browser} · ${device}`;
  }
  if (s.browser && s.device && s.browser !== s.device) return `${s.browser} · ${s.device}`;
  if (s.browser || s.device) return (s.browser || s.device) as string;
  // no name on record: say what is true, never "This device" for another device
  return s.current ? "This device" : "Earlier sign-in";
}

export function sessionMeta(s: DeviceSession, fmt: (iso: string) => string = (iso) => new Date(iso).toLocaleString()): string {
  const ip = s.ip && s.ip !== "127.0.0.1" && s.ip !== "::1" ? s.ip : null;
  return [s.location, ip, fmt(s.last_seen_at)].filter(Boolean).join(" · ");
}

/** T7: the plain words of the device binding mark. Shown only for a bound session; an unbound session (Firefox, Safari, older sign-ins) shows nothing. */
export function boundMark(s: DeviceSession): string | null {
  return s.bound === true ? "Bound to this device" : null;
}

/** O-71: the plain mark of a device that is not one of the plan's trusted devices. A trusted device, or an engine that does not say, shows nothing. */
export function trustMark(s: DeviceSession): string | null {
  return s.trusted === false ? "Not trusted" : null;
}

/** O-71: how many listed devices are trusted, and whether THIS device is not trusted. null = the engine does not send trust yet (then the old count stays). */
export function trustSummary(list: DeviceSession[]): { trusted: number; currentUntrusted: boolean } | null {
  if (!list.length || !list.some((s) => typeof s.trusted === "boolean")) return null;
  return { trusted: list.filter((s) => s.trusted === true).length, currentUntrusted: list.some((s) => s.current && s.trusted === false) };
}

/** The door answers short codes; the page says them in plain words. */
export function sessionEndErrorText(code: string | undefined | null, fallback = "Try again in a minute."): string {
  if (code === "session_not_found") return "That device is already signed out.";
  if (code === "device_not_trusted") return "This device is not trusted, so it cannot sign out a trusted device. Do it from a trusted device, or use Forgot password to sign out everywhere.";
  if (code === "too_many") return "Too many devices were signed out in a short time. Try again in ten minutes.";
  if (code === "bad_request") return "That device could not be found. Refresh the list.";
  return fallback;
}
