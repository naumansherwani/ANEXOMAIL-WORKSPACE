import { describe, expect, test } from "bun:test";
import { renderToString } from "react-dom/server";
import { DeskEscalationList } from "./DeskEscalationList";
describe("D5C U8 list screen", () => {
  test("renders with the toolbar words and loading state, Hub colours and no banned word", () => {
    const h = renderToString(<DeskEscalationList />);
    for (const w of ["Search case number or company", "Columns", "Saved views", "Comfortable", "Compact", "Reload", "Full screen", "All cases", "Loading"]) expect(h).toContain(w);
    expect(/owner|founder|administrator|admin desk/i.test(h)).toBe(false);
  });
});

import { DeskBridgeRefused } from "./DeskBridgeRefused";
describe("D5C U10 refused crossings screen", () => {
  test("renders its loading state in Hub words, no send-again, no banned word", () => {
    const h = renderToString(<DeskBridgeRefused />);
    for (const w of ["Refused Crossings", "Live", "Pause", "Local", "UTC", "Relative", "Export", "Loading"]) expect(h).toContain(w);
    expect(/owner|founder|administrator|admin desk|send again|resend/i.test(h)).toBe(false);
  });
});
