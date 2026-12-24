/**
 * O-86 (his 24 Dec 2026 05:30 word: "HAAN HAI MERI", the photo details): before a photo leaves the browser, remove
 * the place it was taken and, when asked, the device details. Pure byte work, no outside library, no network.
 *
 *   location = remove GPS (EXIF GPS block, XMP, IPTC)          setting privacy.strip_location (default on)
 *   device   = remove camera, phone model, serials, software,  setting privacy.strip_device   (default on)
 *              the time of the photo and every other EXIF field
 *
 * JPEG: location only = the GPS block of EXIF is emptied in place (the picture and the other fields stay as they
 * are); device = the whole EXIF is replaced by a tiny EXIF that keeps ONLY the Orientation, so a phone photo does not
 * turn on its side. XMP (it can carry both) and the Photoshop IPTC block (it can carry a place) are removed.
 * PNG: the eXIf chunk and the text chunks are removed (the CRC of every kept chunk is untouched).
 * WebP: the EXIF and XMP chunks are removed, the RIFF size and the VP8X flags are fixed.
 * Anything else (or a file that does not read cleanly) is returned UNCHANGED, never half cleaned.
 */
export type StripWant = { location: boolean; device: boolean };
export type StripResult = { bytes: Uint8Array; changed: boolean; kind: "jpeg" | "png" | "webp" | "other" };

const u16be = (b: Uint8Array, o: number) => (b[o] << 8) | b[o + 1];

