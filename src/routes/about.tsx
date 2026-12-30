import { Link, createFileRoute } from "@tanstack/react-router";
import { Download, Gauge, KeyRound, Layers, MailCheck, Trash2, Zap } from "lucide-react";

import { SiteFooter } from "@/components/site/SiteFooter";
import { SiteNav } from "@/components/site/SiteNav";
import { AlpineWorld } from "@/components/site/world/AlpineWorld";
import { ComingSoonButton } from "@/components/site/ComingSoon";

export const Route = createFileRoute("/about")({
  head: () => ({
    meta: [
      { title: "About ANEXOMAIL — business email built for the people using it" },
      {
        name: "description",
        content:
          "Why ANEXOMAIL exists, what we promise you, how it is different from the mail you use today, and who is behind it.",
      },
      { property: "og:title", content: "About ANEXOMAIL — email that belongs to you" },
      {
        property: "og:description",
        content:
          "Independent, self-funded business email. Your domain, your data, one click out — and speed you can measure.",
      },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary_large_image" },
    ],
  }),
  component: AboutPage,
});

const promises = [
  {
    icon: KeyRound,
    title: "Your data is yours",
    body: "Your mail is never read, mined or sold to train anything. There are no ads, no trackers and no third party sitting in the middle of your inbox.",
  },
  {
    icon: Download,
    title: "No lock-in, ever",
    body: "Everything you have — mail, contacts, calendars, work — comes out in standard formats in one click, on any plan, without asking us for permission.",
  },
  {
    icon: Trash2,
    title: "Delete means deleted",
    body: "When you delete something it leaves the system for real. No shadow copy kept quietly for a rainy day.",
  },
  {
    icon: MailCheck,
    title: "Every message carries your name",
    body: "Mail is signed and verified for your own domain, and you can see that proof yourself instead of opening a support ticket about it.",
  },
];

const pillars = [
  {
    icon: Layers,
    title: "One screen, no reloading",
    body: "Mail, the person you are talking to, and the work attached to it live on the same surface. You stop hopping between five tabs to answer one email.",
  },
  {
    icon: MailCheck,
    title: "A thread is a unit of work",
    body: "Conversations are not just messages. A thread carries what was promised, who owes what, and when it is due — so nothing quietly dies in the inbox.",
  },
  {
    icon: Zap,
    title: "Speed is a feature, not a mood",
    body: "We hold ourselves to numbers, publish them, and treat a slow screen as a bug — not as something you should learn to live with.",
  },
  {
    icon: KeyRound,
    title: "Ownership you can prove",
    body: "Who did what, who has access, what leaves the company, and what proves your domain is yours — all visible, all revokable in one click.",
  },
];

const speed = [
  { value: "One screen", label: "Reply without leaving the thread" },
  { value: "Instant search", label: "Results as you type, not after you wait" },
  { value: "Reads offline", label: "Your recent mail opens with no signal" },
  { value: "Live status", label: "Uptime published, not promised" },
];

const whyUs = [
  {
    icon: Layers,
    title: "The thread carries the work",
    body: "Elsewhere an email is a message you must copy into a task tool, a document and a calendar invite. Here the conversation itself holds the promises made, who owes what, and the day it is due — and it can be closed, not just archived.",
  },
  {
    icon: Zap,
    title: "One surface, zero reloads",
    body: "Mail, the person, the company, the meeting and the work sit on the same screen, with a command bar that reaches every one of them. Reply stays inside the thread; a new message floats above it. Your context never breaks.",
  },
  {
    icon: Gauge,
    title: "Speed with a receipt",
    body: "Every screen has a time budget, every load is recorded, and anything over budget is treated as a bug. You can read those numbers yourself. Nobody else hands you the evidence — they hand you a marketing adjective.",
  },
  {
    icon: MailCheck,
    title: "Proof, not reassurance",
    body: "Signing, sender policy and reporting are checked live and shown as a verdict you can see, with a delivery probe you can run yourself. No support ticket to find out whether your mail is landing.",
  },
  {
    icon: KeyRound,
    title: "Ownership you can act on",
    body: "Roles, departments and policies with an append-only audit ledger, plus one-click removal of a person's access across the whole workspace. Trusted devices with a live trust score — and a single click to kill any of them.",
  },
  {
    icon: Download,
    title: "The exit is built in",
    body: "One-click export of mail, contacts, settings and audit on every plan, and deletion that actually deletes. A product confident in itself does not need to hold your data hostage.",
  },
];

