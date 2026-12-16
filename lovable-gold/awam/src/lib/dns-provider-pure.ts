/**
 * Which DNS provider carries a customer's domain, for the Domains page step 2 (AW-DNS-PROVIDERS, his 16 Dec 2026 22:12 word).
 *
 * The SERVER decides: mail.domains.lookup reads the domain's nameservers through the server's OWN resolver and asks SQL E247
 * (dns_provider_seen_record247 -> dns_provider_match247, his list of providers). The answer travels the signed mail. road, so the
 * Rust WASM kernel checks Ed25519 AND ML-DSA-65, the HMAC-SHA256 and the HMAC-SHA512 seal before this file ever sees it.
 * Only the verdict "match" names a provider; "partial", "mixed" and "none" mean the customer adds the records by hand (general steps).
 * This file re-checks the login link (https only, no user part, no port) so a bad value can never become a link on the page.
 * Pure and tested (dns-provider-pure.test.ts); no network, no storage.
 */

export type LookupProvider = {
  slug?: string | null;
  name?: string | null;
  login_url?: string | null;
  verdict?: string | null;
  source?: string | null;
};

export type ProviderHint = { id: string; label: string; url: string; fromServer: boolean };

/** The tabs that carry their own steps on the page. Every other provider uses the general steps ("other"). */
export const STEP_TABS = ["namecheap", "godaddy"] as const;

/** A login link may be shown only when it is plain https on a DNS name: no user part, no port, no query, no fragment. */
export function safeLoginUrl(u: unknown): string {
  if (typeof u !== "string" || u.length > 300) return "";
  return /^https:\/\/[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+(\/[A-Za-z0-9._~/%-]*)?$/.test(u) ? u : "";
}

/** The provider the server named, only for the verdict "match"; anything else is null (by hand). */
export function providerFromLookup(found: { provider?: LookupProvider | null } | null | undefined): ProviderHint | null {
  const p = found?.provider;
  if (!p || p.verdict !== "match") return null;
  const slug = typeof p.slug === "string" && /^[a-z0-9][a-z0-9-]{1,39}$/.test(p.slug) ? p.slug : "";
  const name = typeof p.name === "string" ? p.name.trim().slice(0, 80) : "";
  if (!slug || name.length < 2) return null;
  const id = (STEP_TABS as readonly string[]).includes(slug) ? slug : "other";
  return { id, label: name, url: safeLoginUrl(p.login_url), fromServer: true };
}

/**
 * Only for an engine that does not yet answer with a provider (the minutes of an install): the four patterns the page used before.
 * The vendor on his ban list is NOT among them (his 16 Dec 2026 22:12 word).
 */
const LEGACY_HINTS: { test: RegExp; id: string; label: string }[] = [
  { test: /registrar-servers\.com\.?$/, id: "namecheap", label: "Namecheap" },
  { test: /domaincontrol\.com\.?$/, id: "godaddy", label: "GoDaddy" },
  { test: /awsdns-/, id: "other", label: "Amazon Route 53" },
  { test: /googledomains\.com\.?$|squarespacedns\.com\.?$/, id: "other", label: "Squarespace / Google Domains" },
];

/** The hint the page shows: the server's answer when it gave one (match or by hand), else the old patterns, else nothing. */
export function dnsProviderHint(
  found: { ns?: string[]; provider?: LookupProvider | null } | null | undefined,
): ProviderHint | null {
  if (!found) return null;
  if (found.provider && typeof found.provider === "object") return providerFromLookup(found);
  const names = (found.ns ?? []).map((n) => String(n).toLowerCase());
  if (names.length === 0) return null;
  const hit = LEGACY_HINTS.find((h) => names.some((n) => h.test.test(n)));
  return hit ? { id: hit.id, label: hit.label, url: "", fromServer: false } : null;
}
