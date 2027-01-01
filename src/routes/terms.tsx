import { createFileRoute, Link } from "@tanstack/react-router";

import { BackLink } from "@/components/site/BackLink";
import { PolicyText } from "@/components/site/PolicyText";
import { SiteFooter } from "@/components/site/SiteFooter";
import { SiteNav } from "@/components/site/SiteNav";
import { POLICIES } from "@/lib/policy-text";

export const Route = createFileRoute("/terms")({
  head: () => ({
    meta: [
      { title: "Terms of use — ANEXOMAIL Workspace" },
      { name: "description", content: "The rules between you and ANEXOMAIL in plain words: one person one account, what is not allowed, your data, plans, and how it ends." },
      { property: "og:title", content: "Terms of use — ANEXOMAIL Workspace" },
      { property: "og:description", content: "The rules between you and ANEXOMAIL, in plain words." },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary" },
    ],
  }),
  component: TermsPage,
});

function TermsPage() {
  const doc = POLICIES.terms;
  return (
    <div className="min-h-screen bg-background">
      <SiteNav />
      <main className="ax-container pt-24 pb-16">
        <BackLink />
        <p className="text-xs font-semibold tracking-wider text-muted-foreground uppercase">Policy, version {doc.version}</p>
        <h1 className="ax-display mt-3 text-foreground">{doc.title}</h1>
        <PolicyText doc={doc} />
        <p className="mt-14 flex flex-wrap gap-x-6 gap-y-2 text-sm">
          <Link to="/privacy" className="inline-flex min-h-11 items-center text-muted-foreground transition-colors hover:text-foreground">
            Privacy &amp; account integrity
          </Link>
          <Link to="/billing-policy" className="inline-flex min-h-11 items-center text-muted-foreground transition-colors hover:text-foreground">
            Billing &amp; Seats Policy
          </Link>
        </p>
      </main>
      <SiteFooter />
    </div>
  );
}
