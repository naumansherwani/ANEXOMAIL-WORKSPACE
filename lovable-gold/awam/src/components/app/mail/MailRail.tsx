import { Link } from "@tanstack/react-router";
import {
  AlarmClock,
  Archive,
  AtSign,
  ChevronDown,
  ChevronUp,
  Clock,
  Layers,
  DownloadCloud,
  FileText,
  Inbox,
  PenLine,
  Send,
  ShieldAlert,
  Star,
  Tag,
  Trash2,
  UserCheck,
} from "lucide-react";
import { useState, type ComponentType } from "react";

import { NotWired } from "@/components/app/dashboard/DashboardCard";
import { SkeletonLine } from "@/components/state/Skeletons";
import { mailFoldersFor, maxMailFolders, type MailFolder } from "@/lib/ia";
import { MaxLabelTools } from "@/components/app/mail/MaxLabelTools";
import { useAuth } from "@/lib/auth";
import { isMaxPlan, showProMailTools, surfaceFromSession } from "@/lib/plan-surface";
import { useLocale } from "@/lib/i18n";
import { useAccounts, useFolderCounts, useLabels, type MailAccount } from "@/lib/mail";
import { addressTone } from "@/lib/mail-identity";
import { cn } from "@/lib/utils";

const FOLDER_ICON: Record<MailFolder, ComponentType<{ className?: string }>> = {
  inbox: Inbox,
  snoozed: AlarmClock,
  assigned: UserCheck,
  waiting: Clock,
  sent: Send,
  drafts: FileText,
  archive: Archive,
  spam: ShieldAlert,
  trash: Trash2,
  starred: Star,
  allmail: Layers,
  scheduled: Clock,
  important: Tag,
  purchases: Layers,
};

/**
 * Column 1 of the mail surface: folders, labels, accounts.
 * Labels are drag targets — dropping a thread row here files it, no reload.
 */
