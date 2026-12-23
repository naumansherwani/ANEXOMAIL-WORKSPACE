/**
 * Business Max mailbox screen = approved demo v3 (his 23 Dec 2026 words: "DEMO V3 APPROVED HAI", "UI TOH DEMO WALA HOGA",
 * "PEHLE JO MAILBOX KA SYSTEM FEATURES SIRF INTACT CHAIYE HAIN").
 * The look is the demo; every mailbox function is the one that already works: the same list (swipe, long press, pull to refresh,
 * drag onto a label), the same thread view (the route outlet), the same compose, keyboard shortcuts, addresses and import.
 * Shown only on Business Max; every other package keeps its own screen.
 */
import { Link } from "@tanstack/react-router";
import {
  AlarmClock,
  Archive,
  ChevronDown,
  ChevronUp,
  Clock,
  FileText,
  HardDrive,
  Inbox,
  Layers,
  Mail,
  MailOpen,
  MailX,
  PenLine,
  Search,
  Send,
  ShieldAlert,
  ShoppingBag,
  Star,
  Tag,
  Trash2,
  UserCheck,
  X,
} from "lucide-react";
import { useEffect, useRef, useState, type ComponentType, type CSSProperties, type ReactNode } from "react";

import { AccountGroups } from "@/components/app/mail/MailRail";
import { MaxLabelTools } from "@/components/app/mail/MaxLabelTools";
import { ThreadList } from "@/components/app/mail/ThreadList";
import { MAX_MAILBOX_CSS } from "@/components/app/mail/max/max-mailbox-css";
import { MaxNudges } from "@/components/app/mail/max/MaxNudges";
import { MaxSubscriptions } from "@/components/app/mail/max/MaxSubscriptions";
import { HandoffBanner } from "@/components/app/CrossPlatformBar";
import { useSummary } from "@/lib/dashboard";
import { useLocale } from "@/lib/i18n";
import { maxMailFolders, type MailFolder } from "@/lib/ia";
import { MAX_COMPOSE_EVENT, MAX_OVER_RAIL_ATTR, overRailBox, takeMaxComposePending } from "@/lib/max-new-email-place";
import { THREAD_CATEGORIES, useLabels, type MailAccount, type ThreadCategory, type ThreadListItem } from "@/lib/mail";
import { addressTone } from "@/lib/mail-identity";
import { storageUsedWords } from "@/lib/max-dashboard-pure";
import {
  MAX_TABS,
  MAX_TILE,
  newWords,
  poolPercent,
  useMaxCounts,
  useMaxFlag,
  useMaxMarkRead,
  type MaxTab,
} from "@/lib/max-mailbox";
import { notify } from "@/lib/notify";
import { cn } from "@/lib/utils";
import type { ApiError } from "@/lib/api";

const ICON: Record<MailFolder, ComponentType<{ className?: string }>> = {
  inbox: Inbox,
  starred: Star,
  snoozed: AlarmClock,
  sent: Send,
  drafts: FileText,
  purchases: ShoppingBag,
  important: Tag,
  scheduled: Clock,
  allmail: Layers,
  assigned: UserCheck,
  waiting: Clock,
  archive: Archive,
  spam: ShieldAlert,
  trash: Trash2,
};

const STORE_KEY = "ax.max.store-card.v2"; // his 23 Dec 04:24 word: the Storage update card is shown as in demo v4 (old dismissal key retired once)

export type MaxMailboxProps = {
  folder: MailFolder;
  folderLabel: string;
  activeId: string | undefined;
  label: string | null;
  onLabel: (id: string | null) => void;
  account: string | null;
  onAccount: (id: string | null) => void;
  accounts: MailAccount[] | undefined;
  accountsPending: boolean;
  accountsError: string | null;
  category: ThreadCategory | null;
  onCategory: (c: ThreadCategory | null) => void;
  tab: MaxTab;
  onTab: (t: MaxTab) => void;
  q: string;
  onQ: (q: string) => void;
  threads: ThreadListItem[] | undefined;
  isPending: boolean;
  error: ApiError | null;
  onRetry: () => void;
  cursor: number;
  onCursor: (i: number) => void;
  lowData: boolean;
  unreadByFolder: (f: MailFolder) => number;
  liveWords: string;
  onCompose: () => void;
  onDropLabel: (labelId: string, threadId: string) => void;
  onArchive: (id: string) => void;
  onTrash: (id: string) => void;
  onSnooze: (id: string) => void;
  onStar: (id: string, starred: boolean) => void;
  /** The thread view (route outlet) when a mail is open. */
  children: ReactNode;
};

