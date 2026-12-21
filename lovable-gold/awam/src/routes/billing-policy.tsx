import { Link, createFileRoute } from "@tanstack/react-router";
import { ArrowLeft } from "lucide-react";
import { returnTarget, safeReturn } from "@/lib/policy-return";
import { ALL_PLAN_CARDS, money } from "@/lib/plans";
import { MAX_RHYTHMS, rhythmSaving } from "@/lib/billing-rhythm";

export const Route = createFileRoute("/billing-policy")({
  validateSearch: (s: Record<string, unknown>): { from?: string } => {
    const from = safeReturn(s.from);
    return from ? { from } : {};
  },
  head: () => ({
    meta: [
      { title: "Billing policy — ANEXOMAIL Workspace" },
      {
        name: "description",
        content:
          "How Anexomail bills every plan: prices, billing periods, renewal, Business Max 3-month and 6-month periods, cancelling, why payments are not refunded, and how user seats are counted.",
      },
      { property: "og:title", content: "Billing policy — ANEXOMAIL Workspace" },
      { property: "og:type", content: "website" },
    ],
  }),
  component: BillingPolicyPage,
});

const POLICY_SECTIONS = [
  { id: "plans-and-prices", label: "Plans and prices" },
  { id: "billing-and-renewal", label: "Billing period and renewal" },
  { id: "business-max-periods", label: "Business Max periods" },
  { id: "changing-your-package", label: "Changing your package" },
  { id: "users-and-seats", label: "Users and seats" },
  { id: "cancelling", label: "Cancelling" },
  { id: "refunds", label: "Why we do not refund" },
  { id: "payments", label: "Payments and VAT" },
  { id: "billing-faq", label: "Questions" },
];

/** People per plan, the published numbers (the same as the Users and seats section). */
const PEOPLE: Record<string, string> = {
  basic: "Up to 5",
  pro: "Up to 20",
  business: "Up to 60",
  business_pro: "Up to 570",
  business_premium: "Up to 7,000",
  business_max: "Unlimited",
};

/** His 22 Dec 2026 word (R11): the rest of the billing matters go into questions and answers. */
const BILLING_FAQ = [
  {
    q: "When does my billing month start?",
    a: "On the day you buy. There is no fixed billing day; your Billing page shows your own dates and counts the days.",
  },
  {
    q: "Does my plan renew by itself?",
    a: "Monthly and yearly plans renew automatically until you cancel. Business Max 3-month and 6-month periods do not; you pay each period yourself.",
  },
  {
    q: "I paid Business Max for 3 months. Why can I not choose 3 months again?",
    a: "The 3-month and 6-month periods take turns. After 3 months your next period is 6 months, and after 6 months it is 3 months. You can also move to Business Max monthly.",
  },
  {
    q: "Can I pay my next Business Max period early?",
    a: "Yes. The new months start when your current period ends, so paying early never shortens what you already paid for.",
  },
  {
    q: "What happens if my Business Max period ends and I have not paid?",
    a: "Your workspace is paused until the next period is paid. Nothing is deleted, incoming mail is kept safe, and your Billing page stays open.",
  },
  {
    q: "Can I turn off the day counter?",
    a: "Yes, in Settings, Appearance, Billing day counter. The dates of your period are still shown.",
  },
  {
    q: "Can I get a refund if I cancel in the middle of a period?",
    a: "No. Your plan stays active until the end of the period you paid for, and nothing is charged after that. The reasons are in the section Why we do not refund.",
  },
  {
    q: "Why does my statement say Polar?",
    a: "Polar is our payment partner and the merchant of record, so their name may appear next to the charge.",
  },
  {
    q: "Are taxes included?",
    a: "No. Prices are in GBP before tax. VAT or local sales tax is calculated at checkout and shown separately on every receipt.",
  },
];

