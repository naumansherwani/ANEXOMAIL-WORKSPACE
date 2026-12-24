import { describe, expect, test } from "bun:test";

import { crc32, photoKind, readOrientation, stripPhoto, stripWantFrom } from "@/lib/photo-strip-pure";

// Three tiny real photos made with Pillow: Make Apple, Model iPhone 16 Pro, Software, Orientation 6 and a GPS block
// (24 51' 30.5" N, 67 0' 12.25" E = Karachi); the PNG also carries text chunks with a place, the WebP an XMP block.
const JPG = "/9j/4AAQSkZJRgABAQAAAQABAAD/4QDURXhpZgAATU0AKgAAAAgABQEPAAIAAAAGAAAASgEQAAIAAAAOAAAAUAESAAMAAAABAAYAAAExAAIAAAAHAAAAXoglAAQAAAABAAAAZgAAAABBcHBsZQBpUGhvbmUgMTYgUHJvAGlPUyAyNgAAAAQAAQACAAAAAk4AAAAAAgAFAAAAAwAAAJwAAwACAAAAAkUAAAAABAAFAAAAAwAAALQAAAAAAAAAGAAAAAEAAAAzAAAAAQAAAD0AAAACAAAAQwAAAAEAAAAAAAAAAQAAADEAAAAE/9sAQwAIBgYHBgUIBwcHCQkICgwUDQwLCwwZEhMPFB0aHx4dGhwcICQuJyAiLCMcHCg3KSwwMTQ0NB8nOT04MjwuMzQy/9sAQwEJCQkMCwwYDQ0YMiEcITIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIy/8AAEQgAFAAoAwEiAAIRAQMRAf/EAB8AAAEFAQEBAQEBAAAAAAAAAAABAgMEBQYHCAkKC//EALUQAAIBAwMCBAMFBQQEAAABfQECAwAEEQUSITFBBhNRYQcicRQygZGhCCNCscEVUtHwJDNicoIJChYXGBkaJSYnKCkqNDU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6g4SFhoeIiYqSk5SVlpeYmZqio6Slpqeoqaqys7S1tre4ubrCw8TFxsfIycrS09TV1tfY2drh4uPk5ebn6Onq8fLz9PX29/j5+v/EAB8BAAMBAQEBAQEBAQEAAAAAAAABAgMEBQYHCAkKC//EALURAAIBAgQEAwQHBQQEAAECdwABAgMRBAUhMQYSQVEHYXETIjKBCBRCkaGxwQkjM1LwFWJy0QoWJDThJfEXGBkaJicoKSo1Njc4OTpDREVGR0hJSlNUVVZXWFlaY2RlZmdoaWpzdHV2d3h5eoKDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uLj5OXm5+jp6vLz9PX29/j5+v/aAAwDAQACEQMRAD8A5CiiivFP0wKKKKACiiigAooooAKKKKACiiigD//Z";
const PNG = "iVBORw0KGgoAAAANSUhEUgAAACgAAAAUCAIAAABwJOjsAAAAHHRFWHRMb2NhdGlvbgBLYXJhY2hpIDI0Ljg1IDY3LjAw71OguwAAABF0RVh0U29mdHdhcmUAQ2FtZXJhIFg/xI7VAAAAzGVYSWZNTQAqAAAACAAFAQ8AAgAAAAYAAABKARAAAgAAAA4AAABQARIAAwAAAAEABgAAATEAAgAAAAcAAABeiCUABAAAAAEAAABmAAAAAEFwcGxlAGlQaG9uZSAxNiBQcm8AaU9TIDI2AAAABAABAAIAAAACTgAAAAACAAUAAAADAAAAnAADAAIAAAACRQAAAAAEAAUAAAADAAAAtAAAAAAAAAAYAAAAAQAAADMAAAABAAAAPQAAAAIAAABDAAAAAQAAAAAAAAABAAAAMQAAAASdk1eNAAAAL0lEQVR4XmM8ISfHMBCAaSAsBYFRi+kGRoOabmA0qOkGRoOabmA0qOkGRoOabgAAX4wBLBZvLNIAAAAASUVORK5CYII=";
const WEBP = "UklGRloBAABXRUJQVlA4WAoAAAAMAAAAJwAAEwAAVlA4IEAAAABQAwCdASooABQAPm02l0ikIyIhJWgAgA2JZwDQvoAAK/fDcAD+8DhD/raTNCmQ//2ln/1LP/qWf4wj7LOgAAAARVhJRswAAABNTQAqAAAACAAFAQ8AAgAAAAYAAABKARAAAgAAAA4AAABQARIAAwAAAAEABgAAATEAAgAAAAcAAABeiCUABAAAAAEAAABmAAAAAEFwcGxlAGlQaG9uZSAxNiBQcm8AaU9TIDI2AAAABAABAAIAAAACTgAAAAACAAUAAAADAAAAnAADAAIAAAACRQAAAAAEAAUAAAADAAAAtAAAAAAAAAAYAAAAAQAAADMAAAABAAAAPQAAAAIAAABDAAAAAQAAAAAAAAABAAAAMQAAAARYTVAgIAAAADx4OnhtcG1ldGE+R1BTIDI0Ljg1PC94OnhtcG1ldGE+";
// iPhone style HEIC and an AVIF (pillow-heif): Make Apple, Model iPhone 16 Pro, Software iOS 26, Lens, Serial SN12345,
// GPS Karachi, and an XMP item naming the city Karachi.
const HEIC = "AAAAHGZ0eXBoZWljAAAAAG1pZjFoZWljbWlhZgAAAhFtZXRhAAAAAAAAACFoZGxyAAAAAAAAAABwaWN0AAAAAAAAAAAAAAAAAAAAAEZpbG9jAAAAAERAAAMAAQAAAAACNQABAAAAAAAAACsAAgAAAAACYAABAAAAAAAAASIAAwAAAAADggABAAAAAAAAASAAAABiaWluZgAAAAAAAwAAABVpbmZlAgAAAAABAABodmMxAAAAABVpbmZlAgAAAQACAABFeGlmAAAAACppbmZlAgAAAQADAABtaW1lAGFwcGxpY2F0aW9uL3JkZit4bWwAAAAAAA5waXRtAAAAAAABAAABBmlwcnAAAADlaXBjbwAAAHVodmNDAQNwAAAAkAAAAAAAHvAA/P34+AAADwNgAAEAGEABDAH//wNwAAADAJAAAAMAAAMAHroCQGEAAQApQgEBA3AAAAMAkAAAAwAAAwAeoCCBBZbqrprm4CGgwIAAAAyAAAADAIRiAAEABkQBwXPBiQAAABNjb2xybmNseAABAA0ABoAAAAAUaXNwZQAAAAAAAABAAAAAQAAAAChjbGFwAAAAKAAAAAEAAAAUAAAAAf///+gAAAAC////1AAAAAIAAAAQcGl4aQAAAAADCAgIAAAACWlyb3QDAAAAGWlwbWEAAAAAAAAAAQABBoECAwWEhgAAAChpcmVmAAAAAAAAAA5jZHNjAAIAAQABAAAADmNkc2MAAwABAAEAAAJ1bWRhdAAAACcoAa9SFgUk5vzqv/7Cv/8UmQ683TIlR6CkSlstqoCWWm6rUItLbLMAAAAGRXhpZgAATU0AKgAAAAgABgEPAAIAAAAGAAAAVgEQAAIAAAAOAAAAXAESAAMAAAABAAYAAAExAAIAAAAHAAAAaodpAAQAAAABAAAAcoglAAQAAAABAAAAsgAAAABBcHBsZQBpUGhvbmUgMTYgUHJvAGlPUyAyNgAAAAKkMQACAAAACAAAAJCkNAACAAAAGgAAAJgAAAAAU04xMjM0NQBpUGhvbmUgMTYgUHJvIGJhY2sgY2FtZXJhAAAEAAEAAgAAAAJOAAAAAAIABQAAAAMAAADoAAMAAgAAAAJFAAAAAAQABQAAAAMAAAEAAAAAAAAAABgAAAABAAAAMwAAAAEAAAA9AAAAAgAAAEMAAAABAAAAAAAAAAEAAAAxAAAABDw/eHBhY2tldCBiZWdpbj0iIiBpZD0iVzVNME1wQ2VoaUh6cmVTek5UY3prYzlkIj8+PHg6eG1wbWV0YSB4bWxuczp4PSJhZG9iZTpuczptZXRhLyI+PHJkZjpSREYgeG1sbnM6cmRmPSJodHRwOi8vd3d3LnczLm9yZy8xOTk5LzAyLzIyLXJkZi1zeW50YXgtbnMjIj48cmRmOkRlc2NyaXB0aW9uIHhtbG5zOnBob3Rvc2hvcD0iaHR0cDovL25zLmFkb2JlLmNvbS9waG90b3Nob3AvMS4wLyIgcGhvdG9zaG9wOkNpdHk9IkthcmFjaGkiLz48L3JkZjpSREY+PC94OnhtcG1ldGE+PD94cGFja2V0IGVuZD0idyI/Pg==";
const AVIF = "AAAAIGZ0eXBhdmlmAAAAAGF2aWZtaWYxbWlhZk1BMUIAAAF+bWV0YQAAAAAAAAAhaGRscgAAAAAAAAAAcGljdAAAAAAAAAAAAAAAAAAAAAAOcGl0bQAAAAAAAQAAADppbG9jAAAAAEQAAAMAAQAAAAEAAAPcAAAAKQACAAAAAQAAAaYAAAEWAAMAAAABAAACvAAAASAAAABtaWluZgAAAAAAAwAAABppbmZlAgAAAAABAABhdjAxQ29sb3IAAAAAGWluZmUCAAAAAAIAAEV4aWZFeGlmAAAAACxpbmZlAgAAAAADAABtaW1lWE1QAGFwcGxpY2F0aW9uL3JkZit4bWwAAAAAKGlyZWYAAAAAAAAADmNkc2MAAgABAAEAAAAOY2RzYwADAAEAAQAAAHRpcHJwAAAAVGlwY28AAAAUaXNwZQAAAAAAAAAoAAAAFAAAABBwaXhpAAAAAAMICAgAAAAMYXYxQ4EADAAAAAATY29scm5jbHgAAQANAAaAAAAACWlyb3QDAAAAGGlwbWEAAAAAAAAAAQABBQECgwSFAAACZ21kYXQAAAAGRXhpZgAATU0AKgAAAAgABQEPAAIAAAAGAAAASgEQAAIAAAAOAAAAUAExAAIAAAAHAAAAXodpAAQAAAABAAAAZoglAAQAAAABAAAApgAAAABBcHBsZQBpUGhvbmUgMTYgUHJvAGlPUyAyNgAAAAKkMQACAAAACAAAAISkNAACAAAAGgAAAIwAAAAAU04xMjM0NQBpUGhvbmUgMTYgUHJvIGJhY2sgY2FtZXJhAAAEAAEAAgAAAAJOAAAAAAIABQAAAAMAAADcAAMAAgAAAAJFAAAAAAQABQAAAAMAAAD0AAAAAAAAABgAAAABAAAAMwAAAAEAAAA9AAAAAgAAAEMAAAABAAAAAAAAAAEAAAAxAAAABDw/eHBhY2tldCBiZWdpbj0iIiBpZD0iVzVNME1wQ2VoaUh6cmVTek5UY3prYzlkIj8+PHg6eG1wbWV0YSB4bWxuczp4PSJhZG9iZTpuczptZXRhLyI+PHJkZjpSREYgeG1sbnM6cmRmPSJodHRwOi8vd3d3LnczLm9yZy8xOTk5LzAyLzIyLXJkZi1zeW50YXgtbnMjIj48cmRmOkRlc2NyaXB0aW9uIHhtbG5zOnBob3Rvc2hvcD0iaHR0cDovL25zLmFkb2JlLmNvbS9waG90b3Nob3AvMS4wLyIgcGhvdG9zaG9wOkNpdHk9IkthcmFjaGkiLz48L3JkZjpSREY+PC94OnhtcG1ldGE+PD94cGFja2V0IGVuZD0idyI/PhIACgkYFSebRAQ0GhAyGhrHh4XhzDDDAoAAANyowQVaiCt3SkcMkDIk";
const b = (s: string) => new Uint8Array(Buffer.from(s, "base64"));
const text = (u: Uint8Array) => Buffer.from(u).toString("latin1");
const exifTiff = (u: Uint8Array) => {
  for (let o = 2; o + 4 < u.length; ) {
    const len = (u[o + 2] << 8) | u[o + 3];
    if (u[o + 1] === 0xe1 && text(u.subarray(o + 4, o + 10)) === "Exif\0\0") return u.subarray(o + 10, o + 2 + len);
    if (u[o + 1] === 0xda) return null;
    o += 2 + len;
  }
  return null;
};

