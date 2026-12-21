import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { ALL_PLAN_CARDS } from "./plans";
import { isParked, isSoonHeading, isSoonLine, parkedFor, soonText } from "./coming-soon-pure";
import { isPlanHeading } from "./calendar-plan-pure";

const read = (p: string) => readFileSync(new URL(`../${p}`, import.meta.url), "utf8");

describe("Coming soon: Managed Move-In and ANEXOChat parked (his 21 Dec 2026 22:42 word)", () => {
  test("both products are parked and their paths are known", () => {
    expect(isParked("managed_move_in")).toBe(true);
    expect(isParked("anexochat")).toBe(true);
    expect(parkedFor("/move-in")).toBe("managed_move_in");
    expect(parkedFor("/app/movein")).toBe("managed_move_in");
    expect(parkedFor("/app/chat")).toBe("anexochat");
    expect(parkedFor("/plans")).toBeNull();
  });

  test("every ANEXOChat line on every card is a Coming soon line, never a tick", () => {
    for (const p of ALL_PLAN_CARDS) {
      for (const f of p.features) {
        if (/ANEXOChat|in chat|video calls/i.test(f)) {
          expect(isSoonLine(f) || isSoonHeading(f)).toBe(true);
        }
      }
    }
  });

  test("the four business cards carry an ANEXOChat Coming soon heading; the soon marks never clash with a heading", () => {
    for (const id of ["business", "business_pro", "business_premium", "business_max"]) {
      const p = ALL_PLAN_CARDS.find((x) => x.id === id);
      expect(p?.features.some((f) => isSoonHeading(f) && soonText(f) === "ANEXOChat")).toBe(true);
    }
    expect(isPlanHeading("#~ ANEXOChat")).toBe(false);
  });

  test("no page books Managed Move-In or opens ANEXOChat: buttons are Coming soon, checkout closed", () => {
    expect(read("routes/move-in.tsx")).not.toContain("<CheckoutButton");
    expect(read("routes/move-in.tsx")).toContain('ComingSoonButton label="Book this move"');
    expect(read("routes/index.tsx")).not.toContain('to="/migration"');
    expect(read("routes/migration.tsx")).not.toContain('href="mailto:moveyourbusiness');
    expect(read("routes/app.chat.tsx")).toContain('<ParkedPage product="anexochat"');
    expect(read("routes/app.movein.tsx")).toContain('<ParkedPage product="managed_move_in"');
    expect(read("components/app/chat/ChatRailLink.tsx")).toContain('isParked("anexochat")');
    expect(read("components/site/SiteNav.tsx")).toContain('{ key: "chat", to: "/anexochat", soon: true }');
    expect(read("components/site/ComingSoon.tsx")).toContain("cursor-not-allowed");
  });
});
