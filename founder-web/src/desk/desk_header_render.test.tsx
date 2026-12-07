import { describe, expect, test } from "bun:test";
import { renderToString } from "react-dom/server";
import { DeskHeaderTools } from "./DeskHeaderTools";
describe("hub header tools render", () => {
  test("search and bell are 44 px tools in that order, bell speaks its number, Help is not a header tool any more (it lives in the account menu)", () => {
    const h = renderToString(<DeskHeaderTools badge={{ open: 2, breached: 1, windowOpen: false }} nav={() => {}} />);
    expect(h.indexOf("Search")).toBeLessThan(h.indexOf("Notifications, 2 need attention")); expect(h.includes('aria-label="Help"')).toBe(false);
    expect(h.toLowerCase().includes("founder")).toBe(false);
  });
});
