import { createFileRoute } from "@tanstack/react-router";

import { ParkedPage } from "@/components/app/ParkedPage";

// Import of old mail belongs to Managed Migration to Anexomail, a separate product that is parked (his 23 Dec 2026
// 05:31 word: "YEH COMING SOON HAI ... YEH ALAG PRODUCT BANYE GA"). The screen code stays intact in
// src/components/app/migrate/ImportMailPage.tsx, unmounted; it comes back only on his word.
export const Route = createFileRoute("/app/import")({
  head: () => ({
    meta: [
      { title: "Import mail — ANEXOMAIL" },
      { name: "description", content: "Managed Migration to Anexomail is coming soon." },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: () => <ParkedPage product="managed_move_in" heading="Managed Migration to Anexomail" />,
})
