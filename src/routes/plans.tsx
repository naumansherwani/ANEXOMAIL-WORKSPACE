import { TiltCard } from "@/components/fx/TiltCard";
import { Link, createFileRoute } from "@tanstack/react-router";
import { Check } from "lucide-react";
import { useState } from "react";

import { SiteNav } from "@/components/site/SiteNav";
import { SiteFooter } from "@/components/site/SiteFooter";
import { BillingToggle } from "@/components/site/BillingToggle";
import { useAuth } from "@/lib/auth";
import { ConvertToBusiness } from "@/components/site/ConvertToBusiness";
import { CheckoutButton, PlanCheckoutButton } from "@/components/site/PlanCheckoutButton";
import { PlanFeatureList } from "@/components/site/PlanFeatureList";
import { ALL_PLAN_CARDS, ANNUAL_NOTE, priceFor, money, type BillingCycle } from "@/lib/plans";
import { PolicyGuidanceLink } from "@/components/site/PolicyGuidanceLink";
import { MaxRhythmCheckout, MaxRhythmSelect, maxRhythmPrice, useMaxRhythmChoice } from "@/components/site/MaxRhythm";
import { ComingSoonButton, ComingSoonChip } from "@/components/site/ComingSoon";

export const Route = createFileRoute("/plans")({
  head: () => ({
    meta: [
      { title: "Plans & Pricing — ANEXOMAIL Workspace" },
      {
        name: "description",
        content:
          "Business email on your own company address from £40 a month for the whole company. Basic, Pro, Business, Business Pro, Business Premium and Business Max — mailboxes, aliases, calendar and work included.",
      },
      { property: "og:title", content: "Plans & Pricing — ANEXOMAIL Workspace" },
      {
        property: "og:description",
        content:
          "Basic £40, Pro £105, Business £360, Business Pro £2,850, Business Premium £21,000, Business Max £125,000 — one flat price for the whole company, on your own company address.",
      },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary_large_image" },
    ],
  }),
  component: PlansPage,
});

type Row = {
  label: string;
  basic: string;
  pro: string;
  business: string;
  business_pro?: string;
  business_premium?: string;
  business_max?: string;
};

/** Every number below is his package chart (SQL E201 package_fact + package_seat_cap, E230 support hours,
 *  E248 booking links and rooms, E15 domain caps). Business Premium and Business Max columns added by his
 *  21 Dec 2026 word (the table named only four packages). A cell left empty falls back to the package below. */
