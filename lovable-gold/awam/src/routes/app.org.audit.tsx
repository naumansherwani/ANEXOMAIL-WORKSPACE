import { createFileRoute } from "@tanstack/react-router";

import { LedgerPanel } from "@/components/app/org/LedgerPanel";

export const Route = createFileRoute("/app/org/audit")({
  head: () => ({
    meta: [
      { title: "Audit ledger — ANEXOMAIL Organization Center" },
      {
        name: "description",
        content:
          "A record of every action in your organisation that can not be edited or deleted.",
      },
      { property: "og:title", content: "Audit ledger — ANEXOMAIL Organization Center" },
      {
        property: "og:description",
        content: "A record of every admin action that can not be edited or deleted.",
      },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary_large_image" },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: AuditPage,
});

function AuditPage() {
  return (
    <div className="mx-auto w-full max-w-5xl px-6 py-10 md:px-10">
      <LedgerPanel
        title="Audit ledger"
        hint="Every admin action in your company, in order. Entries can not be edited or deleted."
        empty="Nothing recorded yet. Member revokes, policy changes, session kills, break-glass grants, new mailboxes and exports appear here the moment they happen."
      />
    </div>
  );
}
