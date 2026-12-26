import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
// His 26 Dec 2026 08:56 PKT order: "ABOUT KE TOP PE YEH AYE GA EK WORD BHI KAAM NAHI HOGA GATES CHAIRMAN KA ORDER HAI". Every sentence of his About top, word for word.
const src = readFileSync(new URL("../routes/about.tsx", import.meta.url), "utf8").replace(/\\u2019/g, "\u2019").replace(/\\u2014/g, "\u2014");
const HIS = [
  "You don\u2019t rent your vault. Why are you renting your communication?",
  "For three decades, business email stood still because the incumbents never had an incentive to fix it. They didn\u2019t build a communication system; they built a tollbooth.",
  "ANEXOMAIL is a first-principles rebuild of private business email on your own name\u2014mail, people, calendar, and the work attached to them on one fast, sovereign surface. Most business email is slow, forgetful, and quietly owned by somebody else\u2019s balance sheet. So we rebuilt it.",
  "Why it was built", "Every growing organization hits the same three walls:",
  "Latency scales with importance:", " The inbox gets slower the more it matters.",
  "Zero state tracking:", " Things promised in an email get forgotten because a message is only a message, never a task.",
  "Hostage exits:", " The day you decide to leave, you find out how much of your company\u2019s identity, history, and leverage lives inside somebody else\u2019s account.",
  "None of that is a technical accident. It is what happens when mail is a free add-on to something else being sold, and your attention or your data is the real product. We wanted the opposite: a paid, self-funded system with no ad network, no venture pressure to monetize your data, and only one mandate\u2014speed, truth, and closure, engineered on:",
  "Modern Transport & Real-Time Layer:", " WebTransport, QUIC, HTTP/3, and Media over QUIC (IETF MoQ) for ultra-low-latency communication.",
  "Cryptographic Proof & Verification:", " RFC 9421 message signatures with verified hashes, IETF WIMSE workload identity, key commitment, HKDF-SHA512 per-copy derivation, SHA-512 hash chains, and hybrid quantum-resistant signatures.",
  "Local & Engine Execution:", " Rust WebAssembly client-side verification kernel and our Zero-Trust Sovereign Vault Engine\u2014a high-speed, AES-256-GCM encrypted storage engine built in Rust and Tokio\u2014paired with 60-second single-use DBSC-style machine proofs.",
  "Hard Database & Operational Governance:", " Forced RLS, RESTRICTIVE deny walls, DDL event-trigger guards, strict daily read budgets (12 reads / 24h), 30-minute enrollment holds, 6-hour silence windows, and purge-safe key rotation.",
  "One rule. Written in code.",
  "ANEXOMAIL was written from scratch around one idea: a conversation is a piece of work, and work should end. Not be archived. Not be starred. Ended with verifiable proof, hard boundaries, and exit rights you never have to ask permission for.",
  "Others are still building their empires inside somebody else\u2019s inbox. We built the sovereign standard backed by three decades of lessons, first-principles engineering, and code you don't have to rent.",
];
describe("About top, his words", () => {
  test("every sentence is on the page word for word", () => { for (const s of HIS) expect(src.includes(s) ? "" : s).toBe(""); });
  test("the old top lines are gone and UK is out of the founder note", () => {
    expect(src.includes("hasn't really changed in twenty years")).toBe(false);
    expect(src.includes("dedicated hardware in the UK and EU")).toBe(false);
    expect(src.includes("dedicated hardware in the EU under our direct stewardship")).toBe(true);
    // his 26 Dec 2026 09:37 word: "LV-14 Core Engine" becomes "Zero-Trust Sovereign Vault Engine", everything else intact
    expect(src.includes("LV-14 Core Engine")).toBe(false);
  });
});
