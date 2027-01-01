/**
 * What every badge and card of the public pages means (his 31 Dec 2026 21:39 word: a visitor who presses a badge must understand what it is for).
 * Each one answers three questions in plain words: what it is, what it does for you, and how you check it yourself. A claim nobody can check does not belong here.
 */
export type WhatIs = {
  title: string;
  what: string;
  you: string;
  check: string;
  go: { to: string; hash?: string; words: string };
};

const WHAT = {
  pqc: {
    title: "Post-Quantum Ready",
    what: "The connection between your browser and our servers agrees its secret key with X25519MLKEM768: today's method and a new one built to resist quantum computers, both at once.",
    you: "Somebody who records your traffic today can not open it years later with a stronger computer.",
    check: "In Chrome on a computer, press F12 and open Privacy and security. The connection of this page names X25519MLKEM768.",
    go: { to: "/security", words: "How we protect your mail" },
  },
  device: {
    title: "Device-Verified",
    what: "You sign in with a passkey: your fingerprint, your face or the PIN of your own device. The secret never leaves the device, so there is no code to type and none to steal.",
    you: "A stolen password or a copied link is not enough to open your company's mail.",
    check: "In the workspace, open Settings and Devices. Every device that may sign in is listed, and one press ends it.",
    go: { to: "/security", hash: "sessions-and-devices", words: "Sessions and devices" },
  },
  verified: {
    title: "Cryptographically Verified",
    what: "Our engine signs its answers with two signatures, Ed25519 and ML-DSA-65. A small program inside your browser checks both before anything is shown.",
    you: "An answer that somebody changed on the way is not shown to you. You see that data is unavailable, never a false number.",
    check: "On the front page, change one letter of a real signed answer and watch your own browser refuse it.",
    go: { to: "/", hash: "check", words: "Try it yourself" },
  },
  dkim: {
    title: "DKIM: your signature",
    what: "Every message that leaves carries a signature made with the key of your own domain.",
    you: "Your customers' mail servers can prove that a mail came from you and was not changed on the way.",
    check: "Send yourself a mail and open its original headers. They say dkim=pass with your domain beside it.",
    go: { to: "/security", hash: "records", words: "What happens when it breaks" },
  },
  spf: {
    title: "SPF: who may send",
    what: "One public line in your domain names the servers that may send mail for you.",
    you: "Receivers can tell your real mail from mail that only pretends to be yours.",
    check: "In the workspace, Domains shows the line it found and whether it is right.",
    go: { to: "/security", hash: "records", words: "What happens when it breaks" },
  },
  dmarc: {
    title: "DMARC: what to do with fakes",
    what: "A public rule that tells every mail server what to do with a message that fails the other two checks.",
    you: "Fake invoices in your name can be refused before your customer ever sees them.",
    check: "In the workspace, Domains shows your rule. It starts gently and becomes strict when your own mail passes.",
    go: { to: "/docs", hash: "dns", words: "Set it up step by step" },
  },
  tls: {
    title: "TLS 1.3: a sealed road",
    what: "The road to your browser is closed with TLS 1.3 and AES-256. Older versions are not accepted.",
    you: "Nobody between you and us, on a hotel network or at a provider, can read what passes.",
    check: "Press the sign beside the address in your browser and open the connection details.",
    go: { to: "/security", hash: "records", words: "The six records we watch" },
  },
  inbox: {
    title: "Focused inbox",
    what: "Folders, the list and the open mail side by side, with a key for every common step.",
    you: "You answer without leaving the page: e puts a mail away, c writes a new one, / searches.",
    check: "Open the workspace and move through your mail with j and k.",
    go: { to: "/docs", hash: "shortcuts", words: "All the keys" },
  },
  shared: {
    title: "Shared addresses",
    what: "One address, such as support@ or sales@, answered by several people.",
    you: "Two people never answer the same customer twice, and nothing waits because one person is away.",
    check: "Pricing says which package has it and what it adds.",
    go: { to: "/plans", words: "Compare the packages" },
  },
  contacts: {
    title: "Contacts",
    what: "One record for each person, with the mails, meetings and promises you share.",
    you: "Whoever answers next knows what was said before.",
    check: "Your contacts leave with you at any time as vCard or CSV.",
    go: { to: "/ownership", hash: "export", words: "What an export contains" },
  },
  calendar: {
    title: "Calendar",
    what: "Your meetings beside your mail, with a booking link that shows each guest the time of his own city.",
    you: "A client in Dubai and one in London both book the right hour, without ten mails.",
    check: "Make a booking link and open it on a phone in another time zone.",
    go: { to: "/plans", words: "See it in the packages" },
  },
  tasks: {
    title: "Tasks & notes",
    what: "A mail becomes a task with a person and a day, and keeps its link to the mail.",
    you: "What was promised is not lost when the mail is put away.",
    check: "Every task opens the mail it came from.",
    go: { to: "/plans", words: "See it in the packages" },
  },
  keys: {
    title: "Every key is yours",
    what: "Mailboxes belong to the company, not to the person who uses them. Your domain stays registered in your own name.",
    you: "When somebody leaves, the mail and the customers stay.",
    check: "Your registrar shows your own name on the domain. We never ask you to move it.",
    go: { to: "/ownership", hash: "roles", words: "Who can do what" },
  },
  roles: {
    title: "Roles and policy",
    what: "Owner, admin and member, each with its limits written down.",
    you: "Nobody has more power than his work needs, and an admin can not remove the owner.",
    check: "Ownership lists what every role can and can not do.",
    go: { to: "/ownership", hash: "roles", words: "Read the three roles" },
  },
  audit: {
    title: "Audit trail",
    what: "Each change is written once and joined to the line before it with SHA-256 and SHA-512.",
    you: "A missing or changed line shows itself, also when we are the ones who touched it.",
    check: "Export the record and work the chain out again on your own computer.",
    go: { to: "/ownership", hash: "audit", words: "What the record holds" },
  },
  revoke: {
    title: "Revoke in one move",
    what: "One press ends every session and every device of a person.",
    you: "A lost laptop or an angry goodbye does not leave a door open.",
    check: "The record shows the exact time and which sessions ended.",
    go: { to: "/ownership", hash: "audit", words: "What the record holds" },
  },
  owned: {
    title: "Owned infrastructure",
    what: "Our own mail servers take and send your mail. No outside mail relay stands in between.",
    you: "One company less that could see, delay or lose a message.",
    check: "Look at the Received lines of a mail we delivered: they name our server.",
    go: { to: "/security", hash: "how-we-handle-your-mail", words: "Where your mail lives" },
  },
  export: {
    title: "One-click export",
    what: "Mail as mbox, contacts as vCard and CSV, calendars as ICS: formats every other program can read.",
    you: "You stay because it is good, not because leaving is hard.",
    check: "Every package has the export, with no fee and no request.",
    go: { to: "/ownership", hash: "export", words: "What an export contains" },
  },
} satisfies Record<string, WhatIs>;

