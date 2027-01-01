import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";

import { agreedNow, POLICIES, policyPlain, sha256Hex, type PolicyId } from "./policy-text";

const read = (f: string) => readFileSync(new URL(`../../${f}`, import.meta.url), "utf8");

describe("the texts a person agrees to (his 1 Jan 2027 03:15 word)", () => {
  it("the page and the database hold the same letters", async () => {
    const sql = read("docs/cursor-work/sql/E297_one_account.sql") + read("docs/cursor-work/sql/E298_passkey_first.sql") + read("docs/cursor-work/sql/E299_fair_blocks.sql") + read("docs/cursor-work/sql/E300_browser_wall.sql");
    for (const id of ["terms", "privacy"] as PolicyId[]) {
      const plain = policyPlain(POLICIES[id]);
      expect(sql.includes(plain)).toBe(true);
      expect((await agreedNow())[id]).toEqual({ version: POLICIES[id].version, sha256: await sha256Hex(plain) });
    }
  });
  it("his three points stand on the privacy page", () => {
    const p = policyPlain(POLICIES.privacy);
    expect(p).toContain("an unverified device used to reach 3 or more accounts, or to create 3 or more separate workspaces within 24 hours, is marked for review (excluding verified organization admins provisioning team seats).");
    for (const s of POLICIES.privacy.sections) for (const b of s.blocks ?? []) expect(b.lead.length > 3 && /[.:]$/.test(b.lead)).toBe(true);
    for (const r of ["180 days", "30 days", "90 days after the decision", "the files are deleted 90 days after the decision.", "72 hours."]) expect(p).toContain(r);
    for (const id of ["what-we-check", "how-it-is-protected", "what-happens"]) expect(POLICIES.privacy.sections.some((s) => s.id === id)).toBe(true);
  });
  it("nothing is ticked for him and both sign-ups ask", () => {
    for (const f of ["src/routes/create-workspace.tsx", "src/routes/auth.tsx"]) {
      const s = read(f);
      expect(s).toContain("<AgreeBox");
      expect(s).toContain("const [agreed, setAgreed] = useState(false)");
      expect(s).not.toContain("setAgreed(true)");
    }
    expect(read("src/lib/signup-flow.ts").match(/rpc\("signup\.open", \{ key, \.\.\.f, agree, device_proof \}\)/g)?.length).toBe(2);
  });
  it("no word a visitor can not understand, and nothing that is not true", () => {
    const all = policyPlain(POLICIES.terms) + policyPlain(POLICIES.privacy);
    for (const w of ["Postgres", "Rust", "SHA-", "Switzerland", "Swiss", "multi-factor", "2FA"]) expect(all.includes(w)).toBe(false);
  });
});