function BillingPolicyPage() {
  const { from } = Route.useSearch();
  return (
    <main className="ax-container py-16">
      <Link
        to={returnTarget(from)}
        className="mb-8 inline-flex min-h-11 items-center gap-2 rounded-xl border border-border px-4 text-sm font-semibold text-foreground hover:bg-muted"
        aria-label="Back to the page you came from"
        data-ax-policy-back
      >
        <ArrowLeft className="size-4" aria-hidden="true" />
        Back
      </Link>
      <p className="text-xs font-semibold tracking-wider text-muted-foreground uppercase">Policy</p>
      <h1 className="ax-display mt-3 text-foreground">Billing Policy</h1>
      <p className="mt-4 max-w-3xl text-sm leading-relaxed text-muted-foreground">
        This page explains, in plain words, how every Anexomail plan is billed: what you pay, when your billing period
        starts and ends, how renewal and cancelling work, and why payments are not refunded. Questions about your own
        account go to{" "}
        <span className="font-semibold text-foreground select-all">resolved@anexomail.com</span>.
      </p>

      <nav aria-label="On this page" className="mt-6 flex max-w-3xl flex-wrap gap-2 text-[12px]">
        {POLICY_SECTIONS.map((x) => (
          <a key={x.id} href={`#${x.id}`} className="inline-flex min-h-9 items-center rounded-full border border-border px-3 font-semibold text-foreground hover:bg-muted">
            {x.label}
          </a>
        ))}
      </nav>

      <section id="plans-and-prices" className="mt-12 max-w-3xl space-y-4">
        <h2 className="ax-heading text-foreground">Plans and prices</h2>
        <p className="text-sm leading-relaxed text-muted-foreground">
          Every plan is one flat price for the whole company. Your plan sets how many people can sign in; adding a
          person inside that number costs nothing extra. There is no setup fee, no usage meter and no surprise line
          item.
        </p>
        <div className="overflow-x-auto">
          <table className="w-full min-w-[520px] text-left text-sm">
            <thead className="text-[12px] text-muted-foreground">
              <tr>
                <th className="py-2 pr-4 font-medium">Plan</th>
                <th className="py-2 pr-4 font-medium">Monthly</th>
                <th className="py-2 pr-4 font-medium">Longer period</th>
                <th className="py-2 font-medium">People</th>
              </tr>
            </thead>
            <tbody className="text-muted-foreground">
              {ALL_PLAN_CARDS.map((pl) => (
                <tr key={pl.id} className="border-t border-border align-top">
                  <td className="py-2 pr-4 font-semibold text-foreground">{pl.name}</td>
                  <td className="py-2 pr-4">{money(pl.monthly)} a month</td>
                  <td className="py-2 pr-4">
                    {pl.id === "business_max"
                      ? MAX_RHYTHMS.map((r) => `${money(r.price)} every ${r.months} months`).join(" or ")
                      : `${money(pl.yearly)} a year`}
                  </td>
                  <td className="py-2">{PEOPLE[pl.id] ?? ""}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <ul className="space-y-3 text-sm leading-relaxed text-muted-foreground">
          <li>
            <strong className="text-foreground">Basic and Pro.</strong> Billed monthly or yearly. Yearly billing costs
            the price of eleven months, so one month is free.
          </li>
          <li>
            <strong className="text-foreground">Business, Business Pro and Business Premium.</strong> Billed monthly or
            yearly. Yearly billing costs the price of ten months, so two months are free.
          </li>
          <li>
            <strong className="text-foreground">Business Max.</strong> Billed monthly, every 3 months or every 6
            months. The 3-month and 6-month periods each cost 25% less than paying monthly for the same months.
          </li>
          <li>
            All prices are in pounds sterling (GBP) and do not include tax. VAT or local sales tax is worked out at
            checkout from your country and VAT number, and is shown as its own line on every receipt.
          </li>
        </ul>
      </section>

      <section id="billing-and-renewal" className="mt-12 max-w-3xl space-y-4">
        <h2 className="ax-heading text-foreground">Your billing period and renewal</h2>
        <p className="text-sm leading-relaxed text-muted-foreground">
          <strong className="text-foreground">Your billing period starts on the day you buy.</strong> There is no
          fixed billing day of the month. If you buy on the 9th, your month runs from the 9th to the 9th; a yearly
          plan runs from that day to the same day next year.
        </p>
        <p className="text-sm leading-relaxed text-muted-foreground">
          Your Billing page shows the dates of your current period, the date you have paid until, and a day counter:
          Day 1, Day 2, Day 3 and the days that are left. The counter follows the real calendar, so a 31-day month
          counts 31 days and a 30-day month counts 30. If you prefer not to see it, turn it off in{" "}
          <strong className="text-foreground">Settings &rarr; Appearance &rarr; Billing day counter</strong>; you can
          turn it on again at any time.
        </p>
        <ul className="space-y-3 text-sm leading-relaxed text-muted-foreground">
          <li>
            <strong className="text-foreground">Monthly and yearly plans renew automatically</strong> at the end of
            each period, at the same price, until you cancel.
          </li>
          <li>
            <strong className="text-foreground">Business Max 3-month and 6-month periods do not renew by
            themselves.</strong> Each one is a single payment for the months it covers. You pay the next period
            yourself, from your Billing page.
          </li>
          <li>
            Your plan is active for the whole period you have paid for. Your Billing page shows a reminder 14, 7, 3
            and 1 days before a Business Max period ends.
          </li>
        </ul>
      </section>

      <section id="business-max-periods" className="mt-12 max-w-3xl space-y-4">
        <h2 className="ax-heading text-foreground">Business Max: 3-month and 6-month periods</h2>
        <p className="text-sm leading-relaxed text-muted-foreground">
          Business Max is available on three billing cycles: monthly ({money(125000)}), every 3 months (
          {money(MAX_RHYTHMS[0]!.price)}) and every 6 months ({money(MAX_RHYTHMS[1]!.price)}).
        </p>
        <p className="text-sm leading-relaxed text-muted-foreground">
          Each period is one single, predictable payment for the months it covers, so your finance team can plan with
          confidence. The 3-month and 6-month cycles are priced at a 25% saving against monthly billing (
          {money(rhythmSaving("quarterly"))} on a 3-month period, {money(rhythmSaving("six_monthly"))} on a 6-month
          period), equivalent to {money(375000)} over twelve months.
        </p>
        <p className="text-sm leading-relaxed text-muted-foreground">
          Your plan is active for the full period you have paid for. On the monthly cycle your plan renews
          automatically at the end of each month. On the 3-month and 6-month cycles the next period is the other
          length (see below), so you confirm and pay it from your Billing page; we remind you 14, 7, 3 and 1 days
          before your paid period ends.
        </p>
        <p className="text-sm leading-relaxed text-muted-foreground">
          You can cancel at any time. Your plan stays active until the end of the period you have already paid for.
        </p>
        <p className="text-sm leading-relaxed text-muted-foreground">
          All prices are in GBP and exclude any applicable taxes, which are calculated at checkout. Payments are
          processed by Polar, our merchant of record, so the name Polar may appear on your statement.
        </p>
        <p className="text-sm leading-relaxed text-muted-foreground">
          Need a different arrangement, such as invoicing for a specific contract? Contact us at{" "}
          <span className="select-all text-foreground">hello@anexomail.com</span>. For help with your account, our
          support team is at <span className="select-all text-foreground">resolved@anexomail.com</span>.
        </p>
        <ul className="space-y-3 text-sm leading-relaxed text-muted-foreground">
          <li>
            <strong className="text-foreground">The two periods take turns.</strong> After a 3-month period, your next
            period is 6 months. After a 6-month period, your next period is 3 months. Two 3-month periods in a row are never possible, and neither are two 6-month periods. The period that is not
            available is shown with a block sign and cannot be bought.
          </li>
          <li>
            <strong className="text-foreground">You can pay ahead.</strong> You may pay your next period before the
            current one ends. Its months begin when your current period ends, so nothing you paid for is lost.
          </li>
          <li>
            <strong className="text-foreground">If a period ends and the next one is not paid,</strong> your
            workspace is paused for everyone in your company until the next period is paid. Nothing is deleted,
            incoming mail is kept safe for you, and your Billing page stays open so you can pay.
          </li>
          <li>
            You can move to Business Max monthly, or to another plan, at any time (see Changing your package).
          </li>
          <li>
            A 3-month or 6-month period is bought from a signed-in account, so the payment is tied to your company
            from the first second.
          </li>
        </ul>
      </section>

      <section id="changing-your-package" className="mt-12 max-w-3xl space-y-4">
        <h2 className="ax-heading text-foreground">Changing your package</h2>
        <p className="text-sm leading-relaxed text-muted-foreground">
          When you move to another package — for example from Basic to Pro — you pay the{" "}
          <strong className="text-foreground">full price of the new package</strong>. What you
          already paid for your current package is{" "}
          <strong className="text-foreground">not credited, not adjusted and not refunded</strong>.
        </p>
        <ul className="space-y-3 text-sm leading-relaxed text-muted-foreground">
          <li>
            Your new package starts as soon as its payment succeeds. Only then is your previous
            subscription closed, so you are never charged for both going forward.
          </li>
          <li>
            If the new payment does not go through, nothing changes: your current package keeps
            running.
          </li>
          <li>There are no usage meters and no surprise line items — one flat price per package.</li>
        </ul>
      </section>


      <section id="users-and-seats" className="mt-12 max-w-3xl space-y-4">
        <h2 className="ax-heading text-foreground">Users and seats: how your plan counts people</h2>
        <p className="text-sm leading-relaxed text-muted-foreground">
          Each Anexomail plan includes a set number of user seats: Basic 5, Pro 20, Business 60,
          Business Pro 570 and Business Premium 7,000. Business Max includes unlimited users.
        </p>
        <p className="text-sm leading-relaxed text-muted-foreground">
          A company can never have more users than its plan includes. A seat is counted for every
          active user and for every invitation that has been sent and has not yet expired. All the
          companies on one account share the seats of that account&apos;s plan.
        </p>
        <p className="text-sm leading-relaxed text-muted-foreground">
          When a person leaves your company, their seat stays reserved on your account until our
          support team releases it. To release a seat, the account owner or an administrator should
          email{" "}
          <a href="mailto:resolved@anexomail.com?subject=Release%20a%20seat" className="font-semibold text-foreground underline underline-offset-2">
            resolved@anexomail.com
          </a>{" "}
          and name the person who has left. Our support team will review the request and release
          the seat within 48 business hours (Monday to Friday).
        </p>
        <p className="text-sm leading-relaxed text-muted-foreground">
          Invitations that are cancelled or that expire free their seat straight away. If you need
          more seats, you can move to a larger plan at any time.
        </p>
      </section>

      <section id="cancelling" className="mt-12 max-w-3xl space-y-4">
        <h2 className="ax-heading text-foreground">Cancelling</h2>
        <ul className="space-y-3 text-sm leading-relaxed text-muted-foreground">
          <li>
            You can cancel at any time from <strong className="text-foreground">Billing &rarr; Manage billing</strong>.
            There is no phone call and no notice period.
          </li>
          <li>
            When you cancel, your plan stays active until the end of the period you have already paid for. Nothing is
            charged after that.
          </li>
          <li>
            Before your period ends you can export your data yourself: mail, contacts and calendars in standard
            formats. Your domain always remains yours.
          </li>
        </ul>
      </section>

      <section id="refunds" className="mt-12 max-w-3xl space-y-4">
        <h2 className="ax-heading text-foreground">Why we do not refund</h2>
        <p className="text-sm leading-relaxed text-muted-foreground">
          Payments for Anexomail plans are not refunded, in full or in part, including when you cancel or move to
          another plan before a period ends. We want to be open about the reasons:
        </p>
        <ul className="space-y-3 text-sm leading-relaxed text-muted-foreground">
          <li>
            <strong className="text-foreground">You try everything before you pay.</strong> We give a 3-day trial
            in which everything is offered, so you experience the whole service first and choose your plan knowing
            exactly what you are buying.
          </li>
          <li>
            <strong className="text-foreground">The price is known before you pay.</strong> Every plan is one flat,
            published price. Nothing is added later, so there is never an unexpected charge to give back.
          </li>
          <li>
            <strong className="text-foreground">The service is yours from the first minute.</strong> The moment a
            payment succeeds, mailboxes, storage and capacity for your whole company are set aside for the full
            period. That capacity cannot be given to anyone else.
          </li>
          <li>
            <strong className="text-foreground">You are never locked in.</strong> You can cancel at any time, you keep
            everything you paid for until the last day of the period, and renewal stops.
          </li>
          <li>
            <strong className="text-foreground">Your data is always yours.</strong> You can export it yourself before
            you leave, so you never need to pay to get your own information back.
          </li>
          <li>
            <strong className="text-foreground">It keeps prices fair for everyone.</strong> One simple rule for every
            customer means no hidden fees and no special deals paid for by other companies.
          </li>
        </ul>
        <p className="text-sm leading-relaxed text-muted-foreground">
          If you believe a charge is wrong, for example the same payment taken twice, write to{" "}
          <span className="font-semibold text-foreground select-all">resolved@anexomail.com</span> and we will look
          into it. Nothing on this page limits any right that the law gives you and that cannot be excluded.
        </p>
      </section>

      <section id="payments" className="mt-12 max-w-3xl space-y-4">
        <h2 className="ax-heading text-foreground">Payments, receipts and VAT</h2>
        <ul className="space-y-3 text-sm leading-relaxed text-muted-foreground">
          <li>
            Payments are processed securely by our payment partner, Polar, who acts as the merchant of record. For
            that reason the name Polar may appear on your card or bank statement. We never see or store your card
            details.
          </li>
          <li>
            You can change your card and download VAT invoices yourself at any time from{" "}
            <strong className="text-foreground">Billing &rarr; Manage billing</strong>, in Polar&apos;s secure portal.
            Polar emails a receipt after each payment.
          </li>
          <li>
            Your Billing page also keeps a signed receipt of every payment, which you can check on your own device.
          </li>
          <li>
            If a renewal payment fails, your Billing page says so and the payment is tried again. Update your card in
            Manage billing to avoid a break.
          </li>
        </ul>
        <p className="text-sm leading-relaxed text-muted-foreground">
          Need a different arrangement, such as an invoice for a specific contract? Write to{" "}
          <span className="font-semibold text-foreground select-all">hello@anexomail.com</span>. For help with your
          account, our support team is at{" "}
          <a href="mailto:resolved@anexomail.com?subject=Billing%20help" className="font-semibold text-foreground underline underline-offset-2">
            resolved@anexomail.com
          </a>
          .
        </p>
      </section>

      <section id="billing-faq" className="mt-12 max-w-3xl space-y-4">
        <h2 className="ax-heading text-foreground">Billing questions</h2>
        <dl className="space-y-5">
          {BILLING_FAQ.map((f) => (
            <div key={f.q}>
              <dt className="text-sm font-semibold text-foreground">{f.q}</dt>
              <dd className="mt-1 text-sm leading-relaxed text-muted-foreground">{f.a}</dd>
            </div>
          ))}
        </dl>
      </section>
    </main>
  );
}