const compare: { group: string; rows: Row[] }[] = [
  {
    group: "Mailboxes and storage",
    rows: [
      {
        label: "Price per month",
        basic: "£40 / month (up to 5 users)",
        pro: "£105 / month (up to 20 users)",
        business: "£360 / month (up to 60 users)",
        business_pro: "£2,850 / month (up to 570 users)",
        business_premium: "£21,000 / month (up to 7,000 users)",
        business_max: "£125,000 / month (unlimited users)",
      },
      {
        label: "Users included",
        basic: "Up to 5",
        pro: "Up to 20",
        business: "Up to 60",
        business_pro: "Up to 570",
        business_premium: "Up to 7,000",
        business_max: "Unlimited",
      },
      {
        label: "Mailboxes included",
        basic: "5",
        pro: "20",
        business: "60",
        business_pro: "570",
        business_premium: "No limit, on your own domain",
        business_max: "No limit, on your own domain",
      },
      {
        label: "Storage",
        basic: "15GB shared",
        pro: "300GB shared",
        business: "1.5TB shared",
        business_pro: "10TB shared",
        business_premium: "70TB shared",
        business_max: "250TB shared",
      },
      {
        label: "Monthly transfer for the whole company",
        basic: "250GB",
        pro: "1TB",
        business: "3TB",
        business_pro: "28.5TB",
        business_premium: "350TB",
        business_max: "500TB",
      },
      { label: "Company domains you can host", basic: "1", pro: "3", business: "Unlimited" },
      {
        // ANEXOChat parked (his 21 Dec 2026 22:42 word): Coming soon in every package
        label: "ANEXOChat files up to",
        basic: "—",
        pro: "—",
        business: "Coming soon",
        business_pro: "Coming soon",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Public booking links",
        basic: "1",
        pro: "2",
        business: "20",
        business_pro: "50",
        business_premium: "Unlimited",
        business_max: "Unlimited",
      },
      {
        label: "Meeting rooms",
        basic: "—",
        pro: "—",
        business: "Up to 10",
        business_pro: "Up to 50",
        business_premium: "Unlimited",
        business_max: "Unlimited",
      },
      {
        label: "Trusted devices",
        basic: "2",
        pro: "4",
        business: "10",
        business_pro: "50",
        business_premium: "No limit",
        business_max: "No limit",
      },
      { label: "Free aliases", basic: "Included", pro: "Included", business: "Included" },
    ],
  },
  {
    // His 23 Dec 2026 05:36 word: "EMAIL ATTACHMENT KA ZIKAR NAHI PRICING PAGE PE ... JITNA BHI CODE MAIN LATEST AYA HAI AWAM KO UPDATE DO".
    // Every line is in code and was pressed live on the Max test account on 23 Dec 2026 (compose window, formatting, warnings,
    // 20 MB upload in parts). The company footer is added by the server (server/rust/mail_glue.rs with_footer, SQL E264).
    group: "Email and attachments",
    rows: [
      {
        label: "Email attachment size",
        basic: "25MB",
        pro: "35MB",
        business: "45MB",
        business_pro: "60MB",
        business_premium: "100MB",
        business_max: "250MB",
      },
      {
        label: "Every attachment checked for viruses before it is stored",
        basic: "Included",
        pro: "Included",
        business: "Included",
      },
      // His 23 Dec 2026 06:05 word: the pricing page shows only the features that are a moat and a wow for the user; the rows for
      // parts upload, undo send, compose window, formatting, address warnings and the company footer were taken off this page
      // (the technology itself stays in code: attachup, mail_glue, ComposeStudio).
    ],
  },
  {
    group: "Workspace",
    rows: [
      {
        label: "Contacts, calendar and threads",
        basic: "Included",
        pro: "Included",
        business: "Included",
      },
      {
        label: "Cmd+K across the workspace",
        basic: "Included",
        pro: "Included",
        business: "Included",
      },
      {
        label: "Shared inbox with collision guard",
        basic: "—",
        pro: "Included",
        business: "Included",
      },
      { label: "Tasks and notes on a thread", basic: "—", pro: "Included", business: "Included" },
      { label: "Thread analytics", basic: "—", pro: "Included", business: "Included" },
      { label: "ANEXOChat company chat", basic: "—", pro: "—", business: "Coming soon" },
      { label: "Native integrations", basic: "—", pro: "—", business: "Included" },
    ],
  },
  {
    // His 29 Dec 2026 05:22 table (docs/claude/CRM-HIS-LIST-29DEC-0522.md). Nothing here is built yet, so every cell says Coming soon.
    // Pipelines and web forms follow his table and his 05:36 lists; the limits in code follow when the CRM is built.
    group: "CRM and sales",
    rows: [
      { label: "CRM today: accounts, leads and pipeline", basic: "—", pro: "Included", business: "Included" },
      {
        label: "Sales pipelines and stages",
        basic: "—",
        pro: "—",
        business: "Coming soon · 1 pipeline, 5 stages",
        business_pro: "Coming soon · 3 pipelines, unlimited stages",
        business_premium: "Coming soon · unlimited",
        business_max: "Coming soon · unlimited",
      },
      {
        label: "Drag and drop web forms",
        basic: "—",
        pro: "—",
        business: "Coming soon · 3 forms",
        business_pro: "Coming soon · unlimited",
        business_premium: "Coming soon · unlimited",
        business_max: "Coming soon · unlimited",
      },
      {
        label: "Every email becomes a trackable lead",
        basic: "—",
        pro: "—",
        business: "Coming soon",
        business_pro: "Coming soon",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Shared team inbox: mails assigned like tickets",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "Coming soon",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Every email, call note, invoice and case of a customer on one timeline",
        basic: "—",
        pro: "—",
        business: "Coming soon",
        business_pro: "Coming soon",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Email sequences that stop when the customer answers",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "Coming soon",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "If this, then that: your own rules",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "Coming soon · up to 50 rules",
        business_premium: "Coming soon · unlimited rules",
        business_max: "Coming soon · unlimited rules",
      },
      {
        label: "Quote and proposal builder",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "Coming soon",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Customer signs the quote with a click",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "Coming soon",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Invoices and payments on the customer record",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Customer portal: quotes, invoices, cases, documents",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Your own logo on the portal and quotes",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Forecast against target, per person",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Build your own reports",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Reports mailed to management on a schedule",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Lead scoring by your own rules",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "New leads shared out in turn",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Response timers and escalation",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "API and events to your own systems",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Single sign-on (SAML)",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "—",
        business_max: "Coming soon",
      },
      {
        label: "Audit record export",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "—",
        business_max: "Coming soon",
      },
      {
        label: "One account for many companies and domains",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "—",
        business_max: "Coming soon",
      },
      {
        label: "Dedicated account manager",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "—",
        business_max: "Coming soon",
      },
      {
        label: "Dedicated server resources",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "—",
        business_max: "Coming soon",
      },
      {
        label: "On your own servers or a private cloud",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "—",
        business_max: "Coming soon",
      },
      {
        label: "Uptime guarantee (99.99%)",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "—",
        business_max: "Coming soon",
      },
    ],
  },
  {
    group: "Ownership and control",
    rows: [
      {
        label: "DKIM / SPF / DMARC checks",
        basic: "Included",
        pro: "Included",
        business: "Included",
      },
      {
        label: "One-click export of everything",
        basic: "Included",
        pro: "Included",
        business: "Included",
      },
      {
        label: "Roles and permissions",
        basic: "Owner and member",
        pro: "Owner, admin, member",
        business: "Owner, admin, member",
      },
      { label: "Audit ledger", basic: "—", pro: "—", business: "Included" },
      {
        label: "One-click revoke of a device or person",
        basic: "—",
        pro: "—",
        business: "Included",
      },
    ],
  },
  {
    // His 22 Dec 2026 20:05 word: the feature matrix by plan, on the pricing page. Rule B: every technology in code is written here
    // (docs/claude/TECH-STACK-REGISTRY.json, gate check TECH STACK REGISTRY). A row that is not built yet says Coming soon.
    group: "Security technology",
    rows: [
      {
        label: "Post-quantum connection, passkeys and hybrid signatures",
        basic: "Included",
        pro: "Included",
        business: "Included",
      },
      {
        label: "Signed answers your browser checks (RFC 9421)",
        basic: "—",
        pro: "—",
        business: "Included",
      },
      {
        label: "Workload identity between our own programs (IETF WIMSE)",
        basic: "—",
        pro: "—",
        business: "Included",
      },
      {
        // SQL E260 + E261, Premium and Max only, each its own policy
        label: "Post-quantum mail key with a key record you check on your own device",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Included · a revoked key stops within 2 minutes",
        business_max: "Included · a revoked key stops within 30 seconds",
      },
      {
        // PQC-N3 (his 22 Dec 2026 word): server/rust/pqcsig_core.rs, at publish
        label: "Your mail key's own signatures checked before it is accepted (ML-DSA and EdDSA, both)",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Included",
        business_max: "Included",
      },
      {
        // SQL E273 + server/rust/mtasts (his 24 Dec 2026 07:45 word: MTA-STS for every package). Coming soon until seen live (website promises law).
        label: "Mail trust: MTA-STS, the policy that makes other mail servers send to you only over checked TLS",
        basic: "Coming soon",
        pro: "Coming soon",
        business: "Coming soon",
        business_pro: "Coming soon",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        // SQL E239 + E273 section 4j: the sign-in is bound to the device in Chrome (live since 14 Dec 2026); refusing a moved sign-in comes with the enforce step.
        label: "Sign-in bound to your device in Chrome (DBSC)",
        basic: "Included",
        pro: "Included",
        business: "Included",
        business_pro: "Included",
        business_premium: "Included",
        business_max: "Included",
      },
      {
        label: "Post-quantum mail (RFC 9980): mail locked with these keys",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Time Machine and dual-signed export receipts",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "Coming soon",
        business_max: "Coming soon",
      },
      {
        label: "Public key directory for other mail systems, copies on two sites, dedicated machines",
        basic: "—",
        pro: "—",
        business: "—",
        business_pro: "—",
        business_premium: "—",
        business_max: "Coming soon",
      },
    ],
  },
  {
    group: "Support",
    rows: [
      {
        label: "Human support (no ticket portal)",
        basic: "Reply within 72h",
        pro: "Reply within 48h",
        business: "Reply within 24h",
        business_pro: "Reply within 12h",
        business_premium: "Reply within 12h",
        business_max: "Reply within 12h",
      },
      {
        label: "Answered by a person, not a portal",
        basic: "Included",
        pro: "Included",
        business: "Included",
      },
      {
        label: "Priority Support",
        basic: "Add-on £790/mo",
        pro: "Add-on £790/mo",
        business: "Included",
        business_pro: "Included",
        business_premium: "Included",
        business_max: "Included",
      },
      {
        // Managed Move-In parked until after the launch (his 21 Dec 2026 22:42 word)
        label: "Managed Migration to Anexomail from your old provider",
        basic: "Coming soon",
        pro: "Coming soon",
        business: "Coming soon",
      },
    ],
  },
];

