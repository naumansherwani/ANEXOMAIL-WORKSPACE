/**
 * The words a person agrees to (his 1 Jan 2027 03:15 and 03:25 orders). One file holds the text; the pages draw it, the database keeps the same text
 * (SQL E297) and the hash below proves that the text on the screen is the text on record.
 */
import text from "@/lib/policies/policy-text.json";

export type PolicyBlock = { lead: string; text: string };
export type PolicySection = { id: string; h: string; intro?: string; blocks?: PolicyBlock[]; table?: string[][] };
export type PolicyDoc = { title: string; version: string; intro: string; sections: PolicySection[] };
export type PolicyId = "terms" | "privacy";
export const POLICIES = text as unknown as Record<PolicyId, PolicyDoc>;

/** One plain text of a document, the same letters in the database, on the page and in the test. */
export function policyPlain(d: PolicyDoc): string {
  const out = [`# ${d.title}`, `version ${d.version}`, "", d.intro];
  for (const s of d.sections) {
    out.push("", `## ${s.h}`);
    if (s.intro) out.push(s.intro);
    for (const b of s.blocks ?? []) out.push(`- ${b.lead} ${b.text}`);
    for (const r of s.table ?? []) out.push(`| ${r.join(" | ")} |`);
  }
  return `${out.join("\n")}\n`;
}
export async function sha256Hex(t: string): Promise<string> {
  const h = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(t));
  return Array.from(new Uint8Array(h), (b) => b.toString(16).padStart(2, "0")).join("");
}

export type Agreed = Record<PolicyId, { version: string; sha256: string }>;
/** What the person was shown when he ticked the box: the version and the hash of the very text of this page. */
export async function agreedNow(): Promise<Agreed> {
  const one = async (id: PolicyId) => ({ version: POLICIES[id].version, sha256: await sha256Hex(policyPlain(POLICIES[id])) });
  return { terms: await one("terms"), privacy: await one("privacy") };
}