export function MaxMailbox(p: MaxMailboxProps) {
  const { t } = useLocale();
  const labels = useLabels();
  const counts = useMaxCounts(true);
  const summary = useSummary(true);
  const mark = useMaxMarkRead();
  const flag = useMaxFlag();
  const [moreOpen, setMoreOpen] = useState(false);
  const [subsOpen, setSubsOpen] = useState(false);
  const [picked, setPicked] = useState<Set<string>>(() => new Set());
  const [drop, setDrop] = useState<string | null>(null);
  const [storeCard, setStoreCard] = useState(false);

  useEffect(() => {
    try {
      setStoreCard(window.localStorage.getItem(STORE_KEY) !== "off");
    } catch {
      setStoreCard(true);
    }
  }, []);

  // A new folder starts with nothing picked.
  useEffect(() => setPicked(new Set()), [p.folder]);

  const inMore = maxMailFolders("more").some((f) => f.id === p.folder);
  const folders = [...maxMailFolders("main"), ...(moreOpen || inMore ? maxMailFolders("more") : [])];
  const used = summary.data?.storage_used_bytes;
  const usedWords = storageUsedWords(used);

  // What the header buttons act on: the ticked rows, else the mail that is open.
  const live = (p.threads ?? []).filter((x) => picked.has(x.id)).map((x) => x.id);
  const targets = live.length > 0 ? live : p.activeId ? [p.activeId] : [];
  const none = targets.length === 0;
  const each = (run: (id: string) => void) => {
    targets.forEach(run);
    setPicked(new Set());
  };
  const allImportant = !none && targets.every((id) => (p.threads ?? []).find((x) => x.id === id)?.important);

  const countFor = (f: MailFolder): number => {
    if (f === "purchases") return counts.data?.purchases ?? 0;
    if (f === "important") return counts.data?.important ?? 0;
    return p.unreadByFolder(f);
  };

  const tile = (f: MailFolder) => {
    const Icon = ICON[f];
    const [c1, c2] = MAX_TILE[f] ?? ["#5FA8FF", "#2F6FD0"];
    return (
      <span className="mxv3-tile" style={{ "--c1": c1, "--c2": c2 } as CSSProperties} aria-hidden="true">
        <Icon />
      </span>
    );
  };

  // His 08:04 word, option B: the top bar New email (and a press made on another page) opens compose here.
  const composeRef = useRef(p.onCompose);
  composeRef.current = p.onCompose;
  useEffect(() => {
    if (takeMaxComposePending()) composeRef.current();
    const open = () => composeRef.current();
    window.addEventListener(MAX_COMPOSE_EVENT, open);
    return () => window.removeEventListener(MAX_COMPOSE_EVENT, open);
  }, []);

  // His 23 Dec 09:29 word: New email stands in the top bar right over the folders column.
  const railRef = useRef<HTMLElement | null>(null);
  useEffect(() => {
    const rail = railRef.current;
    if (!rail || typeof ResizeObserver === "undefined") return;
    const place = () => {
      const btn = document.querySelector<HTMLElement>("[data-ax-max-new]");
      const bar = btn?.offsetParent as HTMLElement | null;
      if (!btn || !bar) return;
      const r = rail.getBoundingClientRect();
      const b = bar.getBoundingClientRect();
      const box = overRailBox({ left: r.left, width: r.width }, { left: b.left, width: b.width });
      if (!box || r.width === 0) {
        document.body.removeAttribute(MAX_OVER_RAIL_ATTR);
        return;
      }
      bar.style.setProperty("--ax-new-x", `${box.left}px`);
      bar.style.setProperty("--ax-new-w", `${box.width}px`);
      document.body.setAttribute(MAX_OVER_RAIL_ATTR, "");
    };
    place();
    const ro = new ResizeObserver(place);
    ro.observe(rail);
    ro.observe(document.documentElement);
    window.addEventListener("resize", place);
    return () => {
      ro.disconnect();
      window.removeEventListener("resize", place);
      document.body.removeAttribute(MAX_OVER_RAIL_ATTR);
    };
  }, []);

  return (
    <div className={cn("mxv3", p.activeId && "mxv3-open")} data-max-mailbox>
      <style dangerouslySetInnerHTML={{ __html: MAX_MAILBOX_CSS }} />

      {/* Rail */}
      <nav ref={railRef} className="mxv3-pane mxv3-rail" aria-label="Folders">
        <button type="button" className="mxv3-new" onClick={p.onCompose} aria-label={t("New email")}>
          <PenLine aria-hidden="true" />
          <span>{t("New email")}</span>
        </button>
        <div className="mxv3-cap">{t("Folders")}</div>
        {folders.map((f) => {
          const n = countFor(f.id);
          return (
            <Link
              key={f.id}
              to="/app/mail/$folder"
              params={{ folder: f.id }}
              className="mxv3-f"
              aria-current={f.id === p.folder ? "page" : undefined}
              title={t(f.label)}
            >
              {tile(f.id)}
              <span className="mxv3-l">{t(f.label)}</span>
              {n > 0 && <span className="mxv3-n">{n}</span>}
            </Link>
          );
        })}
        {!inMore && (
          <button type="button" className="mxv3-f mxv3-sub" aria-expanded={moreOpen} onClick={() => setMoreOpen((v) => !v)}>
            <span className="mxv3-ico" aria-hidden="true">
              {moreOpen ? <ChevronUp /> : <ChevronDown />}
            </span>
            <span className="mxv3-l">{moreOpen ? t("Less") : t("More")}</span>
          </button>
        )}
        <button type="button" className="mxv3-f mxv3-sub" onClick={() => setSubsOpen(true)} title={t("Manage subscriptions")}>
          <span className="mxv3-ico" aria-hidden="true">
            <MailX />
          </span>
          <span className="mxv3-l">{t("Manage subscriptions")}</span>
          {(counts.data?.subscriptions ?? 0) > 0 && <span className="mxv3-n">{counts.data?.subscriptions}</span>}
        </button>

        <div className="mxv3-cap">{t("Labels")}</div>
        <div className="mxv3-tools">
          <MaxLabelTools labels={labels.data?.labels ?? []} />
        </div>
        {labels.error && <p className="mxv3-cap">{labels.error.message}</p>}
        {p.label && (
          <button type="button" className="mxv3-f mxv3-sub mxv3-acct" onClick={() => p.onLabel(null)}>
            <span className="mxv3-l">{t("Clear label filter")}</span>
          </button>
        )}
        {(labels.data?.labels ?? []).map((l) => (
          <button
            key={l.id}
            type="button"
            className={cn("mxv3-f mxv3-sub", drop === l.id && "ring-2 ring-ring")}
            aria-current={l.id === p.label ? "true" : undefined}
            title={l.name}
            onClick={() => p.onLabel(l.id === p.label ? null : l.id)}
            onDragOver={(e) => {
              e.preventDefault();
              setDrop(l.id);
            }}
            onDragLeave={() => setDrop((d) => (d === l.id ? null : d))}
            onDrop={(e) => {
              e.preventDefault();
              setDrop(null);
              const id = e.dataTransfer.getData("text/anexo-thread");
              if (id) p.onDropLabel(l.id, id);
            }}
          >
            <span className="mxv3-lbl" style={{ "--c": l.colour ?? "#5FA8FF" } as CSSProperties} aria-hidden="true" />
            <span className="mxv3-l">{l.name}</span>
            {typeof l.thread_count === "number" && <span className="mxv3-n">{l.thread_count}</span>}
          </button>
        ))}

        <div className="mxv3-acct flex flex-col gap-1">
          <div className="mxv3-cap">{t("Accounts")}</div>
          {p.accountsError ? (
            <p className="mxv3-cap">{p.accountsError}</p>
          ) : p.accountsPending ? null : (p.accounts?.length ?? 0) === 0 ? (
            <Link to="/app/domains" className="mxv3-f mxv3-sub">
              <span className="mxv3-l">{t("Create one in Domains & addresses.")}</span>
            </Link>
          ) : (
            <>
              {(p.accounts?.length ?? 0) > 1 && (
                <button type="button" className="mxv3-f mxv3-sub" aria-current={p.account === null ? "true" : undefined} onClick={() => p.onAccount(null)}>
                  <span className="mxv3-l">{t("Unified inbox")}</span>
                </button>
              )}
              <AccountGroups accounts={p.accounts ?? []} active={p.account} onPick={p.onAccount} t={t} />
            </>
          )}
          {/* Import old mail removed: Managed Migration to Anexomail is parked, a separate product (his 23 Dec 2026 05:31 word). */}
        </div>

        <div className="mxv3-box">
          <b>Shared storage</b>
          <div className="mxv3-meter" aria-hidden="true">
            <i style={{ "--w": `${poolPercent(used)}%` } as CSSProperties} />
          </div>
          {usedWords ? `${usedWords.replace(/ used$/, "")} of 250 TB for the whole company` : "250 TB for the whole company"}
        </div>
      </nav>

      {/* List */}
      <section className="mxv3-pane mxv3-list" aria-label={p.folderLabel}>
        <nav className="mxv3-chips" aria-label="Folders">
          {[...maxMailFolders("main"), ...maxMailFolders("more")].map((f) => (
            <Link key={f.id} to="/app/mail/$folder" params={{ folder: f.id }} aria-current={f.id === p.folder ? "page" : undefined}>
              {t(f.label)}
              {countFor(f.id) > 0 ? ` ${countFor(f.id)}` : ""}
            </Link>
          ))}
          <button type="button" className="mxv3-btn sm" onClick={() => setSubsOpen(true)}>
            {t("Manage subscriptions")}
          </button>
        </nav>

        <div className="mxv3-lh">
          <h2>{t(p.folderLabel)}</h2>
          <small>{p.unreadByFolder(p.folder) > 0 ? `${p.unreadByFolder(p.folder)} unread` : ""}</small>
          <span className="mxv3-sp" />
          {/* His 23 Dec 08:14 word: on the phone the approved mobile layout of the other packages (Pro): a Compose
              button in the list header, never a floating button over the mail being read. */}
          <button type="button" className="mxv3-lcompose" onClick={p.onCompose} aria-label={t("New email")}>
            <PenLine aria-hidden="true" />
            <span>Compose</span>
          </button>
          <button type="button" className="mxv3-ib" aria-label="Archive" title="Archive" disabled={none} onClick={() => each(p.onArchive)}>
            <Archive />
          </button>
          <button type="button" className="mxv3-ib" aria-label="Delete" title="Delete" disabled={none} onClick={() => each(p.onTrash)}>
            <Trash2 />
          </button>
          <button
            type="button"
            className="mxv3-ib"
            aria-label="Mark unread"
            title="Mark unread"
            disabled={none || mark.isPending}
            onClick={() =>
              mark.mutate(
                { ids: targets, unread: true },
                {
                  onSuccess: () => {
                    notify.done("Marked as unread.");
                    setPicked(new Set());
                  },
                  onError: (e) => notify.failed("That did not work", { description: (e as Error).message }),
                },
              )
            }
          >
            <MailOpen />
          </button>
          <button type="button" className="mxv3-ib" aria-label="Snooze" title="Snooze until tomorrow" disabled={none} onClick={() => each(p.onSnooze)}>
            <AlarmClock />
          </button>
          <button
            type="button"
            className="mxv3-ib"
            aria-label={allImportant ? "Remove Important" : "Mark Important"}
            aria-pressed={allImportant}
            title={allImportant ? "Remove Important" : "Mark Important"}
            disabled={none || flag.isPending}
            onClick={() =>
              flag.mutate(
                { ids: targets, flag: "important", on: !allImportant },
                {
                  onSuccess: () => {
                    notify.done(allImportant ? "Important mark removed." : "Marked Important.");
                    setPicked(new Set());
                  },
                  onError: (e) => notify.failed("That did not work", { description: (e as Error).message }),
                },
              )
            }
          >
            <Tag />
          </button>
        </div>

        <HandoffBanner />

        <label className="mxv3-search">
          <Search aria-hidden="true" />
          <input id="mail-search" value={p.q} onChange={(e) => p.onQ(e.target.value)} placeholder="Search mail" aria-label="Search mail" />
          {p.q && (
            <button type="button" className="mxv3-ib" aria-label="Clear search" onClick={() => p.onQ("")}>
              <X />
            </button>
          )}
        </label>

        {(p.accounts?.length ?? 0) > 1 && (
          <div className="mxv3-tabs" aria-label="Addresses">
            <button type="button" aria-pressed={p.account === null} onClick={() => p.onAccount(null)}>
              All addresses
            </button>
            {(p.accounts ?? []).map((a) => (
              <button key={a.id} type="button" aria-pressed={a.id === p.account} onClick={() => p.onAccount(a.id === p.account ? null : a.id)}>
                <span aria-hidden="true" style={{ color: addressTone(a.address)?.color }}>
                  ●{" "}
                </span>
                {a.address}
              </button>
            ))}
          </div>
        )}

        <div className="mxv3-cats">
          {THREAD_CATEGORIES.map((c) => {
            const fresh = p.folder === "inbox" ? newWords(counts.data?.new[c.id]) : null;
            const on = p.category === c.id;
            return (
              <button key={c.id} type="button" aria-pressed={on} onClick={() => p.onCategory(on ? null : c.id)}>
                {c.label}
                {fresh && <em>{fresh}</em>}
              </button>
            );
          })}
        </div>

        <div className="mxv3-tabs">
          {MAX_TABS.map((x) => (
            <button key={x.id} type="button" aria-pressed={p.tab === x.id} onClick={() => p.onTab(x.id)}>
              {x.label}
            </button>
          ))}
          <span className="mxv3-sp" />
          <span className="self-center text-[11px]" style={{ color: "var(--faint)" }}>
            {p.liveWords}
          </span>
        </div>

        {storeCard && usedWords && (
          <div className="mxv3-store" data-max-store>
            <HardDrive aria-hidden="true" />
            <div>
              <b>Storage update</b>
              {usedWords.replace(/ used$/, "")} of 250 TB shared storage used by your whole company. Nothing to unlock: it is part of
              Business Max.
            </div>
            <button
              type="button"
              className="mxv3-ib"
              aria-label="Close storage update"
              onClick={() => {
                setStoreCard(false);
                try {
                  window.localStorage.setItem(STORE_KEY, "off");
                } catch {
                  /* a private window keeps it for this visit only */
                }
              }}
            >
              <X />
            </button>
          </div>
        )}

        {(p.folder === "inbox" || p.folder === "sent") && <MaxNudges />}

        <div className="mxv3-rows">
          <ThreadList
            folder={p.folder}
            threads={p.threads}
            isPending={p.isPending}
            error={p.error}
            onRetry={p.onRetry}
            activeId={p.activeId}
            cursor={p.cursor}
            onCursor={p.onCursor}
            lowData={p.lowData}
            onCompose={p.onCompose}
            filtered={Boolean(p.label || p.account || p.category || p.q || p.tab !== "all")}
            onSwipeArchive={p.onArchive}
            onSwipeSnooze={p.onSnooze}
            onLongPress={(id) => setPicked((s) => new Set(s).add(id))}
            onStar={p.onStar}
            maxPick={{ selected: picked, setSelected: setPicked }}
          />
        </div>
      </section>

      {/* Reading pane */}
      <section className="mxv3-pane mxv3-read" aria-label="Message">
        {p.activeId ? (
          <div className="h-full overflow-y-auto">{p.children}</div>
        ) : (
          <div className="mxv3-idle">
            <Mail aria-hidden="true" />
            <b>Select a message to read it here</b>
            <span>Locked mail opens only on your own device.</span>
          </div>
        )}
      </section>

      <button type="button" className="mxv3-fab" aria-label={t("New email")} onClick={p.onCompose}>
        <PenLine aria-hidden="true" />
      </button>

      {subsOpen && <MaxSubscriptions onClose={() => setSubsOpen(false)} />}
    </div>
  );
}
