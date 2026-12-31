import { Link } from "@tanstack/react-router";
import { Mail } from "lucide-react";

import { BrandMark } from "./BrandMark";

const groups = [
  {
    title: "Product",
    items: [
      { label: "Workspace", to: "/app" as const },
      { label: "Pricing", to: "/plans" as const },
      // His 21 Dec 2026 22:42 word: Managed Move-In says Coming soon everywhere, the cursor shows the block sign
      { label: "Managed Migration to Anexomail", to: "/migration" as const, soon: true },
      { label: "Move in", to: "/move-in" as const, soon: true },
      { label: "Sign in", to: "/auth" as const },
    ],
  },
  {
    title: "ANEXOMAIL AI",
    // His 21 Dec 02:24 word: the AI links are not clickable (blocked cursor), the heading says Coming soon.
    soon: true,
    items: [
      { label: "AI plans & credits", to: "/ai" as const },
      { label: "Meet LEO", to: "/ai" as const },
      { label: "AI Studio", to: "/ai/studio" as const },
      { label: "AI Automation", to: "/ai/automation" as const },
    ],
  },
  {
    title: "Company",
    items: [
      { label: "About", to: "/about" as const },
      { label: "Partner programme", to: "/partners" as const },
      { label: "Enterprise support", to: "/enterprise" as const },
      { label: "Security", to: "/security" as const },
      { label: "Ownership", to: "/ownership" as const },
      { label: "Privacy & account integrity", to: "/privacy" as const },
    ],
  },
  {
    // His 31 Dec 2026 23:07 word: one name, "Billing & Seats Policy", with all its information in one place (replaces the "Billing Policy" of 22 Dec 03:46).
    title: "Billing & Seats Policy",
    items: [
      { label: "Plans and prices", to: "/billing-policy" as const, hash: "plans-and-prices" },
      { label: "Users and seats", to: "/billing-policy" as const, hash: "users-and-seats" },
      { label: "Renewal and billing periods", to: "/billing-policy" as const, hash: "billing-and-renewal" },
      { label: "Cancelling", to: "/billing-policy" as const, hash: "cancelling" },
      { label: "Why we do not refund", to: "/billing-policy" as const, hash: "refunds" },
      { label: "Billing questions", to: "/billing-policy" as const, hash: "billing-faq" },
    ],
  },
];

// Wording decided by the founder (1 Nov 13:53). Technology names must stay true: do not add a name that is not in the code or on the server.
const stack = [
  { where: "Built into your browser", what: "A Rust WebAssembly kernel verifies every answer" },
  { where: "Backend Engine", what: "Rust + Tokio + Axum engine · WebTransport primary, HTTP/3 fallback" },
  { where: "Advance Network Layer", what: "WebTransport · QUIC · HTTP/3 · Media over QUIC (IETF MoQ) · Message Signatures with Verified Hashes (RFC 9421) · IETF WIMSE" },
  { where: "Transport security", what: "TLS 1.3 with AES-256-GCM · X25519MLKEM768 post-quantum key exchange" },
  { where: "Signatures", what: "Ed25519 + ML-DSA hybrid signatures · OpenPGP PQC (RFC 9980)" },
  // His 25 Dec 2026 07:37 and 09:10 words (SQL E280 keeps every version): the footer in his order, with Cryptographic proofs, Data and Files split as he wrote, ANEXOCHAT "Coming soon" until P11.
  { where: "Cryptographic proofs", what: "SHA-256 + SHA-512 hash chains · Dual-signed responses (Ed25519 + ML-DSA-65) · Merkle logs (RFC 9162)" },
  // His 22 Dec 2026 19:40 word (Rule B): a new technology in code goes straight into the stack (TECH-STACK-REGISTRY.json).
  { where: "Mail keys", what: "Key transparency log, checked on your own device · both key signatures checked (ML-DSA + EdDSA)" },
  { where: "Mail trust", what: "MTA-STS · DMARC (RFC 9989)" },
  { where: "Sessions", what: "Passkeys · DBSC device-bound sessions" },
  { where: "Data", what: "PostgreSQL 17 row-level security · Append-only audit tables" },
  { where: "Website", what: "React 19 · TypeScript · TanStack Router · Vite 8 · Tailwind CSS 4 · Radix / shadcn · Framer Motion · GSAP · Three.js with 3D Cinematic Frontend" },
  { where: "Files", what: "Hetzner Storage Box for attachments · ClamAV virus scanning" },
  { where: "ANEXOCHAT TECHNOLOGY", what: "Strict capability gate · WebCodecs · AV1 · Opus · MLS (RFC 9420 PQ, X25519MLKEM768) · SFrame (RFC 9605) · MLS state sync & offline recovery · Dual-signed delivery receipt hash chain · Coming soon" },
];