export function photoKind(b: Uint8Array): StripResult["kind"] {
  if (b.length > 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return "jpeg";
  if (b.length > 8 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return "png";
  if (b.length > 12 && ascii(b, 0, 4) === "RIFF" && ascii(b, 8, 4) === "WEBP") return "webp";
  return "other";
}

function ascii(b: Uint8Array, o: number, n: number): string {
  let s = "";
  for (let i = 0; i < n && o + i < b.length; i++) s += String.fromCharCode(b[o + i]);
  return s;
}

function concat(parts: Uint8Array[]): Uint8Array {
  const n = parts.reduce((a, p) => a + p.length, 0);
  const out = new Uint8Array(n);
  let o = 0;
  for (const p of parts) {
    out.set(p, o);
    o += p.length;
  }
  return out;
}

export function stripPhoto(input: Uint8Array, want: StripWant): StripResult {
  const kind = photoKind(input);
  if (!want.location && !want.device) return { bytes: input, changed: false, kind };
  try {
    if (kind === "jpeg") return finish(input, stripJpeg(input, want), kind);
    if (kind === "png") return finish(input, stripPng(input), kind);
    if (kind === "webp") return finish(input, stripWebp(input), kind);
  } catch {
    /* a file that does not read cleanly goes out unchanged, never half cleaned */
  }
  return { bytes: input, changed: false, kind };
}

function finish(input: Uint8Array, out: Uint8Array | null, kind: StripResult["kind"]): StripResult {
  if (!out) return { bytes: input, changed: false, kind };
  const changed = out.length !== input.length || out.some((v, i) => v !== input[i]);
  return { bytes: changed ? out : input, changed, kind };
}

// ---------------------------------------------------------------- JPEG

const EXIF_ID = "Exif\0\0";
const XMP_ID = "http://ns.adobe.com/xap/1.0/";
const XMP_EXT_ID = "http://ns.adobe.com/xmp/extension/";

function stripJpeg(b: Uint8Array, want: StripWant): Uint8Array | null {
  const parts: Uint8Array[] = [b.subarray(0, 2)];
  let o = 2;
  while (o + 4 <= b.length) {
    if (b[o] !== 0xff) return null;
    const m = b[o + 1];
    if (m === 0xff) {
      o += 1; // fill byte
      continue;
    }
    if (m === 0xda) {
      parts.push(b.subarray(o)); // start of scan: the picture and everything after it, unchanged
      return concat(parts);
    }
    if (m === 0xd8 || m === 0x01 || (m >= 0xd0 && m <= 0xd7)) {
      parts.push(b.subarray(o, o + 2));
      o += 2;
      continue;
    }
    const len = u16be(b, o + 2);
    if (len < 2 || o + 2 + len > b.length) return null;
    const seg = b.subarray(o, o + 2 + len);
    const body = b.subarray(o + 4, o + 2 + len);
    let keep: Uint8Array | null = seg;
    if (m === 0xe1 && ascii(body, 0, 6) === EXIF_ID) {
      keep = want.device ? orientationOnlyExif(body.subarray(6)) : scrubGps(seg);
    } else if (m === 0xe1 && (ascii(body, 0, XMP_ID.length) === XMP_ID || ascii(body, 0, XMP_EXT_ID.length) === XMP_EXT_ID)) {
      keep = null;
    } else if (m === 0xed && want.location) {
      keep = null; // Photoshop / IPTC block: can carry the city and the place
    }
    if (keep) parts.push(keep);
    o += 2 + len;
  }
  return null; // no start of scan: not a picture we understand
}

type Tiff = { le: boolean; u16: (o: number) => number; u32: (o: number) => number };
function tiff(t: Uint8Array): Tiff | null {
  if (t.length < 8) return null;
  const le = t[0] === 0x49 && t[1] === 0x49;
  const be = t[0] === 0x4d && t[1] === 0x4d;
  if (!le && !be) return null;
  const u16 = (o: number) => (le ? t[o] | (t[o + 1] << 8) : (t[o] << 8) | t[o + 1]);
  const u32 = (o: number) => (le ? (t[o] | (t[o + 1] << 8) | (t[o + 2] << 16)) + t[o + 3] * 0x1000000 : t[o] * 0x1000000 + ((t[o + 1] << 16) | (t[o + 2] << 8) | t[o + 3]));
  if (u16(2) !== 42) return null;
  return { le, u16, u32 };
}

const TYPE_SIZE: Record<number, number> = { 1: 1, 2: 1, 3: 2, 4: 4, 5: 8, 6: 1, 7: 1, 8: 2, 9: 4, 10: 8, 11: 4, 12: 8 };

/** Reads the Orientation (1..8) from IFD0, or null. */
export function readOrientation(t: Uint8Array): number | null {
  const r = tiff(t);
  if (!r) return null;
  const ifd = r.u32(4);
  if (ifd + 2 > t.length) return null;
  const n = r.u16(ifd);
  for (let i = 0; i < n; i++) {
    const e = ifd + 2 + i * 12;
    if (e + 12 > t.length) return null;
    if (r.u16(e) === 0x0112) {
      const v = r.u16(e + 8);
      return v >= 1 && v <= 8 ? v : null;
    }
  }
  return null;
}

/** A new APP1 EXIF segment with ONE field, the Orientation; none when the photo had no orientation. */
function orientationOnlyExif(t: Uint8Array): Uint8Array | null {
  const orient = readOrientation(t);
  if (!orient || orient === 1) return null;
  // "Exif\0\0" + II*\0 + IFD at 8: count 1, tag 0x0112 SHORT 1 value, next IFD 0
  const tiffBytes = [0x49, 0x49, 0x2a, 0x00, 0x08, 0x00, 0x00, 0x00, 0x01, 0x00, 0x12, 0x01, 0x03, 0x00, 0x01, 0x00, 0x00, 0x00, orient, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00];
  const body = [0x45, 0x78, 0x69, 0x66, 0x00, 0x00, ...tiffBytes];
  const len = body.length + 2;
  return new Uint8Array([0xff, 0xe1, (len >> 8) & 0xff, len & 0xff, ...body]);
}

/** Empties the GPS block inside an APP1 EXIF segment (a copy), keeping every other byte. */
function scrubGps(seg: Uint8Array): Uint8Array | null {
  const out = seg.slice();
  const t = out.subarray(10); // FF E1 len(2) "Exif\0\0"
  const r = tiff(t);
  if (!r) return null;
  const ifd0 = r.u32(4);
  if (ifd0 + 2 > t.length) return null;
  const n = r.u16(ifd0);
  for (let i = 0; i < n; i++) {
    const e = ifd0 + 2 + i * 12;
    if (e + 12 > t.length) return null;
    if (r.u16(e) !== 0x8825) continue;
    const gps = r.u32(e + 8);
    if (gps + 2 > t.length) return null;
    const gn = r.u16(gps);
    if (gps + 2 + gn * 12 + 4 > t.length) return null;
    for (let j = 0; j < gn; j++) {
      const g = gps + 2 + j * 12;
      const size = (TYPE_SIZE[r.u16(g + 2)] ?? 1) * r.u32(g + 4);
      if (size > 4) {
        const off = r.u32(g + 8);
        if (off + size <= t.length) t.fill(0, off, off + size); // the coordinates themselves
      }
    }
    t.fill(0, gps, gps + 2 + gn * 12 + 4); // count 0, no entries, no next block
    return out;
  }
  return out; // no GPS block: nothing to empty
}

// ---------------------------------------------------------------- PNG

const PNG_DROP = new Set(["eXIf", "tEXt", "iTXt", "zTXt", "tIME"]);
function stripPng(b: Uint8Array): Uint8Array | null {
  const parts: Uint8Array[] = [b.subarray(0, 8)];
  let o = 8;
  while (o + 12 <= b.length) {
    const len = b[o] * 0x1000000 + ((b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3]);
    const type = ascii(b, o + 4, 4);
    const end = o + 12 + len;
    if (end > b.length) return null;
    if (!PNG_DROP.has(type)) parts.push(b.subarray(o, end));
    o = end;
    if (type === "IEND") return concat(parts);
  }
  return null;
}

// ---------------------------------------------------------------- WebP

function stripWebp(b: Uint8Array): Uint8Array | null {
  const parts: Uint8Array[] = [];
  let o = 12;
  let vp8x: Uint8Array | null = null;
  while (o + 8 <= b.length) {
    const type = ascii(b, o, 4);
    const len = b[o + 4] | (b[o + 5] << 8) | (b[o + 6] << 16) | (b[o + 7] * 0x1000000);
    const end = o + 8 + len + (len & 1);
    if (o + 8 + len > b.length) return null;
    const chunk = b.subarray(o, Math.min(end, b.length));
    if (type === "VP8X") {
      vp8x = chunk.slice();
      vp8x[8] &= ~(0x08 | 0x04); // EXIF and XMP flags off
      parts.push(vp8x);
    } else if (type !== "EXIF" && type !== "XMP ") parts.push(chunk);
    o = end;
  }
  const body = concat(parts);
  const size = body.length + 4;
  const head = new Uint8Array([0x52, 0x49, 0x46, 0x46, size & 0xff, (size >> 8) & 0xff, (size >> 16) & 0xff, (size >>> 24) & 0xff, 0x57, 0x45, 0x42, 0x50]);
  return concat([head, body]);
}

/** The two settings (default on) from the Max Settings Center rows; any other package gets {false,false}. */
export function stripWantFrom(rows: { key: string; value: string | null; default_value: string | null }[] | null | undefined): StripWant {
  const on = (k: string) => {
    const r = rows?.find((x) => x.key === k);
    if (!r) return false;
    return (r.value ?? r.default_value ?? "").trim().toLowerCase() === "true";
  };
  return { location: on("privacy.strip_location"), device: on("privacy.strip_device") };
}