export function MailRail({
  folder,
  label,
  account,
  onLabel,
  onAccount,
  onDropLabel,
  onCompose,
}: {
  folder: MailFolder;
  label: string | null;
  account: string | null;
  onLabel: (id: string | null) => void;
  onAccount: (id: string | null) => void;
  onDropLabel: (labelId: string, threadId: string) => void;
  onCompose?: () => void;
}) {
  const labels = useLabels();
  const accounts = useAccounts();
  const counts = useFolderCounts();
  const { t } = useLocale();
  const [dropTarget, setDropTarget] = useState<string | null>(null);
  const { session, organisation } = useAuth();
  const { billed, kind } = surfaceFromSession(session?.user, organisation?.slug);
  const proMail = showProMailTools(billed, null, kind);
  // Business Max mailbox (demo v3, approved 23 Dec 2026): main folders first, the rest behind "More". Other packages unchanged.
  const isMax = isMaxPlan(billed);
  const [moreOpen, setMoreOpen] = useState(false);
  const inMore = maxMailFolders("more").some((f) => f.id === folder);
  const maxFolders = [...maxMailFolders("main"), ...(moreOpen || inMore ? maxMailFolders("more") : [])];

  const folderRow = (f: { id: MailFolder; label: string }) => {
          const Icon = FOLDER_ICON[f.id];
          const unread = counts.data?.folders[f.id]?.unread ?? 0;
          const active = f.id === folder;
          return (
            <Link
              key={f.id}
              to="/app/mail/$folder"
              params={{ folder: f.id }}
              className={cn(
                "relative flex items-center gap-2 rounded-lg px-2.5 py-1.5 text-[13px] font-medium transition-opacity",
                active
                  ? "text-foreground"
                  : "text-muted-foreground opacity-60 hover:opacity-100",
              )}
            >
              {active && (
                <span
                  aria-hidden="true"
                  className="absolute inset-y-[18%] left-0 w-[3px] rounded-full bg-primary"
                />
              )}
              <Icon className="size-3.5 shrink-0" aria-hidden="true" />
              <span className="truncate">{t(f.label)}</span>
              {unread > 0 && (
                <span className="ml-auto tabular-nums text-[10px] font-semibold text-foreground">
                  {unread}
                </span>
              )}
            </Link>
          );
  };

  return (
    <div className="hidden w-[13rem] shrink-0 flex-col gap-ax-4 overflow-y-auto border-r border-border bg-sidebar/60 p-ax-3 lg:flex">
      {onCompose && (
        <button
          type="button"
          onClick={onCompose}
          className="mx-bloom flex items-center gap-2 rounded-xl bg-primary px-3 py-2.5 text-[13px] font-semibold text-primary-foreground transition-colors hover:bg-primary/90"
        >
          <PenLine className="size-3.5 shrink-0" aria-hidden="true" />
          {t("New email")}
        </button>
      )}
      <nav className="flex flex-col gap-0.5">
        {isMax && maxFolders.map((f) => folderRow(f))}
        {mailFoldersFor(proMail).map((f) => {
          // Every older package: exactly the plan list, as before. Business Max draws its own list above.
          return isMax ? null : folderRow(f);
        })}
        {isMax && !inMore && (
          <button
            type="button"
            onClick={() => setMoreOpen((v) => !v)}
            aria-expanded={moreOpen}
            className="ax-press flex items-center gap-2 rounded-lg px-2.5 py-1.5 text-left text-[13px] font-medium text-muted-foreground opacity-80 hover:opacity-100"
          >
            {moreOpen ? <ChevronUp className="size-3.5 shrink-0" aria-hidden="true" /> : <ChevronDown className="size-3.5 shrink-0" aria-hidden="true" />}
            {moreOpen ? t("Less") : t("More")}
          </button>
        )}
      </nav>

      <section className="flex flex-col gap-1.5">
        <h3 className="ax-eyebrow flex items-center gap-1.5 px-1">
          <Tag className="size-3" aria-hidden="true" /> {t("Labels")}
        </h3>
        {isMax && <MaxLabelTools labels={labels.data?.labels ?? []} />}
        {labels.error ? (
          labels.error.isNotImplemented || labels.error.code === "no_api_url" ? (
            <NotWired endpoint="GET /api/mail/labels" />
          ) : (
            <p className="ax-caption px-1 text-muted-foreground">{labels.error.message}</p>
          )
        ) : labels.isPending ? (
          <div className="flex flex-col gap-2 px-1 py-1">
            <SkeletonLine className="h-2.5" width="70%" />
            <SkeletonLine className="h-2.5" width="52%" />
          </div>
        ) : labels.data.labels.length === 0 ? (
          <p className="ax-caption px-1 text-muted-foreground">{t("No labels yet.")}</p>
        ) : (
          <>
            {label && (
              <button
                type="button"
                onClick={() => onLabel(null)}
                className="ax-press self-start px-1 text-[11px] font-semibold text-steel underline-offset-4 hover:underline"
              >
                {t("Clear label filter")}
              </button>
            )}
            {labels.data.labels.map((l) => (
              <button
                key={l.id}
                type="button"
                onClick={() => onLabel(l.id === label ? null : l.id)}
                onDragOver={(e) => {
                  e.preventDefault();
                  setDropTarget(l.id);
                }}
                onDragLeave={() => setDropTarget((t) => (t === l.id ? null : t))}
                onDrop={(e) => {
                  e.preventDefault();
                  setDropTarget(null);
                  const threadId = e.dataTransfer.getData("text/anexo-thread");
                  if (threadId) onDropLabel(l.id, threadId);
                }}
                className={cn(
                  "flex items-center gap-2 rounded-lg px-2.5 py-1.5 text-left text-[13px] transition-opacity",
                  l.id === label
                    ? "text-foreground"
                    : "text-muted-foreground opacity-60 hover:opacity-100",
                  dropTarget === l.id && "ring-2 ring-ring",
                )}
              >
                <span
                  aria-hidden="true"
                  className="size-2 shrink-0 rounded-full"
                  style={{ background: l.colour ?? "currentColor" }}
                />
                <span className="truncate">{l.name}</span>
                {typeof l.thread_count === "number" && (
                  <span className="ml-auto text-[10px] text-steel">{l.thread_count}</span>
                )}
              </button>
            ))}
          </>
        )}
      </section>

      <section className="flex flex-col gap-1.5">
        <h3 className="ax-eyebrow flex items-center gap-1.5 px-1">
          <AtSign className="size-3" aria-hidden="true" /> {t("Accounts")}
        </h3>
        {accounts.error ? (
          accounts.error.isNotImplemented || accounts.error.code === "no_api_url" ? (
            <NotWired endpoint="GET /api/mail/accounts" />
          ) : (
            <p className="ax-caption px-1 text-muted-foreground">{accounts.error.message}</p>
          )
        ) : accounts.isPending ? (
          <SkeletonLine className="mx-1 h-2.5" width="80%" />
        ) : accounts.data.accounts.length === 0 ? (
          <p className="ax-caption px-1 text-muted-foreground">
            {t("No address yet.")}{" "}
            <Link to="/app/domains" className="ax-focus text-primary underline-offset-2 hover:underline">
              {t("Create one in Domains & addresses.")}
            </Link>
          </p>
        ) : (
          <>
            {accounts.data.accounts.length > 1 && (
              <button
                type="button"
                onClick={() => onAccount(null)}
                className={cn(
                  "rounded-lg px-2.5 py-1.5 text-left text-[13px] transition-opacity",
                  account === null
                    ? "text-foreground"
                    : "text-muted-foreground opacity-60 hover:opacity-100",
                )}
              >
                {t("Unified inbox")}
              </button>
            )}
            <AccountGroups
              accounts={accounts.data.accounts}
              active={account}
              onPick={onAccount}
              t={t}
            />
          </>
        )}
        {/* Import mail — har plan; Rust `migration.*` (read-only old side, sealed receipt). */}
        <Link
          to="/app/import"
          className="ax-tap ax-focus mt-1 flex items-center gap-2 rounded-lg px-2.5 py-1.5 text-[13px] text-muted-foreground transition-colors hover:text-foreground"
        >
          <DownloadCloud className="size-3.5 shrink-0" aria-hidden="true" />
          {t("Import old mail")}
        </Link>
      </section>
    </div>
  );
}

