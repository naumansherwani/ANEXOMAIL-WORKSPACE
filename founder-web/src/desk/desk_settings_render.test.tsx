import { describe, expect, test } from "bun:test";
import { renderToString } from "react-dom/server";
import { DeskSettings } from "./DeskSettings";
describe("hub settings render", () => {
  test("the list shows every page but AI, the open page is Appearance with the old rows and the new ones, no banned word", () => {
    const h = renderToString(<DeskSettings />);
    for (const t of ["Personal", "Workspace", "Appearance", "Notifications", "Privacy", "Time machine", "Drift and schedule", "About"]) expect(h.includes(t)).toBe(true);
    for (const t of ["Account button look", "Show speed number", "Text size", "Density", "Reduce motion", "High-contrast focus ring"]) expect(h.includes(t)).toBe(true);
    expect(h.toLowerCase().includes("ai settings")).toBe(false);
    for (const w of ["founder", "administrator", "admindesk"]) expect(h.toLowerCase().includes(w)).toBe(false);
  });
});
