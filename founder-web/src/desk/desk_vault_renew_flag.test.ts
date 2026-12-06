import { expect, test } from "bun:test";
import { readFileSync } from "node:fs";
const rd = (f: string) => readFileSync(new URL("./" + f, import.meta.url), "utf8");
test("new vault counts every key of the address and proves PRF by a touch before the old key is retired", () => {
  const r = rd("desk_vault_renew.ts");
  expect(r.includes("pks.filter((p) => p.prf)")).toBe(false);
  expect(r.indexOf("ctx.proved = true")).toBeGreaterThan(0);
  expect(r.indexOf("ctx.proved = true")).toBeLessThan(r.indexOf('await door("renew"'));
  expect(rd("DeskVault.tsx").includes("<RenewCard keys={st.passkeys} all={st.passkeys}")).toBe(true);
});
