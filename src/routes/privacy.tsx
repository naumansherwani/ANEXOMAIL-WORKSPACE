import { SiteFooter } from "@/components/site/SiteFooter";
import { BackLink } from "@/components/site/BackLink";
import { SiteNav } from "@/components/site/SiteNav";
import { PolicyText } from "@/components/site/PolicyText";
import { PageAnswers } from "@/components/site/WhatIs";
import { POLICIES } from "@/lib/policy-text";
import { createFileRoute, Link } from "@tanstack/react-router";

export const Route = createFileRoute("/privacy")({
  head: () => ({
    meta: [
      { title: "Privacy & account integrity — ANEXOMAIL Workspace" },
      {
        name: "description",
        content:
          "What ANEXOMAIL checks when an account is created, how it protects against repeat abuse, our fair-use ladder, and what happens to your data on exit.",
      },
      { property: "og:title", content: "Privacy & account integrity — ANEXOMAIL Workspace" },
      {
        property: "og:description",
        content:
          "One person, one account. One-way hashed technical signals, a recovery inbox you prove with a code, no third-party moderation, 72-hour export on exit.",
      },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary_large_image" },
    ],
  }),
  component: PrivacyPage,
});

function PrivacyPage() {
  const doc = POLICIES.privacy;
  return (
    <div className="min-h-screen bg-background">
      <SiteNav />
      <main className="ax-container pt-24 pb-16">
        <BackLink />
        <p className="text-xs font-semibold tracking-wider text-muted-foreground uppercase">Policy, version {doc.version}</p>
        <h1 className="ax-display mt-3 text-foreground">{doc.title}</h1>
        <PageAnswers page="privacy" />
        <PolicyText doc={doc} />
        <p className="mt-14 text-sm">
          <Link to="/terms" className="inline-flex min-h-11 items-center text-muted-foreground transition-colors hover:text-foreground">
            Terms of use
          </Link>
        </p>
      </main>
      <SiteFooter />
    </div>
  );
}
