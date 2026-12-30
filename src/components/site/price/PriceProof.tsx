/** Two parts of the approved price page (V3): what sets us apart, and the same 60 people side by side. */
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

/** Read on the public UK price pages on 30 December 2026. When a price there changes, change it here. */
const SIDE: [string, string, string, string][] = [
  ["60 people, a month", "£360", "£354 to £1,104", "£252 to £1,476"],
  ["How it is counted", "One price for the company", "£5.90 to £18.40 for each person", "£4.20 to £24.60 for each person, paid yearly"],
  ["One more colleague", "£0, up to 60 people", "From £5.90 more a month", "From £4.20 more a month"],
  ["Most people on these plans", "60 here, up to 570 on Business Pro, no limit on Business Max", "300", "300"],
];

export function SamePeople() {
  const link = "font-semibold text-foreground underline underline-offset-2";
  return (
    <section className="ax-container pb-20">
      <h2 className="text-2xl text-foreground md:text-3xl">The same 60 people, side by side</h2>
      <p className="mt-3 max-w-2xl text-sm leading-relaxed text-muted-foreground">Prices per month before VAT, from the public UK price pages, read on 30 December 2026.</p>
      <div className="mt-7 overflow-x-auto rounded-[20px] border border-border">
        <table className="w-full min-w-[42rem] border-collapse text-left text-sm">
          <thead>
            <tr>
              {["What you compare", "Anexomail Business", "Google Workspace", "Microsoft 365 Business"].map((h, i) => (
                <th key={h} scope="col" className={`px-5 py-3.5 font-semibold text-foreground ${i === 1 ? "bg-primary/20" : ""}`}>
                  {h}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {SIDE.map(([l, ...c]) => (
              <tr key={l} className="border-t border-border">
                <th scope="row" className="px-5 py-3.5 align-top font-normal text-muted-foreground">
                  {l}
                </th>
                {c.map((v, i) => (
                  <td key={i} className={`px-5 py-3.5 align-top text-foreground ${i === 0 ? "bg-primary/20 font-semibold" : ""}`}>
                    {v}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <p className="mt-3 text-[13px] leading-relaxed text-muted-foreground">
        Sources:{" "}
        <a className={link} href="https://workspace.google.com/intl/en_uk/pricing?gl=GB&region=GB" rel="noreferrer">
          Google Workspace, UK prices
        </a>{" "}
        and{" "}
        <a className={link} href="https://www.microsoft.com/en-gb/microsoft-365/business/compare-all-microsoft-365-business-products-b" rel="noreferrer">
          Microsoft 365 Business, UK prices
        </a>
        . Their storage for 60 people is larger than our 1.5TB on most of these plans.
      </p>
    </section>
  );
}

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