describe("O-86: photo details removed before a photo leaves (his 24 Dec 2026 05:30 word)", () => {
  test("kinds are read from the bytes, not the name", () => {
    expect(photoKind(b(JPG))).toBe("jpeg");
    expect(photoKind(b(PNG))).toBe("png");
    expect(photoKind(b(WEBP))).toBe("webp");
    expect(photoKind(new TextEncoder().encode("hello"))).toBe("other");
  });

  test("the test photo really carries the device and the place", () => {
    expect(text(b(JPG))).toContain("iPhone 16 Pro");
    expect(readOrientation(exifTiff(b(JPG))!)).toBe(6);
  });

  test("location only: the GPS block is emptied, the device and the orientation stay", () => {
    const r = stripPhoto(b(JPG), { location: true, device: false });
    expect(r.changed).toBe(true);
    expect(r.bytes.length).toBe(b(JPG).length);
    expect(text(r.bytes)).toContain("iPhone 16 Pro");
    expect(readOrientation(exifTiff(r.bytes)!)).toBe(6);
    // the coordinate numbers (24, 51, 67 as rationals) are gone from the EXIF block
    const t = exifTiff(r.bytes)!;
    const orig = exifTiff(b(JPG))!;
    expect(t.length).toBe(orig.length);
    expect([...t].some((v, i) => v !== orig[i])).toBe(true);
  });

  test("device on: only the orientation is kept, so the photo does not turn on its side", () => {
    const r = stripPhoto(b(JPG), { location: true, device: true });
    expect(r.changed).toBe(true);
    expect(text(r.bytes)).not.toContain("iPhone");
    expect(text(r.bytes)).not.toContain("Apple");
    expect(readOrientation(exifTiff(r.bytes)!)).toBe(6);
    // the picture after the start of scan is byte for byte the same
    const tail = (u: Uint8Array) => { const s = text(u); return s.slice(s.indexOf("\xff\xda")); };
    expect(tail(r.bytes)).toBe(tail(b(JPG)));
  });

  test("PNG and WebP, location only: the place goes, the device details STAY (his 05:41 word)", () => {
    for (const [s, k] of [[PNG, "png"], [WEBP, "webp"]] as const) {
      const r = stripPhoto(b(s), { location: true, device: false });
      expect(r.kind).toBe(k);
      expect(r.changed).toBe(true);
      expect(text(r.bytes)).not.toMatch(/Karachi|24\.85/);
      expect(text(r.bytes)).toContain("iPhone 16 Pro");
      expect(text(r.bytes)).toContain("Apple");
    }
  });

  test("PNG and WebP, device on: no device text left, the file still starts and ends right, every CRC right", () => {
    for (const s of [PNG, WEBP]) expect(text(stripPhoto(b(s), { location: true, device: true }).bytes)).not.toMatch(/iPhone|Apple|Karachi|24\.85|Camera X|iOS/);
    const p = stripPhoto(b(PNG), { location: true, device: true }).bytes;
    expect(text(p.subarray(p.length - 8, p.length - 4))).toBe("IEND");
    for (const png of [p, stripPhoto(b(PNG), { location: true, device: false }).bytes]) {
      for (let o = 8; o + 12 <= png.length; ) {
        const len = png[o] * 0x1000000 + ((png[o + 1] << 16) | (png[o + 2] << 8) | png[o + 3]);
        const want = png[o + 8 + len] * 0x1000000 + ((png[o + 9 + len] << 16) | (png[o + 10 + len] << 8) | png[o + 11 + len]);
        expect(crc32(png.subarray(o + 4, o + 8 + len))).toBe(want);
        o += 12 + len;
      }
    }
    const w = stripPhoto(b(WEBP), { location: true, device: true }).bytes;
    const size = w[4] | (w[5] << 8) | (w[6] << 16) | (w[7] << 24);
    expect(size + 8).toBe(w.length);
  });

  test("HEIC (iPhone) and AVIF: read as photos and cleaned in place, the picture bytes never move", () => {
    for (const s of [HEIC, AVIF]) {
      const d = b(s);
      expect(photoKind(d)).toBe("heif");
      expect(text(d)).toMatch(/Karachi/);
      const loc = stripPhoto(d, { location: true, device: false });
      expect(loc.changed).toBe(true);
      expect(loc.bytes.length).toBe(d.length);
      expect(text(loc.bytes)).not.toContain("Karachi");
      expect(text(loc.bytes)).toContain("iPhone 16 Pro");
      const all = stripPhoto(d, { location: true, device: true });
      expect(all.bytes.length).toBe(d.length);
      expect(text(all.bytes)).not.toMatch(/Karachi|iPhone|Apple|SN12345|iOS 26/);
      // only metadata bytes changed: at most a few hundred bytes of a 1 KB file, the ftyp box is untouched
      expect(text(all.bytes.subarray(0, 24))).toBe(text(d.subarray(0, 24)));
    }
  });

  test("a HEIC whose meta box is cut short goes out unchanged, never half cleaned", () => {
    const d = b(HEIC).slice(0, 200);
    expect(stripPhoto(d, { location: true, device: true }).bytes).toBe(d);
  });

  test("both settings off, a broken file or another kind: the file goes out unchanged", () => {
    expect(stripPhoto(b(JPG), { location: false, device: false }).changed).toBe(false);
    const broken = b(JPG).slice(0, 40);
    const r = stripPhoto(broken, { location: true, device: true });
    expect(r.changed).toBe(false);
    expect(r.bytes).toBe(broken);
    const pdf = new TextEncoder().encode("%PDF-1.7 hello");
    expect(stripPhoto(pdf, { location: true, device: true }).bytes).toBe(pdf);
  });

  test("the settings: default on for Business Max, nothing for a package without the rows", () => {
    const rows = [
      { key: "privacy.strip_location", value: null, default_value: "true" },
      { key: "privacy.strip_device", value: "false", default_value: "true" },
    ];
    expect(stripWantFrom(rows)).toEqual({ location: true, device: false });
    expect(stripWantFrom(null)).toEqual({ location: false, device: false });
    expect(stripWantFrom([])).toEqual({ location: false, device: false });
  });
});
