import { expect, test } from "bun:test";
import { DEFAULT_HOST, NEW_HOST, hubHost, HUB_HOST, wtUrl } from "./desk_host_pure";
import { RP_ID } from "./desk_vault_pure";
import { DESK_HOST } from "./desk_pure";
import { readFileSync } from "node:fs";

test("MIG-1: known names are used, any case", () => {
  expect(hubHost(NEW_HOST)).toBe(NEW_HOST);
  expect(hubHost("CommandCenterOS.anexomail.com")).toBe(NEW_HOST);
  expect(hubHost(DEFAULT_HOST)).toBe(NEW_HOST);
});
test("MIG-1: any other name falls back to today's live name", () => {
  for (const bad of ["", null, undefined, "evil.com", "founderworkspace.anexomail.com", "commandcenteros.anexomail.com.evil.com", "localhost"]) expect(hubHost(bad)).toBe(DEFAULT_HOST);
});
test("MIG-1: without a browser everything equals today's values", () => {
  expect(HUB_HOST).toBe(DEFAULT_HOST); expect(RP_ID).toBe(DEFAULT_HOST); expect(DESK_HOST).toBe(DEFAULT_HOST);
  expect(wtUrl()).toBe("https://commandcenteros.anexomail.com:4400/wt/bridge");
  expect(wtUrl(NEW_HOST)).toBe("https://commandcenteros.anexomail.com:4400/wt/bridge");
});
test("MIG-1: no Hub page file writes a host name by hand any more", () => {
  for (const f of ["desk_pure.ts", "desk_vault_pure.ts", "desk_stream.ts"]) expect(readFileSync(new URL("./" + f, import.meta.url), "utf8")).not.toContain("admindesk.anexomail.com");
});
test("FR-8: the retired name is not on the closed list and falls back to the one Hub name", () => {
  const old = ["admin", "desk.anexomail.com"].join("");
  expect(hubHost(old)).toBe(NEW_HOST); expect(hubHost(old.toUpperCase())).toBe(NEW_HOST);
  expect(readFileSync(new URL("./desk_host_pure.ts", import.meta.url), "utf8")).not.toContain(old);
});
