// Business Max reader: S/MIME and OpenPGP badges above the message (his 23 Dec 2026 02:18 list). Shown only on Business Max.
import { ShieldCheck } from "lucide-react";
import { useAuth } from "@/lib/auth";
import { isMaxPlan, surfaceFromSession } from "@/lib/plan-surface";
import { mailSecurityBadges } from "@/lib/mail-security-badges";

export function MailSecurityBadges({ message }: { message: { body_text?: string | null; attachments?: { filename?: string | null; mime_type?: string | null }[] | null } }) {
  const { session, organisation } = useAuth();
  const { billed } = surfaceFromSession(session?.user, organisation?.slug);
  if (!isMaxPlan(billed)) return null;
  const badges = mailSecurityBadges(message);
  if (!badges.length) return null;
  return (
    <ul data-ax-secbadges="" className="ml-11 mt-2 flex flex-wrap gap-2" aria-label="How the sender protected this mail">
      {badges.map((b) => (
        <li key={b.kind} title={b.detail} className="inline-flex items-center gap-1 rounded-full border border-border px-2.5 py-1 text-[11px] text-muted-foreground">
          <ShieldCheck className="size-3.5" aria-hidden="true" />
          <span>{b.label}</span>
          <span className="sr-only">. {b.detail}</span>
        </li>
      ))}
    </ul>
  );
}
