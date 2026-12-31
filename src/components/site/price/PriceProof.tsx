/** Two parts of the approved price page (V3): what sets us apart, and 60 people for one price (his own words, 31 Dec 2026 20:03). */
import { useState } from "react";

const APART = [
  { t: "You pay for the company, not per person", b: "The 6th or the 60th colleague does not change your bill, as long as you stay inside your plan." },
  { t: "Your customers live beside your mail", b: "Leads, deals and mail stand in the same workspace, from Pro upwards. No second product to buy or connect." },
  { t: "We never watch who opens your mail", b: "No hidden picture, no counted click. The people you write to are not reported on." },
  { t: "Support looks only when you allow it", b: "One case, for a short time, opened with your own passkey. On Business Pro and above." },
];

export function WhatSetsUsApart() {
  return (
    <section className="ax-container pb-20">
      <h2 className="text-2xl text-foreground md:text-3xl">What sets us apart</h2>
      <div className="mt-7 grid overflow-hidden rounded-[20px] border border-border sm:grid-cols-2">
        {APART.map((a) => (
          <div key={a.t} className="-mr-px -mb-px border-r border-b border-border px-6 py-[22px]">
            <h3 className="text-base font-semibold text-foreground">{a.t}</h3>
            <p className="mt-2 text-sm leading-relaxed text-muted-foreground">{a.b}</p>
          </div>
        ))}
      </div>
    </section>
  );
}

/** His text of 31 Dec 2026 20:03, word for word (src/lib/price-sixty.test.ts holds it). Read on the public UK price pages on 30 December 2026; when a price there changes, change it here. */
export const SIXTY_HEAD = ["Pricing comparison", "ANEXOMAIL Business", "Google Workspace", "Microsoft 365 Business"];
export const SIXTY: [string, string, string, string][] = [
  ["Monthly cost for 60 people", "£360", "£354–£1,104", "£252–£1,476"],
  ["Pricing model", "One company-wide price", "Per user", "Per user"],
  ["Cost of adding one colleague", "£0 up to 60 people", "From £5.90/month", "From £4.20/month"],
  ["Maximum team size", "60", "300", "300"],
  ["Higher-tier team capacity", "Up to 570 on Business Pro; unlimited on Business Max", "300", "300"],
];
/** The pages the prices were read on: each name in the table opens its own page. */
const READ_ON: Record<string, string> = {
  "Google Workspace": "https://workspace.google.com/intl/en_uk/pricing?gl=GB&region=GB",
  "Microsoft 365 Business": "https://www.microsoft.com/en-gb/microsoft-365/business/compare-all-microsoft-365-business-products-b",
};
export const SIXTY_WORDS: [string, string[]][] = [
  [
    "Your team grows. Your subscription stays predictable.",
    [
      "With ANEXOMAIL Business, 60 people share one company-wide subscription for £360 per month.",
      "There is no additional per-seat charge when adding colleagues within your included 60-person capacity.",
      "Google Workspace and Microsoft 365 use per-user pricing, meaning monthly costs increase as your team grows.",
    ],
  ],
  [
    "More than a pricing difference",
    [
      "ANEXOMAIL brings business email, collaboration, CRM capabilities and a security-focused workspace together under one platform.",
      "Instead of managing multiple subscriptions and disconnected business tools, your organisation gets one integrated workspace.",
    ],
  ],
  [
    "Transparent pricing. Built for growing teams.",
    ["ANEXOMAIL Business — £360/month for up to 60 people.", "Stop paying for every new seat. Start growing with one predictable company-wide price."],
  ],
];

export function SamePeople() {
  return (
    <section className="ax-container pb-20">
      <h2 className="text-2xl text-balance text-foreground md:text-3xl">60 People. One Price. No Per-Seat Penalty.</h2>
      <p className="mt-3 max-w-2xl text-base leading-relaxed text-foreground">One company. One predictable monthly price. Room for your team to grow.</p>
      <p className="mt-2 max-w-2xl text-sm leading-relaxed text-muted-foreground">
        Based on publicly available UK pricing published on official competitor websites and reviewed on 30 December 2026. All prices exclude VAT.
      </p>
      <div className="mt-7 overflow-x-auto rounded-[20px] border border-border">
        <table className="w-full min-w-[42rem] border-collapse text-left text-sm">
          <thead>
            <tr>
              {SIXTY_HEAD.map((h, i) => (
                <th key={h} scope="col" className={`px-5 py-3.5 font-semibold text-foreground ${i === 1 ? "bg-primary/20" : ""}`}>
                  {READ_ON[h] ? (
                    <a className="ax-focus underline decoration-border underline-offset-4 hover:decoration-current" href={READ_ON[h]} rel="noreferrer">
                      {h}
                    </a>
                  ) : (
                    h
                  )}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {SIXTY.map(([l, ...c]) => (
              <tr key={l} className="border-t border-border">
                <th scope="row" className="px-5 py-3.5 align-top font-normal text-muted-foreground">
                  {l}
                </th>
                {c.map((v, i) => (
                  <td key={i} className={`px-5 py-3.5 align-top tabular-nums text-foreground ${i === 0 ? "bg-primary/20 font-semibold" : ""}`}>
                    {v}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <div className="mt-10 grid gap-x-10 gap-y-8 lg:grid-cols-3">
        {SIXTY_WORDS.map(([h, p]) => (
          <div key={h} className="min-w-0">
            <h3 className="text-lg font-semibold text-balance text-foreground">{h}</h3>
            {p.map((x) => (
              <p key={x} className="mt-3 text-sm leading-relaxed text-muted-foreground">
                {x}
              </p>
            ))}
          </div>
        ))}
      </div>
      <p className="mt-9 max-w-4xl border-t border-border pt-5 text-[13px] leading-relaxed text-muted-foreground">{SIXTY_NOTE}</p>
    </section>
  );
}

export const SIXTY_NOTE =
  "Pricing note: Competitor prices are based on the stated public UK price ranges and billing assumptions. Microsoft 365 prices are based on annual commitment billing. ANEXOMAIL Business includes 1.5 TB storage. Google Workspace and Microsoft 365 storage allowances vary by plan and may offer more storage at higher tiers. Feature availability and limits vary by subscription.";

/** One heading of the Feature Matrix that opens and closes; the first one stands open. */
export function MatrixFold({ title, count, open: first, children }: { title: string; count: number; open: boolean; children: React.ReactNode }) {
  const [open, setOpen] = useState(first);
  return (
    <div className="mt-2.5 overflow-hidden rounded-2xl border border-border bg-card">
      <h3>
        <button type="button" aria-expanded={open} onClick={() => setOpen(!open)} className="ax-focus flex min-h-[54px] w-full items-center justify-between gap-3 px-5 text-left text-[15px] font-semibold text-foreground">
          {title}
          <span className="shrink-0 text-[13px] font-normal text-muted-foreground">
            <span className="max-sm:sr-only">{count === 1 ? "1 feature" : `${count} features`}</span>
            <i aria-hidden="true" className={`ml-3 inline-block not-italic text-primary transition-transform ${open ? "rotate-90" : ""}`}>
              ›
            </i>
          </span>
        </button>
      </h3>
      {open && <div className="border-t border-border">{children}</div>}
    </div>
  );
}
