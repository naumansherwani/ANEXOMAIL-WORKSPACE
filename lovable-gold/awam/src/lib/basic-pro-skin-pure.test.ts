import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { BASIC_PRO_GROUND, BASIC_PRO_LINE, BASIC_PRO_ORB, BASIC_PRO_SKIN_PLANS, BASIC_PRO_SKIN_TOKENS, basicProSkinCss, isBasicProSkin, wearsBasicProSkin } from "./basic-pro-skin-pure";
import { BUSINESS_SKIN_TOKENS, isBusinessSkin } from "./business-skin-pure";
import { orbFor } from "./fx";
import { isMaxSkin } from "./max-skin-pure";

const read = (rel: string) => readFileSync(new URL(rel, import.meta.url), "utf8");

describe("Basic and Pro look (his 16 Dec 2026 03:44 word: demo v2 in their own colours)", () => {
  test("only basic and pro switch it on; Business, Business Pro, Premium, Max never", () => {
    expect(isBasicProSkin("basic")).toBe(true);
    expect(isBasicProSkin("pro")).toBe(true);
    for (const p of ["business", "business_pro", "business_premium", "business_max", "", null, undefined, 3]) expect(isBasicProSkin(p)).toBe(false);
    for (const p of BASIC_PRO_SKIN_PLANS) {
      expect(isBusinessSkin(p)).toBe(false);
      expect(isMaxSkin(p)).toBe(false);
    }
  });
  test("an account with no plan yet keeps the plain look", () => {
    expect(wearsBasicProSkin("basic", "Choose your plan")).toBe(false);
    expect(wearsBasicProSkin("basic", "Basic")).toBe(true);
    expect(wearsBasicProSkin("pro", "Personal Pro")).toBe(true);
    expect(wearsBasicProSkin("business", "Business")).toBe(false);
  });
  test("locked colours (his 16 Dec 2026 04:16 word): Basic = C graphite and indigo, Pro = B Hub navy with a clean blue line", () => {
    expect(BASIC_PRO_LINE.basic).toEqual({ from: "#6366F1", mid: "#A5B4FC", to: "#E0E7FF" });
    expect(BASIC_PRO_LINE.pro).toEqual({ from: "#3E7BFA", mid: "#8FB8FF", to: "#E6EEFF" });
    expect(BASIC_PRO_GROUND.basic.top).toBe("#0E1014");
    expect(BASIC_PRO_GROUND.pro.top).toBe("#060B19");
    expect(BASIC_PRO_ORB.basic.core).toBe(orbFor("basic").core);
    expect(BASIC_PRO_ORB.pro.core).toBe(orbFor("pro").core);
    expect(BASIC_PRO_SKIN_TOKENS.pro["--primary"]).not.toBe(BUSINESS_SKIN_TOKENS.business["--primary"]);
    expect(BASIC_PRO_SKIN_TOKENS.basic["--primary"]).toBe(orbFor("basic").core);
    expect(BASIC_PRO_SKIN_TOKENS.pro["--primary"]).toBe(orbFor("pro").core);
    expect(BASIC_PRO_SKIN_TOKENS.basic["--background"]).not.toBe(BASIC_PRO_SKIN_TOKENS.pro["--background"]);
    expect(BASIC_PRO_SKIN_TOKENS.basic["--primary"]).not.toBe(BUSINESS_SKIN_TOKENS.business["--primary"]);
  });
  test("colours only: custom properties, scoped, nothing moves, no technology words", () => {
    for (const p of BASIC_PRO_SKIN_PLANS) {
      const css = basicProSkinCss(p);
      expect(css).not.toMatch(/animation|@keyframes|transition/);
      expect(css).not.toMatch(/WebTransport|QUIC|HTTP\/3|Rust|ML-DSA|Ed25519/);
      for (const line of css.split("\n")) expect(line.startsWith(`body[data-axplan="${p}"]`) || line.startsWith(`html:has(body[data-axplan="${p}"])`)).toBe(true);
      expect(css).toContain(`body[data-axplan="${p}"] .axmx-tile{`);
    }
  });
  test("wired: AppShell mounts it with one line and gives the tiles; the greeting art follows", () => {
    const shell = read("../components/app/AppShell.tsx");
    expect(shell).toContain("const basicProLook = wearsBasicProSkin(billed, copyName);");
    expect(shell).toContain("{basicProLook ? <BasicProSkin plan={billed} /> : null}");
    expect(shell).toContain("const planTiled = tiled || basicProLook;");
    expect(shell).toContain("const tiled = isMax || isBusinessSkin(billed);");
    expect(read("../components/app/dashboard/Greeting.tsx")).toContain("wearsBasicProSkin(billed, copyName) ? <GreetingIcon");
  });
});
