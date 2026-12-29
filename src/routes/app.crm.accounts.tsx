import { useNavigate, createFileRoute, Link } from "@tanstack/react-router";
import { FirstState } from "@/components/app/FirstState";
import { Building2 } from "lucide-react";

import { HealthRing, SectionTitle } from "@/components/app/crm/CrmBits";
import { CardBody, StatSkeleton } from "@/components/app/dashboard/DashboardCard";
import { useCompanies } from "@/lib/contacts";
import { useLocale } from "@/lib/i18n";
import { relativeTime } from "@/lib/mail";

export const Route = createFileRoute("/app/crm/accounts")({
  head: () => ({
    meta: [
      { title: "Accounts — ANEXOMAIL CRM" },
      {
        name: "description",
        content:
          "Every company you actually talk to — people, open threads and health from recorded mail, not a imported list.",
      },
      { property: "og:title", content: "Accounts — ANEXOMAIL CRM" },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: AccountsPage,
});

function AccountsPage() {
  const go = useNavigate();
  const { t } = useLocale();
  const companies = useCompanies({});

  return (
    <div className="mx-auto w-full max-w-6xl px-ax-4 py-ax-5 md:px-ax-5 md:py-ax-6">
      <SectionTitle
        title={t("Accounts")}
        hint={t("Companies built from your real conversations. A company appears here only when mail with its domain exists.")}
      />

      <CardBody
        query={{
          data: companies.data,
          isPending: companies.isPending,
          error: companies.error ?? null,
          refetch: () => void companies.refetch(),
        }}
        endpoint="companies.list"
        skeleton={<StatSkeleton rows={6} />}
      >
        {(data) =>
          data.companies.length === 0 ? (
            <div className="ax-plane rounded-2xl">
              <FirstState title={t("Your companies will appear here")} hint={t("Each company is made from its people and mail.")} primaryCta={{ label: t("Create your first contact"), action: () => void go({ to: "/app/crm/leads" }) }} secondaryCta={{ label: t("Import from CSV"), action: () => void go({ to: "/app/people", search: { view: "people", id: "", q: "", filter: "all", tag: "" } }) }} />
            </div>
          ) : (
            <div className="ax-plane divide-y divide-border rounded-2xl">
              {data.companies.map((c) => (
                <Link
                  key={c.domain}
                  to="/app/people"
                  search={{ view: "companies", id: c.domain, q: "", filter: "all", tag: "" }}
                  className="ax-press flex items-center gap-ax-4 px-ax-4 py-ax-3"
                >
                  <span className="flex size-9 shrink-0 items-center justify-center rounded-xl bg-secondary text-steel">
                    <Building2 className="size-4" />
                  </span>
                  <span className="min-w-0 flex-1">
                    <span className="block truncate text-sm font-semibold text-foreground">
                      {c.name || c.domain}
                    </span>
                    <span className="ax-caption block truncate text-muted-foreground">
                      {c.domain} · {c.people_count} {t("people")} · {c.open_threads} {t("open threads")}
                      {c.last_contact_at ? ` · ${relativeTime(c.last_contact_at)}` : ""}
                    </span>
                  </span>
                  <HealthRing value={c.health_score} />
                </Link>
              ))}
            </div>
          )
        }
      </CardBody>
    </div>
  );
}
