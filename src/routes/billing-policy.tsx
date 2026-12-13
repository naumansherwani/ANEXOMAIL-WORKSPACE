import { Link, createFileRoute } from "@tanstack/react-router";
import { ArrowLeft } from "lucide-react";
import { returnTarget, safeReturn } from "@/lib/policy-return";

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
          "Changing package means paying the new package's full price. No credit or refund for the old one. How user seats are counted and released. How cancelling works.",
      },
      { property: "og:title", content: "Billing policy — ANEXOMAIL Workspace" },
      { property: "og:type", content: "website" },
    ],
  }),
  component: BillingPolicyPage,
});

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
      <h1 className="ax-display mt-3 text-foreground">Billing policy</h1>

      <section className="mt-10 max-w-3xl space-y-4">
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

      <section className="mt-12 max-w-3xl space-y-4">
        <h2 className="ax-heading text-foreground">Cancelling, card and VAT</h2>
        <ul className="space-y-3 text-sm leading-relaxed text-muted-foreground">
          <li>
            You can cancel, change your card or download VAT invoices yourself at any time from{" "}
            <strong className="text-foreground">Billing &rarr; Manage billing</strong>, in Polar&apos;s
            secure portal. We never see or store your card details.
          </li>
          <li>
            Payments are processed by Polar, who acts as the seller of record and issues your
            receipts.
          </li>
        </ul>
        <p className="text-sm leading-relaxed text-muted-foreground">
          Every charge, receipt and VAT invoice is in <strong className="text-foreground">Billing &rarr; Manage billing</strong>, and Polar emails a receipt automatically after each payment.
          Anything wrong with a charge? Write to{" "}
          <a href="mailto:resolved@anexomail.com?subject=Billing%20help" className="font-semibold text-foreground underline underline-offset-2">
            resolved@anexomail.com
          </a>{" "}
          and we will sort it out.
        </p>
      </section>
    </main>
  );
}
