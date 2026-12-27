import { beforeEach, describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { HANDOFF_MS, loaderGone, loaderSettled, loaderShown, resetLoaderHandoff } from "./loader-handoff";

const read = (p: string) => readFileSync(new URL(`../${p}`, import.meta.url), "utf8");

describe("one loading screen for the whole website (his 28 Dec 2026 03:17 word)", () => {
  beforeEach(() => resetLoaderHandoff());

  test("the old sign-in screen is gone and the sign-in moment shows the one loading scene", () => {
    const s = read("components/site/CinematicSplash.tsx");
    expect(s).toContain("<WorkspaceLoader />");
    expect(s).not.toContain("one surface");
    expect(s).not.toContain("ANEXOMAIL Workspace");
  });

  test("every full-page loading says Loading your workspace with the original A", () => {
    const loader = read("components/app/WorkspaceLoader.tsx");
    expect(loader).toContain('t("Loading your workspace")');
    expect(loader).toContain("<BrandMark compact home={false}");
    expect(read("components/site/BootSplash.tsx")).toContain("Loading your workspace");
    expect(read("routes/__root.tsx")).toContain("<WorkspaceLoader />");
    expect(read("routes/__root.tsx")).not.toContain("animate-spin");
    expect(read("routes/checkout.done.tsx")).toContain('if (view === "loader") return <WorkspaceLoader />;');
  });

  test("a hand-over starts assembled; a fresh visit flies in", () => {
    expect(loaderSettled(10_000)).toBe(false);
    loaderShown();
    expect(loaderSettled(10_000)).toBe(true);
    loaderGone(10_000);
    expect(loaderSettled(10_000 + HANDOFF_MS - 1)).toBe(true);
    expect(loaderSettled(10_000 + HANDOFF_MS)).toBe(false);
  });
});