export type WhatKey = keyof typeof WHAT;
export const WHAT_IS: Record<WhatKey, WhatIs> = WHAT;

/** Why each public page exists: the questions it answers, each one a way to its answer (his 31 Dec 2026 21:39 word). */
export type PageAnswer = { q: string; to?: string; hash?: string };
export const PAGE_ANSWERS: Record<string, PageAnswer[]> = {
  security: [
    { q: "Is my mail really from me?", hash: "proofs" },
    { q: "What do you check, and what if it breaks?", hash: "records" },
    { q: "Where does my mail live and who can see it?", hash: "how-we-handle-your-mail" },
  ],
  ownership: [
    { q: "Who can do what?", hash: "roles" },
    { q: "What is written down?", hash: "audit" },
    { q: "What do I take with me when I leave?", hash: "export" },
  ],
  partners: [
    { q: "What do I earn?", hash: "earn" },
    { q: "What do I get?", hash: "get" },
    { q: "How do I apply?", hash: "apply" },
  ],
  enterprise: [
    { q: "What does it cost?", hash: "cost" },
    { q: "What exactly do I get?", hash: "detail" },
    { q: "How do I ask for it?", hash: "ask" },
  ],
  privacy: [
    { q: "What do you check about me?", hash: "what-we-check" },
    { q: "How is it protected?", hash: "how-it-is-protected" },
    { q: "How long do you keep it?", hash: "how-long" },
    { q: "What if I am blocked by mistake?", hash: "what-happens" },
  ],
  status: [
    { q: "How do I set up my domain?", to: "/docs", hash: "dns" },
    { q: "My mail does not arrive. What now?", to: "/docs", hash: "trouble" },
  ],
};
