import { expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { POLICIES, type PolicyId } from "./policy-text";
import { PAGE_ANSWERS, WHAT_IS } from "./what-is";

const read = (f: string) => readFileSync(new URL(`../routes/${f}.tsx`, import.meta.url), "utf8");
const file: Record<string, string> = { "/": "index", "/security": "security", "/ownership": "ownership", "/docs": "docs", "/plans": "plans" };
const lands = (to: string, hash: string) => {
  const s = read(file[to] ?? to.slice(1));
  // the privacy and terms pages draw their sections from the one text that the database holds too
  const doc = /POLICIES\.(terms|privacy)/.exec(s)?.[1] as PolicyId | undefined;
  if (doc && POLICIES[doc].sections.some((q) => q.id === hash)) return true;
  return s.includes(`id="${hash}"`) || s.includes(`id: "${hash}"`) || s.toLowerCase().includes(`title: "${hash.replaceAll("-", " ")}"`);
};

test("his 31 Dec 2026 21:39 word: every badge says what it is, what it does for you and how to check it, and its way leads to a real place", () => {
  for (const [k, w] of Object.entries(WHAT_IS)) {
    for (const t of [w.title, w.what, w.you, w.check, w.go.words]) expect(t.length, k).toBeGreaterThan(3);
    expect(w.you, k).not.toBe(w.what);
    expect(Object.keys(file), k).toContain(w.go.to);
    if (w.go.hash) expect(lands(w.go.to, w.go.hash), `${k} -> ${w.go.to}#${w.go.hash}`).toBe(true);
  }
});

test("every page says which questions it answers, and every question leads to its answer", () => {
  for (const [page, list] of Object.entries(PAGE_ANSWERS)) {
    expect(read(page), page).toContain(`<PageAnswers page="${page}"`);
    for (const a of list) expect(lands(a.to ?? `/${page}`, a.hash!), `${page}: ${a.q}`).toBe(true);
  }
});

test("no page promises what is not there", () => {
  const all = ["index", "security", "ownership", "partners", "enterprise", "status", "privacy", "docs"].map(read).join("\n");
  for (const w of ["multi-factor", "two-factor", "four minutes", "Proton bridge", "mailto:moveyourbusiness", "release gate runs", "stay invisible"]) expect(all).not.toContain(w);
});
