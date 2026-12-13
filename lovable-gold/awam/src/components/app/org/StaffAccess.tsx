/**
 * ORG-S3 (12 Dec 2026, checklist ORG-135): Anexomail staff access. Every look by Anexomail staff is a line on the company's own chain (E224 org_staff_access224),
 * recorded only while an emergency grant is open. The one door with the Hub's support request (ORG-S4, ORG-147) comes next; until then these words describe what is true today.
 */
import { CardBody, StatSkeleton } from "@/components/app/dashboard/DashboardCard";
import { Chip, SectionTitle } from "@/components/app/org/OrgBits";
import { relativeTime } from "@/lib/mail";
import { useStaffAccess } from "@/lib/org";

const SCOPE_WORDS: Record<string, string> = {
  mail_metadata: "message details",
  mail_content: "message content",
  files: "files",
  admin_settings: "admin settings",
  billing: "billing",
};

export function StaffAccessSection() {
  const q = useStaffAccess();
  return (
    <section className="mt-10">
      <SectionTitle
        title="Anexomail staff access"
        hint="Every time someone from Anexomail touches your data, a line appears here in your audit ledger. Staff can only do this while you have an emergency grant open."
      />
      <div className="ax-plane rounded-2xl p-ax-5">
        <CardBody
          query={{ data: q.data, isPending: q.isPending, error: q.error ?? null, refetch: () => void q.refetch() }}
          endpoint="org.staffAccess"
          skeleton={<StatSkeleton rows={2} />}
        >
          {(data) =>
            data.entries.length === 0 ? (
              <p className="ax-caption text-muted-foreground">Nobody from Anexomail has touched your data.</p>
            ) : (
              <ul className="space-y-1.5">
                {data.entries.map((e) => {
                  const scope = e.action.replace(/^staff\.access:/, "");
                  const reason = (e.target ?? "").split(" | ").slice(1).join(" | ");
                  return (
                    <li key={e.seq} className="rounded-xl border border-border px-ax-3 py-ax-2">
                      <div className="flex flex-wrap items-center gap-x-2 gap-y-1">
                        <Chip>#{e.seq}</Chip>
                        <span className="text-[13px] font-semibold text-foreground">
                          {e.actor.replace(/^staff:/, "")} looked at {SCOPE_WORDS[scope] ?? scope}
                        </span>
                        <span className="ax-caption ml-auto text-muted-foreground">{relativeTime(e.created_at)}</span>
                      </div>
                      {reason && <p className="ax-caption mt-1 break-words text-muted-foreground">{reason}</p>}
                    </li>
                  );
                })}
              </ul>
            )
          }
        </CardBody>
      </div>
    </section>
  );
}
