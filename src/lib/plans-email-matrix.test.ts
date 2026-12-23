// His 23 Dec 2026 05:36 word: the pricing page and the cards say what each package gets for email attachments.
// His 23 Dec 2026 06:05 word: only moat and wow features stay; parts upload, undo, compose window, formatting, warnings and footer rows are off the page.
import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";

import { ALL_PLAN_CARDS } from "./plans";

const OFF = ["Large attachments sent in checked parts", "Undo send window", "Compose in its own window", "Formatting (bold, lists", "Warnings for outside and look-alike", "Company footer added to every mail"];
const OFF_CARD = ["Large files are sent in parts", "Write mail in its own window", "Formatting, send-later choices", "Warnings for outside and look-alike addresses", "Your company footer added"];

describe("email and attachments on the pricing page and the cards", () => {
  const page = readFileSync("src/routes/plans.tsx", "utf8");
  it("the matrix keeps the attachment size and the virus check, and none of the removed rows", () => {
    for (const l of ['group: "Email and attachments"', 'label: "Email attachment size"', "Every attachment checked for viruses"]) expect(page).toContain(l);
    for (const l of OFF) expect(page.includes(`label: "${l}`)).toBe(false);
  });
  it("every card names the virus check and no card carries a removed line", () => {
    for (const c of ALL_PLAN_CARDS) {
      expect(c.features).toContain("Every attachment is checked for viruses before it is stored");
      for (const l of OFF_CARD) expect(c.features.some((f) => typeof f === "string" && f.startsWith(l))).toBe(false);
    }
  });
});