const differences = [
  [
    "A conversation that becomes work",
    "An email thread does more than hold messages. It carries commitments, owners and due dates so the conversation itself can become the work, and the work can be finished.",
  ],
  [
    "Follow-through you can measure",
    "Promises made in email should not disappear into an inbox. ANEXOMAIL surfaces what is still owed, who owes it and when it is due so follow-through becomes visible instead of something you have to remember.",
  ],
  [
    "Know what your inbox is costing you",
    "Every thread can show the time it consumes and the value of that time. ANEXOMAIL exposes Attention Leaks and Deep-Work patterns so you can see where communication is taking your team's attention in numbers, not feelings.",
  ],
  [
    "Trust you can see. Access you control.",
    "Security should not depend on a promise. ANEXOMAIL makes important actions, access and security signals visible, so you can see what is happening instead of simply being told to trust us. Know which devices can reach your workspace and how much you trust them. When a device should no longer have access, revoke it in one click without hunting through accounts, sessions or passwords.",
  ],
  [
    "Your history stays provable",
    "Important security and operational events belong to an append-only record. What happened, when it happened and who did it remains traceable so your audit trail reflects history, not whatever the dashboard happens to show today.",
  ],
  [
    "Offline that tells the truth",
    "When you're offline, ANEXOMAIL keeps your work in a visible outbox. Queued is not sent. A message is only marked sent after the server confirms it with retry state visible instead of a reassuring but meaningless success message.",
  ],
  [
    "Move-in with proof",
    "Moving your company from another provider shouldn't mean hoping everything arrived. ANEXOMAIL's move-in process is designed around staged migration, verification, DNS proof, scheduled cut-over and rollback points with evidence along the way. Managed Migration to Anexomail is coming soon.",
  ],
  [
    "A door out on day one",
    "Your mail, contacts, calendars, settings and other supported data should remain yours. Export them in standard formats, without asking permission. And when you choose to leave, deletion means deletion.",
  ],
];

