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
// His 28 Dec 2026 02:28 PKT order: "sirf yeh ek ek line about main dalo gates ko mera hukam hai". THE FOUNDER VISION, every line word for word.
const VISION = [
  "The Founder Vision", "Who is behind it",
  "I built ANEXOMAIL because business communication should belong to the organizations that depend on it\u2014not to the platforms that host it.",
  "For more than three decades, business email has operated like rented territory. A company owns its name, builds its reputation, and accumulates decades of critical history, yet its messages, cryptographic keys, audit trails, and exit rights remain hostage to someone else's terms.",
  "I am here to end rented communication.",
  "ANEXOMAIL is engineered and operated by a small, self-funded team. There are no venture investors waiting for an exit and no hidden data business subsidizing the price. Incentives decide everything: a company built to sell out will eventually monetize your dependency. A company sustained purely by its customers has to earn every single renewal.",
  "Our infrastructure runs on dedicated hardware in the EU under our direct stewardship\u2014never white-labeled capacity resold behind an invoice. When something breaks, you do not reach a script. There is no tier-one shield and no ticket graveyard; the minds that architected the kernel own the failure.",
  "I do not ask for blind trust. We write the law into the code. As I believe, security should be proven by design, not promised in prose. Rather than asking for trust on faith, we enforce key constraints through cryptography, system boundaries, and hash verification that can be independently checked.",
  "Every answer is verified by a Rust WebAssembly kernel inside your own browser before it renders. WebTransport is locked to post-quantum standards. Audit records prove what happened without exposing who you are. And our rule on ownership is absolute: you should be able to take your data with you at any time, and when you choose to erase it, delete means delete. No quiet shadow archives. No retained leverage.",
  "Beneath the cryptography, the interface itself is built as a cinematic living workspace\u2014time-aware, subtly illuminated, and designed to respond to your day rather than feel like another static inbox.",
  "Honesty also means refusing to stage perfection. When a component is degraded, our status page says so plainly. When an operation fails, you see the failure\u2014not a polite illusion. When a future tool consumes credits, you see the exact cost before it runs.",
  "The product will keep evolving. The principles will not. I say it plainly, and I always will: I build ANEXOMAIL, but you own it.",
  "One more system is in development: ANEXOMAIL AI is coming soon. It will operate behind its own separate boundary and is not yet open. We would rather ship something earned than an unfinished promise. Your email plan does not depend on it and does not include it.",
  "Built for freedom. Designed for control. Owned by you.",
  "I am not building just another inbox. I am building a new relationship between people, technology, and ownership.",
  "The future is yours to shape. Yours to control.",
  "Muhammad Nauman Sherwani", "Founder &amp; Chairman, ANEXOMAIL",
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
  test("the founder vision is on the page word for word, in his order, and the older wording is gone", () => {
    const flat = src.replace(/\u2014/g, "\u2014");
    let at = -1;
    for (const line of VISION) { const i = flat.indexOf(line, at + 1); expect(i > at ? "" : line).toBe(""); at = i; }
    for (const old of ["We are here to end rented communication.", "We do not ask for blind trust.", "A note from the founder", "our status page should say so plainly", "We are not building just another inbox."]) expect(src.includes(old)).toBe(false);
  });
});

// his 31 Dec 2026 00:44 word on the Security page: "IS MAIN EU AYE GA SIRF"
describe("Security page, where the mail lives", () => {
  const sec = readFileSync(new URL("../routes/security.tsx", import.meta.url), "utf8");
  test("it says EU and never UK", () => { expect(sec.includes("On our own servers in the EU, on encrypted disks")).toBe(true); expect(/\bUK\b/.test(sec)).toBe(false); });
});
