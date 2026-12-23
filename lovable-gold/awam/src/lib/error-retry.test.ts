import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { CURE_WINDOW_MS, errorCure, nextCure } from "./error-retry";

describe("page errors that cure themselves", () => {
  test("kinds", () => {
    expect(errorCure(new TypeError("Failed to fetch dynamically imported module: https://x/a.js"))).toBe("reload");
    expect(errorCure(new Error("Failed to execute 'removeChild' on 'Node': The node to be removed is not a child of this node."))).toBe("reload");
    expect(errorCure(new TypeError("Failed to fetch"))).toBe("wait");
    expect(errorCure(new TypeError("Cannot read properties of undefined (reading 'x')"))).toBe("none");
    expect(errorCure(null)).toBe("none");
  });
  test("two tries in two minutes, then the page is shown", () => {
    const a = nextCure([], 1000)!;
    const b = nextCure(a, 2000)!;
    expect(nextCure(b, 3000)).toBeNull();
    expect(nextCure(b, 2001 + CURE_WINDOW_MS)).not.toBeNull();
  });
  test("wired in the root route", () => {
    const r = readFileSync("src/routes/__root.tsx", "utf8");
    expect(r).toContain("errorCure(error)");
    expect(r).toContain("nextCure(");
  });
});
