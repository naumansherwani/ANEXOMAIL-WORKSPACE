import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { MAX_DATA_URL, cropBox, dataUrlOk, dragCrop, findSubject, fitCrop, initials, pickProblem, pixelProblem, sniffMatches, sniffMime } from "./profile-photo-pure";

describe("awam profile photo, the Hub rules moulded for the awam site (his 24 Dec 2026 06:22 word)", () => {
  test("only JPG, PNG and WebP up to 1 GB, never an empty file", () => {
    expect(pickProblem({ type: "image/png", size: 5_000_000 })).toBeNull();
    expect(pickProblem({ type: "image/svg+xml", size: 10 })).toContain("JPG, PNG or WebP");
    expect(pickProblem({ type: "image/gif", size: 10 })).not.toBeNull();
    expect(pickProblem({ type: "image/jpeg", size: 0 })).toContain("empty");
    expect(pickProblem({ type: "image/jpeg", size: 1024 ** 3 + 1 })).toContain("1 GB");
  });
  test("the first bytes decide, never the name", () => {
    expect(sniffMime(new Uint8Array([0xff, 0xd8, 0xff, 0xe0]))).toBe("image/jpeg");
    expect(sniffMime(new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))).toBe("image/png");
    const webp = new Uint8Array([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50]);
    expect(sniffMime(webp)).toBe("image/webp");
    expect(sniffMatches("image/png", new Uint8Array([0xff, 0xd8, 0xff]))).toBe(false);
    expect(sniffMime(new TextEncoder().encode("<svg xmlns"))).toBeNull();
  });
  test("a decompression bomb or a tiny picture is refused before drawing", () => {
    expect(pixelProblem(20000, 20000)).toContain("too many pixels");
    expect(pixelProblem(40, 900)).toContain("too small");
    expect(pixelProblem(1200, 800)).toBeNull();
  });
  test("the crop stays inside the picture and a drag moves it the other way", () => {
    const b = cropBox(1000, 500, { zoom: 1, cx: 0, cy: 0.5 });
    expect(b).toEqual({ sx: 0, sy: 0, side: 500 });
    const c = dragCrop({ zoom: 2, cx: 0.5, cy: 0.5 }, 30, 0, 1000, 1000, 300);
    expect(c.cx).toBeLessThan(0.5);
  });
  test("only a small WebP or JPEG data address within the server rule is ever sent", () => {
    expect(dataUrlOk("data:image/webp;base64,AAAA")).toBe(true);
    expect(dataUrlOk("data:image/jpeg;base64,ab+/=")).toBe(true);
    expect(dataUrlOk("data:image/png;base64,AAAA")).toBe(false);
    expect(dataUrlOk("data:image/webp;base64," + "A".repeat(MAX_DATA_URL))).toBe(false);
    expect(dataUrlOk("data:image/webp;base64,AA AA")).toBe(false);
    expect(MAX_DATA_URL).toBeLessThan(180_000);
  });
  test("auto fit finds a dark square on a plain light picture", () => {
    const w = 96, h = 96, d = new Uint8Array(w * h * 4).fill(240);
    for (let y = 30; y < 60; y++) for (let x = 40; x < 70; x++) { const i = (y * w + x) * 4; d[i] = d[i + 1] = d[i + 2] = 10; }
    const f = findSubject({ data: d, width: w, height: h });
    expect(f).not.toBeNull();
    const c = fitCrop(960, 960, f);
    expect(c.cx).toBeGreaterThan(0.5); expect(c.cy).toBeLessThan(0.5);
  });
  test("initials for a person with no photo", () => {
    expect(initials("Nauman Sherwani")).toBe("NS");
    expect(initials("")).toBe("?");
  });
  test("the Account page opens the photo dialog; the old 130 KB file box is gone; nothing is imported from the Hub", () => {
    const page = readFileSync("src/routes/app.account.tsx", "utf8");
    expect(page).toContain("<ProfilePhotoDialog");
    expect(page).not.toContain("130_000");
    for (const f of ["src/lib/profile-photo-pure.ts", "src/lib/profile-photo.ts", "src/components/app/account/ProfilePhotoDialog.tsx"]) {
      const t = readFileSync(f, "utf8");
      expect(t).not.toMatch(/from ["'][^"']*desk/);
      expect(t).not.toMatch(/from ["'][^"']*founder/);
    }
    const dlg = readFileSync("src/components/app/account/ProfilePhotoDialog.tsx", "utf8");
    for (const w of ["Move and zoom", "Auto fit", "Remove current photo", "location data is removed"]) expect(dlg).toContain(w);
  });
});