function AboutPage() {
  return (
    <div className="aw min-h-screen bg-background">
      <AlpineWorld scene="about" />
      <SiteNav />
      <main className="aw-pg">
        {/* His 26 Dec 2026 08:56 PKT order, word for word ("ABOUT KE TOP PE YEH AYE GA EK WORD BHI KAAM NAHI HOGA GATES CHAIRMAN KA ORDER HAI"). */}
        <section className="ax-container pt-20 pb-10 md:pt-24">
          <p className="ax-eyebrow">About</p>
          <h1 className="mt-4 max-w-3xl text-4xl text-foreground md:text-5xl">
            {"You don\u2019t rent your vault. Why are you renting your communication?"}
          </h1>
          <p className="mt-6 max-w-2xl text-base leading-relaxed text-muted-foreground">
            {"For three decades, business email stood still because the incumbents never had an incentive to fix it. They didn\u2019t build a communication system; they built a tollbooth."}
          </p>
          <p className="mt-4 max-w-2xl text-base leading-relaxed text-muted-foreground">
            {"ANEXOMAIL is a first-principles rebuild of private business email on your own name\u2014mail, people, calendar, and the work attached to them on one fast, sovereign surface. Most business email is slow, forgetful, and quietly owned by somebody else\u2019s balance sheet. So we rebuilt it."}
          </p>
        </section>

        <section className="ax-container pb-16">
          <h2 className="text-2xl text-foreground md:text-3xl">Why it was built</h2>
          <div className="mt-6 max-w-3xl space-y-4 text-sm leading-relaxed text-muted-foreground">
            <p>{"Every growing organization hits the same three walls:"}</p>
            <ul className="list-disc space-y-2 pl-5">
              <li><b className="text-foreground">{"Latency scales with importance:"}</b>{" The inbox gets slower the more it matters."}</li>
              <li><b className="text-foreground">{"Zero state tracking:"}</b>{" Things promised in an email get forgotten because a message is only a message, never a task."}</li>
              <li><b className="text-foreground">{"Hostage exits:"}</b>{" The day you decide to leave, you find out how much of your company\u2019s identity, history, and leverage lives inside somebody else\u2019s account."}</li>
            </ul>
            <p>{"None of that is a technical accident. It is what happens when mail is a free add-on to something else being sold, and your attention or your data is the real product. We wanted the opposite: a paid, self-funded system with no ad network, no venture pressure to monetize your data, and only one mandate\u2014speed, truth, and closure, engineered on:"}</p>
            <ul className="list-disc space-y-2 pl-5">
              <li><b className="text-foreground">{"Modern Transport & Real-Time Layer:"}</b>{" WebTransport, QUIC, HTTP/3, and Media over QUIC (IETF MoQ) for ultra-low-latency communication."}</li>
              <li><b className="text-foreground">{"Cryptographic Proof & Verification:"}</b>{" RFC 9421 message signatures with verified hashes, IETF WIMSE workload identity, key commitment, HKDF-SHA512 per-copy derivation, SHA-512 hash chains, and hybrid quantum-resistant signatures."}</li>
              <li><b className="text-foreground">{"Local & Engine Execution:"}</b>{" Rust WebAssembly client-side verification kernel and our Zero-Trust Sovereign Vault Engine\u2014a high-speed, AES-256-GCM encrypted storage engine built in Rust and Tokio\u2014paired with 60-second single-use DBSC-style machine proofs."}</li>
              <li><b className="text-foreground">{"Hard Database & Operational Governance:"}</b>{" Forced RLS, RESTRICTIVE deny walls, DDL event-trigger guards, strict daily read budgets (12 reads / 24h), 30-minute enrollment holds, 6-hour silence windows, and purge-safe key rotation."}</li>
            </ul>
          </div>
        </section>

        <section className="ax-container pb-16">
          <h2 className="text-2xl text-foreground md:text-3xl">One rule. Written in code.</h2>
          <div className="mt-6 max-w-3xl space-y-4 text-sm leading-relaxed text-muted-foreground">
            <p>{"ANEXOMAIL was written from scratch around one idea: a conversation is a piece of work, and work should end. Not be archived. Not be starred. Ended with verifiable proof, hard boundaries, and exit rights you never have to ask permission for."}</p>
            <p className="text-base font-semibold text-foreground">{"Others are still building their empires inside somebody else\u2019s inbox. We built the sovereign standard backed by three decades of lessons, first-principles engineering, and code you don't have to rent."}</p>
          </div>
        </section>

        <section className="ax-container pb-16">
          <h2 className="text-2xl text-foreground md:text-3xl">What we promise you</h2>
          <p className="mt-3 max-w-2xl text-sm leading-relaxed text-muted-foreground">
            Four promises, written plainly, because they are the reason to trust a mail provider at
            all.
          </p>
          <div className="mt-7 grid gap-5 sm:grid-cols-2">
            {promises.map((p) => (
              <article key={p.title} className="ax-plane rounded-3xl p-7">
                <span className="flex size-10 items-center justify-center rounded-xl bg-secondary text-steel">
                  <p.icon className="size-5" aria-hidden="true" />
                </span>
                <h3 className="mt-5 text-lg font-bold text-foreground">{p.title}</h3>
                <p className="mt-2 text-sm leading-relaxed text-muted-foreground">{p.body}</p>
              </article>
            ))}
          </div>
        </section>

        <section className="ax-container pb-16">
          <h2 className="text-2xl text-foreground md:text-3xl">
            Why this is different from the mail you use today
          </h2>
          <p className="mt-3 max-w-2xl text-sm leading-relaxed text-muted-foreground">
            Not more features. Four decisions the rest of the industry never made.
          </p>
          <div className="mt-7 grid gap-5 sm:grid-cols-2">
            {pillars.map((p) => (
              <article key={p.title} className="ax-plane rounded-3xl p-7">
                <span className="flex size-10 items-center justify-center rounded-xl bg-secondary text-steel">
                  <p.icon className="size-5" aria-hidden="true" />
                </span>
                <h3 className="mt-5 text-lg font-bold text-foreground">{p.title}</h3>
                <p className="mt-2 text-sm leading-relaxed text-muted-foreground">{p.body}</p>
              </article>
            ))}
          </div>
        </section>

        <section className="ax-container pb-16">
          <div className="ax-plane rounded-3xl p-8 md:p-10">
            <p className="ax-eyebrow flex items-center gap-2">
              <Gauge className="size-3.5" aria-hidden="true" /> Why it feels fast
            </p>
            <h2 className="mt-4 max-w-2xl text-2xl text-foreground md:text-3xl">
              Speed is measured here, not marketed.
            </h2>
            <p className="mt-4 max-w-2xl text-sm leading-relaxed text-muted-foreground">
              We keep a budget for how long every screen is allowed to take, record what it actually
              took, and treat anything over budget as a bug to fix. That record is public.
            </p>
            <div className="mt-7 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
              {speed.map((s) => (
                <div key={s.value} className="rounded-2xl bg-secondary/50 p-5">
                  <p className="text-base font-bold text-foreground">{s.value}</p>
                  <p className="mt-1 text-xs leading-relaxed text-muted-foreground">{s.label}</p>
                </div>
              ))}
            </div>
            <Link
              to="/status"
              className="mt-7 inline-flex rounded-full bg-primary px-5 py-2.5 text-sm font-semibold text-primary-foreground transition-colors hover:bg-primary/85"
            >
              See the live status page
            </Link>
          </div>
        </section>

        <section className="ax-container pb-16">
          <p className="ax-eyebrow" id="why-anexomail">
            Why ANEXOMAIL
          </p>
          <h2 className="mt-4 max-w-3xl text-2xl text-foreground md:text-3xl">
            Why you should use ANEXOMAIL — and why it is not like the mail you have now.
          </h2>
          <p className="mt-4 max-w-2xl text-sm leading-relaxed text-muted-foreground">
            The tools most companies use were designed to store messages. ANEXOMAIL is designed to
            finish work. That single difference changes everything about how the day feels.
          </p>
          <div className="mt-7 grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
            {whyUs.map((w) => (
              <article key={w.title} className="ax-plane rounded-3xl p-7">
                <span className="flex size-10 items-center justify-center rounded-xl bg-secondary text-steel">
                  <w.icon className="size-5" aria-hidden="true" />
                </span>
                <h3 className="mt-5 text-lg font-bold text-foreground">{w.title}</h3>
                <p className="mt-2 text-sm leading-relaxed text-muted-foreground">{w.body}</p>
              </article>
            ))}
          </div>

          <div className="mt-10">
            <h3 className="text-lg font-bold text-foreground">
              Eight things you will not find in the mail you use today
            </h3>
            <dl className="mt-5 grid gap-px overflow-hidden rounded-2xl border border-border sm:grid-cols-2">
              {differences.map(([term, detail]) => (
                <div key={term} className="ax-plane rounded-none border-0 p-5">
                  <dt className="text-sm font-semibold text-foreground">{term}</dt>
                  <dd className="mt-1.5 text-[12px] leading-relaxed text-muted-foreground">
                    {detail}
                  </dd>
                </div>
              ))}
            </dl>
          </div>
        </section>

        <section className="ax-container pb-16">
          <div className="ax-plane rounded-3xl p-8 md:p-10">
            <p className="ax-eyebrow">The Founder Vision</p>
            <h2 className="mt-4 text-2xl text-foreground md:text-3xl">Who is behind it</h2>
            {/* THE FOUNDER VISION, word for word (his 28 Dec 2026 02:28 word: "sirf yeh ek ek line about main dalo gates ko mera hukam hai"); it replaces his 25 Dec note. */}
            <div className="mt-6 max-w-2xl space-y-4 text-sm leading-relaxed text-muted-foreground">
              <p className="text-base leading-relaxed text-foreground">
                {"I built ANEXOMAIL because business communication should belong to the organizations that depend on it—not to the platforms that host it."}
              </p>
              <p>
                {"For more than three decades, business email has operated like rented territory. A company owns its name, builds its reputation, and accumulates decades of critical history, yet its messages, cryptographic keys, audit trails, and exit rights remain hostage to someone else's terms."}
              </p>
              <p className="text-base font-semibold text-foreground">
                {"I am here to end rented communication."}
              </p>
              <p>
                {"ANEXOMAIL is engineered and operated by a small, self-funded team. There are no venture investors waiting for an exit and no hidden data business subsidizing the price. Incentives decide everything: a company built to sell out will eventually monetize your dependency. A company sustained purely by its customers has to earn every single renewal."}
              </p>
              <p>
                {"Our infrastructure runs on dedicated hardware in the EU under our direct stewardship—never white-labeled capacity resold behind an invoice. When something breaks, you do not reach a script. There is no tier-one shield and no ticket graveyard; the minds that architected the kernel own the failure."}
              </p>
              <p>
                {"I do not ask for blind trust. We write the law into the code. As I believe, security should be proven by design, not promised in prose. Rather than asking for trust on faith, we enforce key constraints through cryptography, system boundaries, and hash verification that can be independently checked."}
              </p>
              <p>
                {"Every answer is verified by a Rust WebAssembly kernel inside your own browser before it renders. WebTransport is locked to post-quantum standards. Audit records prove what happened without exposing who you are. And our rule on ownership is absolute: you should be able to take your data with you at any time, and when you choose to erase it, delete means delete. No quiet shadow archives. No retained leverage."}
              </p>
              <p>
                {"Beneath the cryptography, the interface itself is built as a cinematic living workspace—time-aware, subtly illuminated, and designed to respond to your day rather than feel like another static inbox."}
              </p>
              <p>
                {"Honesty also means refusing to stage perfection. When a component is degraded, our status page says so plainly. When an operation fails, you see the failure—not a polite illusion. When a future tool consumes credits, you see the exact cost before it runs."}
              </p>
              <p className="text-base font-semibold text-foreground">
                {"The product will keep evolving. The principles will not. I say it plainly, and I always will: I build ANEXOMAIL, but you own it."}
              </p>
              <p>
                {"One more system is in development: ANEXOMAIL AI is coming soon. It will operate behind its own separate boundary and is not yet open. We would rather ship something earned than an unfinished promise. Your email plan does not depend on it and does not include it."}
              </p>
              <p className="text-base font-semibold text-foreground">
                {"Built for freedom. Designed for control. Owned by you."}
              </p>
              <p>
                {"I am not building just another inbox. I am building a new relationship between people, technology, and ownership."}
              </p>
              <p className="text-base font-semibold text-foreground">
                {"The future is yours to shape. Yours to control."}
              </p>
            </div>
            <div className="mt-8 border-t border-border pt-6">
              <p className="text-base font-bold text-foreground">Muhammad Nauman Sherwani</p>
              <p className="ax-caption mt-1 text-muted-foreground">Founder &amp; Chairman, ANEXOMAIL</p>
            </div>
          </div>
        </section>

        <section className="ax-container pb-24">
          <div className="ax-plane flex flex-col gap-5 rounded-3xl p-8 md:flex-row md:items-center md:justify-between md:p-10">
            <div className="max-w-xl">
              <h2 className="text-2xl text-foreground">Move your company across.</h2>
              <p className="mt-3 text-sm leading-relaxed text-muted-foreground">
                Bring your existing mail, contacts and calendars with their full history. You keep
                working while it happens, and you decide the day you switch.
              </p>
            </div>
            <div className="flex shrink-0 flex-wrap gap-3">
              <Link
                to="/plans"
                className="rounded-full bg-primary px-5 py-2.5 text-sm font-semibold text-primary-foreground transition-colors hover:bg-primary/85"
              >
                See plans
              </Link>
              <ComingSoonButton label="Book Managed Migration to Anexomail" />
            </div>
          </div>
        </section>
      </main>
      <SiteFooter />
    </div>
  );
}
