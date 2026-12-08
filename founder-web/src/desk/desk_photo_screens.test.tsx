// HUB PART 3f PROFILE PHOTO screens + RULE 52 ADVANCE security (his 8 Dec 2026 20:51 and 20:53 orders). Pure rules, source rules and one render.
import { expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { renderToStaticMarkup } from "react-dom/server";
import { DeskAvatar } from "./DeskAvatar";
import { MAX_PIXELS, dataUrl, pixelProblem, safeToShow, sniffMatches, sniffMime } from "./desk_photo_pure";

const src = (f: string) => readFileSync(new URL(f, import.meta.url), "utf8");
const jpeg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 0, 0, 0, 0, 0, 0, 0, 0]);
const png = new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 0]);
const webp = new Uint8Array([0x52, 0x49, 0x46, 0x46, 1, 0, 0, 0, 0x57, 0x45, 0x42, 0x50]);
const svg = new TextEncoder().encode("<svg xmlns='http://www.w3.org/2000/svg'><script>alert(1)</script></svg>");
const gif = new Uint8Array([0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 0, 0, 0, 0, 0, 0]);

test("magic bytes decide the kind, never the name: jpeg, png, webp only; svg and gif refused", () => {
  expect(sniffMime(jpeg)).toBe("image/jpeg"); expect(sniffMime(png)).toBe("image/png"); expect(sniffMime(webp)).toBe("image/webp");
  expect(sniffMime(svg)).toBeNull(); expect(sniffMime(gif)).toBeNull(); expect(sniffMime(new Uint8Array())).toBeNull();
  expect(sniffMatches("image/png", jpeg)).toBe(false);   // a renamed file
  expect(sniffMatches("image/jpeg", jpeg)).toBe(true);
});
test("a stored picture is shown only when its first bytes are the kind the signed answer named", () => {
  expect(safeToShow("image/webp", webp)).toBe(true); expect(safeToShow("image/jpeg", jpeg)).toBe(true);
  expect(safeToShow("image/webp", jpeg)).toBe(false); expect(safeToShow("image/png", png)).toBe(false); expect(safeToShow("image/webp", svg)).toBe(false);
  expect(dataUrl("image/webp", "AAAA")).toBe("data:image/webp;base64,AAAA");
});
test("decompression bomb: too many pixels, nothing, or too small is refused with plain words", () => {
  expect(pixelProblem(4000, 3000)).toBeNull(); expect(MAX_PIXELS).toBe(120_000_000);
  expect(pixelProblem(12000, 12000)).toContain("too many pixels"); expect(pixelProblem(0, 100)).toContain("could not be read"); expect(pixelProblem(Number.NaN, 5)).toContain("could not be read"); expect(pixelProblem(32, 500)).toContain("too small");
});
test("source rules: signed doors only, strict page policy kept (no blob: address), no remote script, original never sent", () => {
  const all = src("./desk_photo.ts") + src("./desk_photo_pure.ts") + src("./desk_photo_store.ts") + src("./DeskPhoto.tsx") + src("./DeskAvatar.tsx");
  expect(all).not.toMatch(/\bfetch\(/); expect(all).not.toContain("XMLHttpRequest"); expect(all).not.toContain("WebSocket"); expect(all).not.toContain("createObjectURL"); expect(all).not.toMatch(/["`']blob:/); expect(all).not.toContain("dangerouslySetInnerHTML"); expect(all).not.toContain("innerHTML");
  expect(src("./desk_photo.ts")).toContain("safeToShow(g.mime, bytes)"); expect(src("./desk_photo.ts")).toContain("sniffMatches(file.type"); expect(src("./desk_photo.ts")).toContain("pixelProblem(bmp.width");
  expect(src("../../../docs/claude/anexomail-command-center/admin-desk/server/src/main.rs")).toContain("img-src 'self' data:;");
});
test("wiring: the account menu opens the dialog, the shell loads and forgets the pictures, Settings has the Change photo row, /me carries the id", () => {
  const shell = src("./DeskShell.tsx"), set = src("./DeskSettings.tsx");
  expect(shell).toContain("openPhotoDialog()"); expect(shell).not.toContain('role="menuitem" disabled>Profile and photo'); expect(shell).toContain("<DeskPhotoDialog me={me} />"); expect(shell).toContain("refreshPhotos()"); expect(shell).toContain("forgetPhotos()"); expect(shell).toContain("PHOTO_AV_CSS");
  expect(set).toContain("Change photo"); expect(set).toContain("openPhotoDialog()");
  expect(src("../../../docs/claude/anexomail-command-center/admin-desk/server/src/door.rs")).toContain('"id": r.get(4)');
});
test("dialog words: his picked demo screens, 44 px controls, Esc closes, keyboard moves the crop", () => {
  const d = src("./DeskPhoto.tsx");
  for (const w of ["Profile and photo", "Move and zoom", "Saving your photo", "Upload a photo", "Change profile photo", "Remove current photo", "Save photo", "Choose another", "Made smaller on this device, location data removed", "Sending it safely", "Checking it"]) expect(d).toContain(w);
  expect(d).toContain("min-height:44px"); expect(d).toContain('e.key === "Escape"'); expect(d).toContain("ArrowLeft"); expect(d).toContain('role="dialog" aria-modal="true"'); expect(d).toContain("prefers-reduced-motion");
});
test("avatar: initials when there is no picture, never a broken image", () => {
  const h = renderToStaticMarkup(<DeskAvatar owner="11111111-1111-4111-8111-111111111111" name="Ayesha Khan" px={32} />);
  expect(h).toContain("AK"); expect(h).not.toContain("<img"); expect(h).toContain('aria-hidden="true"');
});
