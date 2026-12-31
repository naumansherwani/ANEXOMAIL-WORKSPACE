import { expect, test } from "bun:test";

import { isMissingFile } from "./missing-file";

test("only a missing page file loads the page again, never an engine that did not answer", () => {
  for (const t of ["Failed to fetch dynamically imported module: https://anexomail.com/assets/a-1.js", "error loading dynamically imported module: x", "Importing a module script failed.", "Unable to preload CSS for /assets/a.css"])
    expect(isMissingFile(new Error(t))).toBe(true);
  for (const t of ["sign-in road not ready: no_keys", "Failed to fetch", "", undefined, null, 7]) expect(isMissingFile(typeof t === "string" ? new Error(t) : t)).toBe(false);
});
