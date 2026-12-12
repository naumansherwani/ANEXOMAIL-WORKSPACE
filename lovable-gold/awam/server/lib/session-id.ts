// AW-SIGNIN S1 (13 Dec 2026, SQL E233). The sign-in session id (claim session_id) of an access token that the caller has just been issued or has verified.
// It only names WHICH sign-in session a token belongs to, so the device list keeps one row per session; it is never used to decide who the caller is.
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function tokenSessionId(token: string): string | null {
  try {
    const parts = String(token || "").split(".");
    if (parts.length !== 3) return null;
    const sid = JSON.parse(Buffer.from(parts[1], "base64url").toString("utf8"))?.session_id;
    return typeof sid === "string" && UUID.test(sid) ? sid.toLowerCase() : null;
  } catch {
    return null;
  }
}
