// HUB PART 3f, PHOTO OVER WEBTRANSPORT (SIDE: RESOLUTION HUB, 9 Dec 2026), the pure part: the request line, the answer shape, the line splitter. No network, no kernel here.
// Protocol (server: wt.rs photo_session): after the signed hello the page writes `PHOTO <owner uuid> <small|big>\n`; every answer is ONE Desk-signed frame on the track "photo"
// whose data is {"owner","size","photo":<answer of the photo door>} or {"owner","size","photo":null,"why":"<word>"}. Answers come in the order of the requests.
export const PHOTO_LINE_MAX = 1024 * 1024;   // a 512 px picture is at most 256 KB, base64 and the signed envelope fit well under this
export const PHOTO_WAIT_MS = 6000;           // no answer in this time = the stream is closed and the signed HTTP/3 door is used
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
export type PhotoSize = "small" | "big";

/** The request line, or null when the id or size is not exactly what the server accepts. */
export function photoReqLine(owner: string, size: string): string | null {
  if (!UUID.test(owner) || (size !== "small" && size !== "big")) return null;
  return `PHOTO ${owner} ${size}\n`;
}
export type PhotoAnswer = { kind: "photo"; photo: unknown } | { kind: "refused"; why: string } | { kind: "bad" };
/** The data of one verified photo frame, checked against the request it answers. "bad" = the stream cannot be trusted any more (wrong shape or an answer for another request). */
export function readPhotoData(data: unknown, owner: string, size: string): PhotoAnswer {
  if (typeof data !== "object" || data === null || Array.isArray(data)) return { kind: "bad" };
  const d = data as Record<string, unknown>;
  if (d.owner !== owner || d.size !== size) return { kind: "bad" };
  if (d.photo === null) return typeof d.why === "string" && /^[a-z_]{3,32}$/.test(d.why) && Object.keys(d).length === 4 ? { kind: "refused", why: d.why } : { kind: "bad" };
  if (typeof d.photo !== "object" || Array.isArray(d.photo) || Object.keys(d).length !== 3) return { kind: "bad" };
  return { kind: "photo", photo: d.photo };
}
/** Complete lines and the unfinished rest; null = a line longer than the limit (protocol error). */
export function photoLines(buf: string): { lines: string[]; rest: string } | null {
  const parts = buf.split("\n"); const rest = parts.pop() ?? "";
  if (rest.length > PHOTO_LINE_MAX || parts.some((p) => p.length > PHOTO_LINE_MAX)) return null;
  return { lines: parts.filter((p) => p.length > 0), rest };
}
/** The frame body the kernel returned -> { seq, data } or null. */
export function readPhotoFrame(body: string): { seq: number; data: unknown } | null {
  try {
    const b = JSON.parse(body) as { seq?: unknown; track?: unknown; data?: unknown };
    if (b.track !== "photo" || typeof b.seq !== "number" || !Number.isSafeInteger(b.seq) || b.seq < 1) return null;
    return { seq: b.seq, data: b.data };
  } catch { return null; }
}
