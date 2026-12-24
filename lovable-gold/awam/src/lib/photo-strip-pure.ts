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
 * PNG: location only = the GPS block of eXIf is emptied in place (CRC worked out again) and only the text chunks
 * that name a place (XMP, location, GPS, city ...) go, so the device details STAY; device = every device field of
 * eXIf blanked in place (only the picture fields and the Orientation stay), every text chunk and tIME removed.
 * WebP: location only = the GPS block of the EXIF chunk is emptied in place, XMP goes, the device details STAY;
 * device = every device field of EXIF blanked in place, XMP removed; the RIFF size and the VP8X flags are fixed.
 * HEIC / HEIF / AVIF (iPhone photos; his 24 Dec 2026 05:41 word "YEH FIX KERO"): the Exif item is found through the
 * meta box (iinf + iloc, ISO/IEC 23008-12 and 14496-12; read in kamadak-exif isobmff.rs) and cleaned IN PLACE, so
 * no offset of the file moves: location = the GPS block emptied; device = every camera, phone, serial, software,
 * time and maker field blanked, only the picture-structure fields and the Orientation stay. An XMP item (mime,
 * application/rdf+xml) is replaced by an empty XMP packet of the same length.
 * Anything else (or a file that does not read cleanly) is returned UNCHANGED, never half cleaned.
 */
export type StripWant = { location: boolean; device: boolean };
export type StripResult = { bytes: Uint8Array; changed: boolean; kind: "jpeg" | "png" | "webp" | "heif" | "other" };

const u16be = (b: Uint8Array, o: number) => (b[o] << 8) | b[o + 1];
const u32be = (b: Uint8Array, o: number) => b[o] * 0x1000000 + ((b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3]);
/** Brands of the HEIF family (iPhone HEIC, HEIF image, AVIF). */
const HEIF_BRANDS = new Set(["heic", "heix", "heim", "heis", "hevc", "hevx", "mif1", "msf1", "avif", "avis"]);