export function SiteFooter() {
  return (
    <footer className="border-t border-border bg-card/50">
      <div className="ax-container grid gap-x-8 gap-y-12 py-16 md:grid-cols-2 lg:grid-cols-[1.6fr_1fr_1fr_1fr_1fr]">
        <div className="max-w-sm">
          <BrandMark />
          <p className="mt-5 text-sm leading-relaxed text-muted-foreground">
            Private business email — mail, contacts, calendar and shared work on one fast surface.
            Your data, your keys.
          </p>
          <div className="mt-5 space-y-2">
            <a
              href="mailto:resolved@anexomail.com"
              className="flex items-center gap-2 text-sm text-muted-foreground transition-colors hover:text-foreground"
            >
              <Mail className="size-4 shrink-0" aria-hidden="true" />
              <span>resolved@anexomail.com — support</span>
            </a>
            <a
              href="mailto:hello@anexomail.com"
              className="flex items-center gap-2 text-sm text-muted-foreground transition-colors hover:text-foreground"
            >
              <Mail className="size-4 shrink-0" aria-hidden="true" />
              <span>hello@anexomail.com — enquiries</span>
            </a>

            <span
              aria-disabled="true"
              title="Coming soon"
              className="flex cursor-not-allowed select-none items-center gap-2 text-sm text-muted-foreground/60"
            >
              <Mail className="size-4 shrink-0" aria-hidden="true" />
              <span>moveyourbusiness@anexomail.com — Managed Migration to Anexomail · Coming soon</span>
            </span>
          </div>
        </div>

        {groups.map((g) => (
          <div key={g.title}>
            <h3 className="text-xs font-semibold tracking-wider text-muted-foreground uppercase">
              {g.title}
              {"soon" in g && g.soon ? (
                <span className="ml-2 rounded-full border border-border px-2 py-0.5 text-[10px] font-semibold tracking-normal normal-case text-muted-foreground">
                  Coming soon
                </span>
              ) : null}
            </h3>
            <ul className="mt-5 space-y-3">
              {g.items.map((item) => (
                <li key={item.label}>
                  {("soon" in g && g.soon) || ("soon" in item && item.soon) ? (
                    <span
                      aria-disabled="true"
                      title="Coming soon"
                      className="cursor-not-allowed text-sm text-muted-foreground/60 select-none"
                    >
                      {item.label}
                      {"soon" in item && item.soon ? " · Coming soon" : null}
                    </span>
                  ) : (
                    <Link
                      to={item.to}
                      {...("hash" in item && item.hash ? { hash: item.hash } : {})}
                      className="text-sm text-muted-foreground transition-colors hover:text-foreground"
                    >
                      {item.label}
                    </Link>
                  )}
                </li>
              ))}
            </ul>
          </div>
        ))}
      </div>

      <div className="border-t border-border">
        <div className="ax-container py-8">
          <h3 className="text-xs font-semibold tracking-wider text-muted-foreground uppercase">
            Built with
          </h3>
          <dl className="mt-4 grid gap-x-8 gap-y-2 text-xs text-muted-foreground md:grid-cols-[11rem_1fr]">
            {stack.map((row) => (
              <div key={row.where} className="contents">
                <dt className="font-medium text-foreground/80">{row.where}</dt>
                <dd>{row.what}</dd>
              </div>
            ))}
          </dl>
        </div>
      </div>

      <div className="border-t border-border">
        <div className="ax-container flex flex-col gap-2 py-6 text-xs text-muted-foreground sm:flex-row sm:items-center sm:justify-between">
          <span>© {new Date().getFullYear()} ANEXOMAIL™. All rights reserved.</span>
          <span>anexomail.com</span>
        </div>
      </div>
    </footer>
  );
}
