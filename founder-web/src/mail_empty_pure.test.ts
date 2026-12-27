// Empty folder rules (his 27 Dec 2026 10:18 word): plain words per folder, no address card, the founder's own crystal.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { ALL_FOLDERS } from "./mail_folders_pure";
import { emptyCopy, emptyTint, pickPainter, rgb01, ringPoints } from "./mail_empty_pure";

describe("founder empty folder", () => {
  test("every folder has its own plain words, never the old address card", () => {
    for (const f of ALL_FOLDERS) {
      const w = emptyCopy(f.key);
      expect(w.title.endsWith(" is empty")).toBe(true);
      expect(w.line.length).toBeGreaterThan(5);
      expect(w.line).not.toMatch(/ready|address|sealed|database|server/i);
    }
  });
  test("tint comes from the folder palette and bad colours fall back", () => {
    expect(emptyTint("inbox")).toMatch(/^#[0-9a-f]{6}$/i);
    expect(rgb01("#ff0000")).toEqual([1, 0, 0]);
    expect(rgb01("red")).toEqual(rgb01("#5aa9f0"));
  });
  test("ring points all sit on the radius and painter order is WebGPU, WebGL2, CSS", () => {
    const p = ringPoints(24, 1.5, 0.4);
    expect(p.length).toBe(72);
    for (let i = 0; i < p.length; i += 3) expect(Math.abs(Math.hypot(p[i], p[i + 1], p[i + 2]) - 1.5)).toBeLessThan(1e-9);
    expect(pickPainter({ gpu: true, webgl2: true })).toBe("webgpu");
    expect(pickPainter({ gpu: false, webgl2: true })).toBe("webgl");
    expect(pickPainter({ gpu: false, webgl2: false })).toBe("css");
  });
  test("the live mailbox no longer draws the ready card and uses MailEmpty for every empty folder", () => {
    const s = readFileSync(new URL("./MailBox.tsx", import.meta.url), "utf8");
    expect(s).not.toContain("Your inbox is ready");
    expect(s).not.toContain("mx-ready");
    expect(s).toContain("<MailEmpty k={view} />");
  });
});