/** Accounts: "Your login" (free @anexomail.com) aur "Company" alag, har ek ka apna rang. */
export function AccountGroups({
  accounts,
  active,
  onPick,
  t,
}: {
  accounts: MailAccount[];
  active: string | null;
  onPick: (id: string | null) => void;
  t: (key: string) => string;
}) {
  return (
    <>
      {(["login", "company"] as const).map((group) => {
        const list = accounts.filter(
          (a) => (addressTone(a.address)?.isLogin ?? true) === (group === "login"),
        );
        if (list.length === 0) return null;
        return (
          <div key={group} className="flex flex-col gap-0.5">
            <span className="ax-eyebrow px-1 pt-1 text-[10px] opacity-70">
              {group === "login" ? t("Your login") : t("Company")}
            </span>
            {list.map((a) => (
              <button
                key={a.id}
                type="button"
                onClick={() => onPick(a.id === active ? null : a.id)}
                className={cn(
                  "flex items-center gap-2 rounded-lg px-2.5 py-1.5 text-left text-[13px] transition-opacity",
                  a.id === active
                    ? "bg-secondary/60 text-foreground"
                    : "text-muted-foreground opacity-60 hover:opacity-100",
                )}
              >
                <span
                  aria-hidden="true"
                  className="size-2 shrink-0 rounded-full"
                  style={{ background: addressTone(a.address)?.color ?? "currentColor" }}
                />
                <span className="min-w-0 truncate" title={a.address}>
                  {a.address}
                </span>
                {a.unread ? (
                  <span className="ml-auto text-[10px] font-semibold text-foreground">
                    {a.unread}
                  </span>
                ) : null}
              </button>
            ))}
          </div>
        );
      })}
    </>
  );
}