export function photoKind(b: Uint8Array): StripResult["kind"] {
  if (b.length > 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return "jpeg";
  if (b.length > 8 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return "png";
  if (b.length > 12 && ascii(b, 0, 4) === "RIFF" && ascii(b, 8, 4) === "WEBP") return "webp";
  if (b.length >= 12 && ascii(b, 4, 4) === "ftyp") {
    const size = Math.min(b.length, u32be(b, 0) || b.length);
    for (let o = 8; o + 4 <= size; o += o === 8 ? 8 : 4) if (HEIF_BRANDS.has(ascii(b, o, 4))) return "heif";
  }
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
    if (kind === "png") return finish(input, stripPng(input, want), kind);
    if (kind === "webp") return finish(input, stripWebp(input, want), kind);
    if (kind === "heif") return finish(input, stripHeif(input, want), kind);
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
  return scrubGpsTiff(out.subarray(10)) ? out : null; // FF E1 len(2) "Exif\0\0"
}

/** Walks one IFD; calls fn(entryOffset, tag) for each entry. False when the IFD does not read cleanly. */
function eachEntry(t: Uint8Array, r: Tiff, ifd: number, fn: (e: number, tag: number) => void): boolean {
  if (ifd < 8 || ifd + 2 > t.length) return false;
  const n = r.u16(ifd);
  if (ifd + 2 + n * 12 > t.length) return false;
  for (let i = 0; i < n; i++) fn(ifd + 2 + i * 12, r.u16(ifd + 2 + i * 12));
  return true;
}

/** Zeroes the value of one entry in place (inline or at its offset); the entry itself and its type stay. */
function blankValue(t: Uint8Array, r: Tiff, e: number): void {
  const size = (TYPE_SIZE[r.u16(e + 2)] ?? 1) * r.u32(e + 4);
  if (size <= 4) {
    t.fill(0, e + 8, e + 12);
    return;
  }
  const off = r.u32(e + 8);
  if (off >= 8 && off + size <= t.length) t.fill(0, off, off + size);
}

/** Empties the GPS block of a TIFF/EXIF body in place. True when it read cleanly (with or without GPS). */
export function scrubGpsTiff(t: Uint8Array): boolean {
  const r = tiff(t);
  if (!r) return false;
  let gps = -1;
  if (!eachEntry(t, r, r.u32(4), (e, tag) => { if (tag === 0x8825) gps = r.u32(e + 8); })) return false;
  if (gps < 0) return true; // no GPS block: nothing to empty
  if (gps < 8 || gps + 2 > t.length) return false;
  const gn = r.u16(gps);
  if (gps + 2 + gn * 12 + 4 > t.length) return false;
  for (let j = 0; j < gn; j++) blankValue(t, r, gps + 2 + j * 12); // the coordinates themselves
  t.fill(0, gps, gps + 2 + gn * 12 + 4); // count 0, no entries, no next block
  return true;
}

/** Fields that only describe the picture itself; every other field (camera, phone, serials, software, owner, time,
 *  maker notes, lens) is blanked when the device details are removed. */
const KEEP_IFD0 = new Set([0x0100, 0x0101, 0x0102, 0x0103, 0x0106, 0x0112, 0x0115, 0x011a, 0x011b, 0x011c, 0x0128, 0x014a, 0x0213, 0x8769, 0x8825]);
const KEEP_EXIF = new Set([0x9000, 0x9101, 0xa000, 0xa001, 0xa002, 0xa003, 0xa005]);

/** Blanks every device field of a TIFF/EXIF body in place (IFD0 and the Exif block). True when it read cleanly. */
export function scrubDeviceTiff(t: Uint8Array): boolean {
  const r = tiff(t);
  if (!r) return false;
  let exif = -1;
  const ok = eachEntry(t, r, r.u32(4), (e, tag) => {
    if (tag === 0x8769) exif = r.u32(e + 8);
    if (!KEEP_IFD0.has(tag)) blankValue(t, r, e);
  });
  if (!ok) return false;
  if (exif >= 0 && !eachEntry(t, r, exif, (e, tag) => { if (!KEEP_EXIF.has(tag)) blankValue(t, r, e); })) return false;
  return true;
}

function cleanTiff(t: Uint8Array, want: StripWant): boolean {
  if (want.location && !scrubGpsTiff(t)) return false;
  if (want.device && !scrubDeviceTiff(t)) return false;
  return true;
}

// ---------------------------------------------------------------- PNG

const PNG_TEXT = new Set(["tEXt", "iTXt", "zTXt"]);
/** A text keyword that can carry a place (XMP can carry both, so it goes with location too). */
const PLACE_WORD = /xmp|location|gps|geo|place|city|country|address|latitude|longitude|region|sublocation/i;

const CRC_TABLE = (() => {
  const t = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    t[n] = c >>> 0;
  }
  return t;
})();
export function crc32(b: Uint8Array): number {
  let c = 0xffffffff;
  for (let i = 0; i < b.length; i++) c = CRC_TABLE[(c ^ b[i]) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

function stripPng(b: Uint8Array, want: StripWant): Uint8Array | null {
  const parts: Uint8Array[] = [b.subarray(0, 8)];
  let o = 8;
  while (o + 12 <= b.length) {
    const len = u32be(b, o);
    const type = ascii(b, o + 4, 4);
    const end = o + 12 + len;
    if (end > b.length) return null;
    let keep: Uint8Array | null = b.subarray(o, end);
    if (type === "eXIf") {
      {
        const c = keep.slice();
        if (!cleanTiff(c.subarray(8, 8 + len), want)) return null;
        const crc = crc32(c.subarray(4, 8 + len));
        c.set([(crc >>> 24) & 0xff, (crc >>> 16) & 0xff, (crc >>> 8) & 0xff, crc & 0xff], 8 + len);
        keep = c;
      }
    } else if (PNG_TEXT.has(type)) {
      let k = 0;
      while (k < len && k < 80 && b[o + 8 + k] !== 0) k++;
      if (want.device || PLACE_WORD.test(ascii(b, o + 8, k))) keep = null;
    } else if (type === "tIME" && want.device) keep = null;
    if (keep) parts.push(keep);
    o = end;
    if (type === "IEND") return concat(parts);
  }
  return null;
}

// ---------------------------------------------------------------- WebP

function stripWebp(b: Uint8Array, want: StripWant): Uint8Array | null {
  const parts: Uint8Array[] = [];
  let o = 12;
  let vp8x: Uint8Array | null = null;
  let keptExif = false;
  while (o + 8 <= b.length) {
    const type = ascii(b, o, 4);
    const len = b[o + 4] | (b[o + 5] << 8) | (b[o + 6] << 16) | (b[o + 7] * 0x1000000);
    const end = o + 8 + len + (len & 1);
    if (o + 8 + len > b.length) return null;
    const chunk = b.subarray(o, Math.min(end, b.length));
    if (type === "VP8X") {
      vp8x = chunk.slice();
      parts.push(vp8x);
    } else if (type === "EXIF") {
      {
        const c = chunk.slice();
        const data = c.subarray(8, 8 + len);
        const t = ascii(data, 0, 6) === EXIF_ID ? data.subarray(6) : data;
        if (!cleanTiff(t, want)) return null;
        parts.push(c);
        keptExif = true;
      }
    } else if (type !== "XMP ") parts.push(chunk); // XMP can carry the place and the device: it always goes
    o = end;
  }
  if (vp8x) vp8x[8] &= keptExif ? ~0x04 : ~(0x08 | 0x04);
  const body = concat(parts);
  const size = body.length + 4;
  const head = new Uint8Array([0x52, 0x49, 0x46, 0x46, size & 0xff, (size >> 8) & 0xff, (size >> 16) & 0xff, (size >>> 24) & 0xff, 0x57, 0x45, 0x42, 0x50]);
  return concat([head, body]);
}

// ---------------------------------------------------------------- HEIC / HEIF / AVIF

type Box = { type: string; start: number; body: number; end: number };
function boxes(b: Uint8Array, from: number, to: number): Box[] | null {
  const out: Box[] = [];
  let o = from;
  while (o + 8 <= to) {
    let size = u32be(b, o);
    const type = ascii(b, o + 4, 4);
    let body = o + 8;
    if (size === 1) {
      if (o + 16 > to) return null;
      size = u32be(b, o + 8) * 0x100000000 + u32be(b, o + 12);
      body = o + 16;
    } else if (size === 0) size = to - o;
    if (size < body - o || o + size > to) return null;
    out.push({ type, start: o, body, end: o + size });
    o += size;
  }
  return out;
}

function readN(b: Uint8Array, o: number, n: number): number {
  if (n === 0) return 0;
  if (n === 4) return u32be(b, o);
  if (n === 8) return u32be(b, o) * 0x100000000 + u32be(b, o + 4);
  if (n === 2) return u16be(b, o);
  throw new Error("size");
}

const EMPTY_XMP = '<?xpacket begin="" id="W5M0MpCehiHzreSzNTczkc9d"?><x:xmpmeta xmlns:x="adobe:ns:meta/"/><?xpacket end="w"?>';

function stripHeif(input: Uint8Array, want: StripWant): Uint8Array | null {
  const b = input.slice();
  const top = boxes(b, 0, b.length);
  const meta = top?.find((x) => x.type === "meta");
  if (!top || !meta) return null;
  const kids = boxes(b, meta.body + 4, meta.end); // FullBox: version + flags
  if (!kids) return null;
  const iinf = kids.find((x) => x.type === "iinf");
  const iloc = kids.find((x) => x.type === "iloc");
  const idat = kids.find((x) => x.type === "idat");
  if (!iinf || !iloc) return null;

  // iinf: which item is Exif, which is XMP
  const kind = new Map<number, "exif" | "xmp">();
  const iv = b[iinf.body];
  const entries = boxes(b, iinf.body + 4 + (iv === 0 ? 2 : 4), iinf.end);
  if (!entries) return null;
  for (const e of entries) {
    if (e.type !== "infe") continue;
    const v = b[e.body];
    if (v < 2) continue;
    let p = e.body + 4;
    const id = v === 2 ? u16be(b, p) : u32be(b, p);
    p += (v === 2 ? 2 : 4) + 2;
    const itemType = ascii(b, p, 4);
    p += 4;
    if (itemType === "Exif") kind.set(id, "exif");
    else if (itemType === "mime") {
      let q = p;
      while (q < e.end && b[q] !== 0) q++; // item_name
      let r = q + 1;
      while (r < e.end && b[r] !== 0) r++; // content_type
      const ct = ascii(b, q + 1, r - q - 1).toLowerCase();
      if (ct.includes("rdf+xml") || ct.includes("xmp")) kind.set(id, "xmp");
    }
  }
  if (kind.size === 0) return input; // no metadata items: nothing to clean

  // iloc: where each of those items lives
  const lv = b[iloc.body];
  if (lv > 2) return null;
  let p = iloc.body + 4;
  const sizes = u16be(b, p);
  p += 2;
  const offSize = sizes >> 12, lenSize = (sizes >> 8) & 15, baseSize = (sizes >> 4) & 15, idxSize = lv >= 1 ? sizes & 15 : 0;
  const count = lv < 2 ? u16be(b, p) : u32be(b, p);
  p += lv < 2 ? 2 : 4;
  const idatData = idat ? idat.body : -1;
  for (let i = 0; i < count; i++) {
    const id = lv < 2 ? u16be(b, p) : u32be(b, p);
    p += lv < 2 ? 2 : 4;
    let method = 0;
    if (lv >= 1) {
      method = b[p + 1] & 15;
      p += 2;
    }
    p += 2; // data_reference_index
    const base = readN(b, p, baseSize);
    p += baseSize;
    const ext = u16be(b, p);
    p += 2;
    const spans: [number, number][] = [];
    for (let k = 0; k < ext; k++) {
      p += idxSize;
      const off = readN(b, p, offSize);
      p += offSize;
      const len = readN(b, p, lenSize);
      p += lenSize;
      spans.push([off, len]);
    }
    const what = kind.get(id);
    if (!what) continue;
    if (method !== 0 && method !== 1) return null;
    if (method === 1 && idatData < 0) return null;
    const at = (method === 1 ? idatData : 0) + base;
    const pieces = spans.map(([off, len]) => [at + off, len === 0 ? b.length - at - off : len] as [number, number]);
    if (pieces.some(([s0, n]) => s0 < 0 || s0 + n > b.length)) return null;
    const data = concat(pieces.map(([s0, n]) => b.subarray(s0, s0 + n)));
    if (what === "exif") {
      if (data.length < 4) return null;
      const skip = u32be(data, 0);
      if (4 + skip > data.length) return null;
      if (!cleanTiff(data.subarray(4 + skip), want)) return null;
    } else {
      data.fill(0x20);
      const x = new TextEncoder().encode(EMPTY_XMP);
      if (x.length <= data.length) data.set(x, 0);
    }
    let w = 0;
    for (const [s0, n] of pieces) {
      b.set(data.subarray(w, w + n), s0);
      w += n;
    }
  }
  return b;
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