const faqs = [
  {
    q: "Is VAT included in these prices?",
    a: "No. £40, £105, £360, £2,850, £21,000 and £125,000 are the prices before tax. VAT or local sales tax is added at checkout based on the country and VAT number you enter, and it appears as a separate line on every receipt.",
  },
  {
    q: "How does billing work?",
    a: "Monthly or yearly, by card. Every plan is one flat price for the whole company, not per person: your plan sets how many people can sign in, and adding someone inside that number costs nothing extra. There is no setup fee and no minimum term.",
  },
  {
    q: "What counts as a seat?",
    a: "One person with their own sign-in. Aliases and shared addresses are not seats, so a support@ or accounts@ address that several people answer does not cost you an extra person.",
  },
  {
    q: "What happens if I go over my storage?",
    a: "Storage is one shared pool for the whole company: Basic 15GB, Pro 300GB, Business 1.5TB, Business Pro 10TB, Business Premium 70TB and Business Max 250TB. When the company gets close, the owner is warned in the workspace so nothing is silently dropped. Moving the company up a plan raises the pool immediately.",
  },
  {
    q: "Can I cancel any time?",
    a: "Yes. Cancel from billing in the workspace, with no phone call and no retention conversation. You keep access until the end of the period you already paid for; nothing is charged after that.",
  },
  {
    q: "What happens to my mail after I cancel?",
    a: "Before the period ends you can take everything out yourself in one click — mail as standard mbox files, contacts and calendars in standard formats. After the period ends the mailboxes stop accepting new mail and the data is deleted for real, not archived quietly. Your domain always stays yours; you point its records wherever you like next.",
  },
  {
    q: "Do I need to buy anything else from you?",
    a: "No. You bring the company address you already own, we generate every record it needs, and nothing else is charged for.",
  },
  {
    q: "What is Business Premium?",
    a: "Business Premium is £21,000 a month for the whole company, or £210,000 a year, for up to 7,000 people. It has 70TB of shared storage, 100MB attachments, 350TB of monthly transfer, unlimited booking links and meeting rooms, and a support reply within 12 hours.",
  },
  {
    q: "What is Business Max?",
    a: "Business Max is £125,000 a month for the whole company, for very large organisations, with unlimited people. It has 250TB of shared storage, 250MB attachments, 500TB of monthly transfer, ANEXOChat files up to 10GB and a support reply within 12 hours. Both plans keep your own company domain and all the workspace features of the plans below them.",
  },
  {
    q: "Which plan should a large company choose?",
    a: "Count the people who need their own sign-in. Up to 5 is Basic, up to 20 is Pro, up to 60 is Business, up to 570 is Business Pro, up to 7,000 is Business Premium, and above that is Business Max. Every plan is one flat price for the whole company, so you can move up at any time without changing your address.",
  },
  {
    q: "Is there AI in these plans?",
    a: "No. Basic, Pro, Business, Business Pro, Business Premium and Business Max are email and workspace only. ANEXOMAIL AI is a separate product that is coming soon. Nothing in your mail is used to train anything.",
  },
  {
    q: "How is Managed Migration to Anexomail paid?",
    a: "The fixed band price for your number of mailboxes is paid once, in full, at secure checkout when you book. Our engineers then start the planning call the same week and send the written plan before any mailbox switches. If you are unsure which band fits, email moveyourbusiness@anexomail.com first.",
  },
  {
    q: "Why only two move-ins a month?",
    a: "A move-in is done by hand, start to finish, by the person who built the product. Two a month is what can be done properly without pushing your migration into a queue. When a month is full we tell you the next free window instead of taking the money and stalling.",
  },
  {
    q: "Can I cancel Priority Support?",
    a: "Priority Support is included in Business, Business Pro, Business Premium and Business Max at no extra charge. On Basic and Pro it is an optional add-on: monthly, invoiced in advance, and you can stop it at the end of any month from billing. Your workspace plan is untouched; only the support tier changes.",
  },
  {
    q: "How is the Managed Migration to Anexomail price decided?",
    a: "By mailbox count, in fixed bands: 1–5 mailboxes £568, 6–15 mailboxes £1,670, 16–29 mailboxes £2,210, and £3,350 for large moves of 30 or more. You are told which band you are in before anything starts, and the number does not move afterwards.",
  },
];

