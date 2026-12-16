import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { BUSINESS_LINE, BUSINESS_ORB, BUSINESS_SKIN_PLANS, BUSINESS_SKIN_TOKENS, businessSkinCss, isBusinessSkin } from "./business-skin-pure";
import { orbFor } from "./fx";
import { isMaxSkin } from "./max-skin-pure";

const read = (rel: string) => readFileSync(new URL(rel, import.meta.url), "utf8");

describe("Business and Business Pro look (his 16 Dec 2026 word)", () => {
  test("only business and business_pro switch it on; Max, Premium, Basic, Pro never", () => {
    expect(isBusinessSkin("business")).toBe(true);
    expect(isBusinessSkin("business_pro")).toBe(true);
    for (const p of ["basic", "pro", "business_premium", "business_max", "", null, undefined, 5]) expect(isBusinessSkin(p)).toBe(false);
    expect(isMaxSkin("business")).toBe(false);
  });
  test("each package has its own token block, values are the approved demo colours", () => {
    expect(BUSINESS_SKIN_PLANS).toEqual(["business", "business_pro"]);
    expect(BUSINESS_SKIN_TOKENS.business).not.toBe(BUSINESS_SKIN_TOKENS.business_pro);
    expect(BUSINESS_SKIN_TOKENS.business["--background"]).toBe("#060B19");
    expect(BUSINESS_SKIN_TOKENS.business_pro["--muted-foreground"]).toBe("#9FB3D6");
    expect(BUSINESS_LINE).toEqual({ from: "#4a76c4", mid: "#8FB8FF", to: "#FFAA46" });
  });
  test("colours only: custom properties, scoped, nothing moves, no technology words", () => {
    for (const p of BUSINESS_SKIN_PLANS) {
      const css = businessSkinCss(p);
      expect(css).toContain(`body[data-axplan="${p}"]`);
      expect(css).not.toMatch(/animation|@keyframes|transition/);
      expect(css).not.toMatch(/WebTransport|QUIC|HTTP\/3|Rust|ML-DSA|Ed25519/);
      for (const line of css.split("\n")) expect(line.startsWith(`body[data-axplan="${p}"]`) || line.startsWith(`html:has(body[data-axplan="${p}"])`)).toBe(true);
    }
  });
  test("the ambient edge of both plans wears the saved line colours; Max keeps its own", () => {
    for (const p of BUSINESS_SKIN_PLANS) {
      expect(orbFor(p).core).toBe(BUSINESS_ORB[p].core);
      expect(orbFor(p).glow).toBe(BUSINESS_ORB[p].glow);
      expect(orbFor(p).ring).toBe(BUSINESS_ORB[p].ring);
    }
    expect(orbFor("business_max").core).toBe("#2F6FD0");
  });
  test("widgets and icons get colours like Max (his 03:06 word): rail tiles, phone tiles, chat tile, greeting art", () => {
    const shell = read("../components/app/AppShell.tsx");
    expect(shell).toContain("const tiled = isMax || isBusinessSkin(billed);");
    expect(shell).toContain("const railTiled = planTiled || premiumLook;"); // 17 Dec 2026: the rail flag = planTiled plus the Premium look
    expect(shell).toContain("tiles={railTiled}");
    expect(shell).toContain("tile={railTiled}");
    for (const p of BUSINESS_SKIN_PLANS) expect(businessSkinCss(p)).toContain(`body[data-axplan="${p}"] .axmx-tile{`);
    expect(read("../components/app/dashboard/Greeting.tsx")).toContain("isMaxSkin(billed) || isBusinessSkin(billed)");
  });
  test("AppShell mounts it for these two plans only, with one line", () => {
    const shell = read("../components/app/AppShell.tsx");
    expect(shell).toContain("{isBusinessSkin(billed) ? <BusinessSkin plan={billed} /> : null}");
  });
});
