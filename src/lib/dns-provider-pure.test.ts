import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { dnsProviderHint, providerFromLookup, safeLoginUrl } from "./dns-provider-pure";

const banned: string[] = JSON.parse(readFileSync("docs/claude/VENDOR-BAN-LIST.json", "utf8")).banned;

describe("DNS provider hint (SQL E247 through mail.domains.lookup)", () => {
  test("a server match names the provider, with its tab or the general steps", () => {
    expect(providerFromLookup({ provider: { slug: "namecheap", name: "Namecheap", login_url: "https://www.namecheap.com/myaccount/login/", verdict: "match" } }))
      .toEqual({ id: "namecheap", label: "Namecheap", url: "https://www.namecheap.com/myaccount/login/", fromServer: true });
    expect(providerFromLookup({ provider: { slug: "hetzner", name: "Hetzner", login_url: "https://accounts.hetzner.com/login", verdict: "match" } })?.id).toBe("other");
  });
  test("partial, mixed and none name nobody: the customer does it by hand", () => {
    for (const v of ["partial", "mixed", "none"]) {
      expect(providerFromLookup({ provider: { slug: "godaddy", name: "GoDaddy", verdict: v } })).toBeNull();
    }
    expect(dnsProviderHint({ ns: ["ns1.domaincontrol.com"], provider: { verdict: "none" } })).toBeNull();
  });
  test("a bad login link never becomes a link", () => {
    for (const u of ["http://x.com/", "https://user@x.com/", "https://x.com:8443/", "https://x.com/?a=1", "javascript:alert(1)", "https://x.com/#f", 5, null]) {
      expect(safeLoginUrl(u)).toBe("");
    }
    expect(safeLoginUrl("https://accounts.hetzner.com/login")).toBe("https://accounts.hetzner.com/login");
  });
  test("a bad slug or name from a damaged answer names nobody", () => {
    expect(providerFromLookup({ provider: { slug: "Bad Slug", name: "X", verdict: "match" } })).toBeNull();
    expect(providerFromLookup({ provider: { slug: "ok-slug", name: "", verdict: "match" } })).toBeNull();
  });
  test("an engine without the provider field falls back to the old patterns", () => {
    expect(dnsProviderHint({ ns: ["dns1.registrar-servers.com."] })?.id).toBe("namecheap");
    expect(dnsProviderHint({ ns: ["ns1.unknown.example"] })).toBeNull();
  });
  test("the banned vendor is named nowhere in the page code of step 2 (his 13 Nov law, his 16 Dec word)", () => {
    for (const f of ["src/lib/dns-provider-pure.ts", "src/routes/app.domains.tsx"]) {
      const src = readFileSync(f, "utf8").toLowerCase();
      for (const b of banned) expect(src.includes(b)).toBe(false);
    }
  });
});
