/**
 * Founder + AI address plan (locked config, not data).
 *
 * This is the provisioning TARGET. Whether a mailbox actually exists is
 * server truth (`/api/founder/mailboxes`) — the deck shows plan vs reality
 * side by side so nothing is ever claimed as live before it is.
 */

import type { MailboxKind } from "@/lib/founder";

export type PlannedMailbox = {
  address: string;
  display_name: string;
  kind: MailboxKind;
  note: string;
  /** AI that owns replies for this address. */
  agent?: string;
};

export const FOUNDER_WORKSPACE_HOST = "founderworkspace.anexomail.com";

/**
 * FINAL list (locked 8 Sep 2026). Sirf yeh addresses banti hain — aur koi nahi.
 * postmaster@ / abuse@ / dmarc@ sirf forward hain (koi inbox nahi) -> resolved@.
 */
export const FOUNDER_MAILBOXES: PlannedMailbox[] = [
  {
    address: "naumansherwani.founder@anexomail.com",
    display_name: "Muhammad Nauman Sherwani",
    kind: "founder",
    note: "Founder ka ek hi inbox. Company ke mailboxes (hello, moveyourbusiness, resolved, billing) Resolution Hub mein hain, yahan copy nahi aati.",
  },
];

/** Family accounts — aam user. Founder protocol nahi. */
export const FAMILY_MAILBOXES: PlannedMailbox[] = [
  {
    address: "humzasherwani@anexomail.com",
    display_name: "Humza Sherwani",
    kind: "family",
    note: "Business Pro tester. Private inbox — founder copy nahi.",
  },
  {
    address: "raanasherwani@anexomail.com",
    display_name: "Raana Sherwani",
    kind: "family",
    note: "AI Executive tester. Private inbox — founder copy nahi.",
  },
  {
    address: "masoodsherwani@anexomail.com",
    display_name: "Masood Sherwani",
    kind: "family",
    note: "Pro tester (Basic included). Private inbox — founder copy nahi.",
  },
];

/** The Resolution Hub's mailboxes (AD05, his 22 Nov 11:06 plan; his 28 Dec 2026 09:23 word: not the founder's). Kept as the plan list; the founder page does not show them. */
export const SUPPORT_MAILBOXES: PlannedMailbox[] = [
  {
    address: "resolved@anexomail.com",
    display_name: "ANEXOMAIL Resolved",
    kind: "support",
    note: "Support ka asli inbox. postmaster, abuse aur DMARC reports bhi yahin.",
    agent: "Leo",
  },
  {
    address: "moveyourbusiness@anexomail.com",
    display_name: "ANEXOMAIL Move-Ins",
    kind: "support",
    note: "Move-in aur Priority Support inquiries.",
    agent: "Leo",
  },
  {
    address: "hello@anexomail.com",
    display_name: "ANEXOMAIL",
    kind: "support",
    note: "First contact aur sales sawal.",
    agent: "Leo",
  },
  {
    address: "billing@anexomail.com",
    display_name: "ANEXOMAIL Billing",
    kind: "support",
    note: "Invoices aur plan changes. Money topics approval ke baghair nahi jaate.",
    agent: "Leo",
  },
  {
    address: "noreply@anexomail.com",
    display_name: "ANEXOMAIL (no reply)",
    kind: "system",
    note: "Outbound system mail. Inbound silently discard.",
  },
];

export const AI_MAILBOXES: PlannedMailbox[] = [
  {
    address: "leo@anexomail.com",
    display_name: "Leo — ANEXOMAIL AI",
    kind: "agent",
    note: "Workspace AI reply pipeline.",
    agent: "Leo",
  },
];

/** What the founder page counts and provisions (the Hub's mailboxes are not here, his 28 Dec 2026 09:23 word). */
export const PLANNED_MAILBOXES: PlannedMailbox[] = [
  ...FOUNDER_MAILBOXES,
  ...FAMILY_MAILBOXES,
  ...AI_MAILBOXES,
];


export const KIND_LABEL: Record<MailboxKind, string> = {
  founder: "Founder",
  family: "Family",
  agent: "AI",
  industry: "Industry AI",
  support: "Support",
  system: "System",
};