type CompareGroup = { group: string; rows: { label: string; cells: string[] }[] };

/** Business table — same rows as `compare` above, one cell per column (each package falls back to the one below it). */
const businessCompare: CompareGroup[] = compare.map((g) => ({
  group: g.group,
  rows: g.rows.map((r) => ({
    label: r.label,
    cells: (() => {
      const bp = r.business_pro ?? r.business;
      const prem = r.business_premium ?? bp;
      return [r.basic, r.pro, r.business, bp, prem, r.business_max ?? prem];
    })(),
  })),
}));

const ALL3 = ["Included", "Included", "Included"];

/** One comparison table for every plan kind (same markup the Business table always used). */
function CompareTable({
  heads,
  groups,
  minWidth,
}: {
  heads: string[];
  groups: CompareGroup[];
  minWidth: string;
}) {
  return (
    <div className="mt-7 overflow-x-auto rounded-3xl border border-border">
      <table className={`w-full ${minWidth} border-collapse text-left text-sm`}>
        <thead>
          <tr className="bg-secondary/50">
            {/* Sticky first column: on a phone the table scrolls sideways and the row labels must not leave. */}
            <th
              scope="col"
              className="sticky left-0 z-[1] bg-secondary px-5 py-3.5 font-semibold text-foreground shadow-[inset_-1px_0_0_var(--color-border)]"
            >
              Feature
            </th>
            {heads.map((h) => (
              <th key={h} scope="col" className="px-5 py-3.5 font-semibold text-foreground">
                {h}
              </th>
            ))}
          </tr>
        </thead>
        {groups.map((g) => (
          <tbody key={g.group}>
            <tr>
              <th
                scope="colgroup"
                colSpan={heads.length + 1}
                className="ax-eyebrow border-t border-border px-5 py-3 text-left"
              >
                {/* The cell spans the whole table, so only the inner label can stick while the table scrolls. */}
                <span className="sticky left-5 inline-block">{g.group}</span>
              </th>
            </tr>
            {g.rows.map((r) => (
              <tr key={r.label} className="border-t border-border/60">
                <th
                  scope="row"
                  className="sticky left-0 z-[1] bg-card px-5 py-3 font-normal text-muted-foreground shadow-[inset_-1px_0_0_var(--color-border)]"
                >
                  {r.label}
                </th>
                {r.cells.map((v, i) => (
                  <td
                    key={i}
                    className={
                      v === "—" ? "px-5 py-3 text-muted-foreground/60" : "px-5 py-3 text-foreground"
                    }
                  >
                    {v}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        ))}
      </table>
    </div>
  );
}

const PUBLIC_EMAIL = "moveyourbusiness@anexomail.com";

/** Services — one-off cash and the monthly retainer, both capacity-capped on purpose. */
const services = [
  {
    name: "Managed Migration to Anexomail",
    price: "From £568",
    unit: " one-off",
    body: "We move your company off Gmail, Outlook, Zoho or plain IMAP. You keep working while it happens.",
    tiers: [
      "1–5 mailboxes — £568",
      "6–15 mailboxes — £1,670",
      "16–29 mailboxes — £2,210",
      "30+ mailboxes — £3,350",
    ],
    features: [
      "Mail, folders, read state and full history moved and verified message-for-message",
      "Contacts, calendars, aliases, shared addresses and signatures rebuilt",
      "MX, SPF, DKIM and DMARC generated and proven green on your domain",
      "Cut-over is scheduled overnight and designed to avoid service interruption",
      "A written item-by-item move log is handed to you at the end",
    ],
    terms:
      "Fixed price, paid in full at checkout when you book. Old mailboxes are copied, never deleted.",
    capacity: "Two move-ins a month, each handled personally by our team",
    cta: "Book your move-in",
    to: "/move-in" as const,
    // Managed Move-In is parked until after the launch (his 21 Dec 2026 22:42 word): Coming soon, no booking
    soon: true,
  },
  {
    name: "Priority Support",
    price: "£790",
    unit: " / month",
    body: "For Basic and Pro companies that want their requests handled first, with a guaranteed reply time. Included at no charge in Business, Business Pro, Business Premium and Business Max.",
    tiers: [
      "Basic and Pro · added or dropped monthly",
      "Invoiced monthly in advance",
      "Three companies at a time",
    ],
    features: [
      "Response within 2 business days, every business day",
      "Priority replies from our support team, within 2 business days",
      "Quarterly service and security review for your domain",
      "Priority migration scheduling — your move-in goes to the front of the queue (coming soon)",
      "Up to 3 companies at a time, so the promise stays real",
    ],
    terms:
      "Business days are Monday to Friday, UK time. We do not promise 24/7 cover we cannot staff.",
    capacity: "Three companies at a time — so 2 business days stays true",
    cta: "Email us about Priority Support",
    to: "/enterprise" as const,
  },
];

function PlansPage() {
  const [cycle, setCycle] = useState<BillingCycle>("monthly");
  // His 22 Dec 2026 03:46 word (R1): the Business Max yearly area is one dropdown, 3 months first, 6 months second.
  const [rhythm, setRhythm, rhythmAnswer] = useMaxRhythmChoice();
  // A signed-in account that still carries the old "personal" workspace kind keeps its escape hatch (Business plans need a business workspace).
  const { status, session } = useAuth();
  const legacyPersonal = status === "signed-in" && session?.user.account_kind === "personal";

  return (
    <div className="min-h-screen bg-background">
      <SiteNav />
      <main>
        <section className="ax-container pt-20 pb-8 text-center md:pt-24">
          <p className="ax-eyebrow">Plans</p>
          <h1 className="mx-auto mt-4 max-w-2xl text-4xl text-foreground md:text-5xl">
            Business plans.
          </h1>
          <p className="mx-auto mt-5 max-w-xl text-sm leading-relaxed text-muted-foreground">
            Company email with governance, shared inboxes and your own domain.
          </p>

          <div className="mt-4 flex justify-center">
            <BillingToggle value={cycle} onChange={setCycle} yearlyNote="Save with yearly" />
          </div>
          <p className="mx-auto mt-3 max-w-xl text-xs leading-relaxed text-muted-foreground">
            Basic and Pro get 1 month free yearly. Business, Business Pro and Business Premium get 2 months free. Business Max is billed every 3 or every 6 months and saves 25% against monthly billing.
          </p>
        </section>

        {legacyPersonal && (
          <section className="ax-container flex justify-center pb-16">
            <ConvertToBusiness />
          </section>
        )}

        {/* ── Business plans (existing, no-touch) ────────────── */}
        <section
          data-ax-pricing="plans"
          className="ax-container grid gap-5 pb-24 md:grid-cols-2 xl:grid-cols-3"
        >
          {ALL_PLAN_CARDS.map((p) => {
            const maxRhythm = p.id === "business_max" && cycle === "yearly";
            const price = maxRhythm ? maxRhythmPrice(rhythm) : priceFor(p, cycle);
            return (
              <TiltCard key={p.id} className="flex">
              <article
                className="ax-plane group flex w-full flex-col rounded-3xl p-7 transition-colors duration-300 hover:border-primary/55"
              >
                <div className="flex items-start justify-between gap-2">
                  <h2 className="text-sm font-bold tracking-tight text-foreground">{p.name}</h2>
                  {p.badge && (
                    <span className="rounded-full border border-border px-2 py-0.5 text-[10px] font-semibold uppercase tracking-[0.12em] text-muted-foreground">
                      {p.badge}
                    </span>
                  )}
                </div>
                <p className="mt-4 text-4xl font-extrabold tracking-tight text-foreground">
                  {price.big}
                  <span className="text-sm font-medium text-muted-foreground"> {price.suffix}</span>
                </p>
                <p className="mt-1 text-xs font-semibold text-primary">
                  {cycle === "yearly" ? price.note : ANNUAL_NOTE[p.annual] + " on yearly billing"}
                </p>
                {maxRhythm && <MaxRhythmSelect value={rhythm} onChange={setRhythm} answer={rhythmAnswer} className="mt-4" />}
                <p className="mt-3 text-sm leading-relaxed text-muted-foreground">{p.tagline}</p>
                <PlanFeatureList
                  features={p.features}
                  className="mt-6 flex-1 space-y-2.5"
                  renderItem={(f, hidden) => (
                    <li key={f} hidden={hidden} className="flex gap-2 text-sm text-muted-foreground">
                      <Check className="mt-0.5 size-4 shrink-0 text-success" />
                      {f}
                    </li>
                  )}
                />
                {maxRhythm ? (
                  <MaxRhythmCheckout rhythm={rhythm} answer={rhythmAnswer} source="plans" className="mt-5" />
                ) : (
                  <PlanCheckoutButton planId={p.id} cycle={cycle} source="plans" className="mt-5" />
                )}
                <PolicyGuidanceLink from="/plans" className="mt-3" />
              </article>
              </TiltCard>
            );
          })}
        </section>

        <section className="ax-container pb-20">
          <h2 className="text-2xl text-foreground md:text-3xl">Done-for-you services</h2>
          <p className="mt-3 max-w-2xl text-sm leading-relaxed text-muted-foreground">
            Two done-for-you services: getting moved in without doing the work yourself, and priority
            support afterwards (an add-on for Basic and Pro, included from Business upwards). Both are limited on purpose, so every company
            we take on receives proper attention.
          </p>

          <div className="mt-7 grid gap-5 md:grid-cols-2">
            {services.map((s) => (
              <article key={s.name} className="ax-plane rounded-3xl p-7">
                <h3 className="text-sm font-bold tracking-tight text-foreground">{s.name}{"soon" in s && s.soon ? <ComingSoonChip /> : null}</h3>
                <p className="mt-4 text-4xl font-extrabold tracking-tight text-foreground">
                  {s.price}
                  <span className="text-sm font-medium text-muted-foreground">{s.unit}</span>
                </p>
                <p className="mt-3 text-sm leading-relaxed text-muted-foreground">{s.body}</p>

                <ul className="mt-5 flex flex-wrap gap-2">
                  {s.tiers.map((t) => (
                    <li
                      key={t}
                      className="rounded-lg border border-border bg-secondary/40 px-2.5 py-1 text-xs font-semibold text-foreground"
                    >
                      {t}
                    </li>
                  ))}
                </ul>

                <ul className="mt-5 space-y-2.5">
                  {s.features.map((f) => (
                    <li key={f} className="flex gap-2 text-sm text-muted-foreground">
                      <Check className="mt-0.5 size-4 shrink-0 text-success" />
                      {f}
                    </li>
                  ))}
                </ul>

                <p className="mt-5 text-xs leading-relaxed text-muted-foreground">{s.terms}</p>
                <p className="mt-2 text-xs font-semibold text-foreground">{s.capacity}</p>

                {"soon" in s && s.soon ? (
                  <ComingSoonButton label={s.cta} className="mt-6 w-full rounded-xl" />
                ) : (
                <Link
                  to={s.to}
                  className="mt-6 block rounded-xl border border-border bg-card px-4 py-3 text-center text-sm font-semibold text-foreground transition-colors hover:bg-surface-2"
                >
                  {s.cta}
                </Link>
                )}
              </article>
            ))}
          </div>

          <p className="mt-8 text-center text-[13px] text-muted-foreground">
            Prefer email? Write directly to{" "}
            <a
              href={`mailto:${PUBLIC_EMAIL}`}
              className="font-semibold text-foreground underline-offset-2 hover:underline"
            >
              {PUBLIC_EMAIL}
            </a>
          </p>
        </section>

        <section className="ax-container pb-20">
          <h2 className="text-2xl text-foreground md:text-3xl">Feature Matrix by Plan</h2>
          <p className="mt-3 max-w-2xl text-sm leading-relaxed text-muted-foreground">
            Exactly what is in each plan, and what is not. A dash means it is not included on that plan.
          </p>

            <CompareTable
              heads={[
                "Basic · £40",
                "Pro · £105",
                "Business · £360",
                "Business Pro · £2,850",
                "Business Premium · £21,000",
                "Business Max · £125,000",
              ]}
              groups={businessCompare}
              minWidth="min-w-[64rem]"
            />
        </section>

        <section className="ax-container pb-24">
          <h2 className="text-2xl text-foreground md:text-3xl">Questions people actually ask</h2>
          <div className="mt-7 grid gap-4 md:grid-cols-2">
            {faqs.map((f) => (
              <article key={f.q} className="ax-plane rounded-3xl p-6">
                <h3 className="text-base font-bold text-foreground">{f.q}{/move-in|managed migration|anexochat/i.test(f.q) ? <ComingSoonChip /> : null}</h3>
                <p className="mt-2 text-sm leading-relaxed text-muted-foreground">{f.a}</p>
              </article>
            ))}
          </div>
          <p className="mt-7 text-sm text-muted-foreground">
                Something not answered here? Write to{" "}
                <span className="text-foreground select-all">resolved@anexomail.com</span>
                {" "}— a person replies, not a portal.
          </p>
        </section>
      </main>
      <SiteFooter />
    </div>
  );
}
