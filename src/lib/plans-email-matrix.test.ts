// His 23 Dec 2026 05:36 word: the pricing page and the cards say what each package gets for email and attachments.
import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";

import { ALL_PLAN_CARDS } from "./plans";

describe("email and attachments on the pricing page and the cards", () => {
  const page = readFileSync("src/routes/plans.tsx", "utf8");
  it("the feature matrix has its own Email and attachments group with the size, virus check, parts, undo and the Max compose", () => {
    for (const l of ['group: "Email and attachments"', 'label: "Email attachment size"', "Every attachment checked for viruses", "Large attachments sent in checked parts", "Undo send window", "Compose in its own window"]) expect(page).toContain(l);
  });
  it("every card names the virus check; the four Business cards name the parts; only Max names its compose window", () => {
    for (const c of ALL_PLAN_CARDS) {
      expect(c.features).toContain("Every attachment is checked for viruses before it is stored");
      const parts = c.features.includes("Large files are sent in parts and carry on if the connection drops");
      expect(parts).toBe(c.id !== "basic" && c.id !== "pro");
      expect(c.features.includes("Write mail in its own window: move it, resize it, make it full screen")).toBe(c.id === "business_max");
    }
  });
});
