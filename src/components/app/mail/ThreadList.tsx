import { Fx3D } from "@/components/fx/Fx3D";
import { Link } from "@tanstack/react-router";
import { motion } from "framer-motion";
import { Archive, Check, Clock, Lock, Mail, Paperclip, RefreshCw, Star, UserCheck } from "lucide-react";
import { useEffect, useRef, useState } from "react";

import { NotWired } from "@/components/app/dashboard/DashboardCard";
import { EmptyState } from "@/components/app/Panel";
import { ListSkeleton } from "@/components/state/Skeletons";
import { ErrorState } from "@/components/state/StateBlock";
import type { MailFolder } from "@/lib/ia";
import { measureMotion } from "@/lib/experience";
import { AddressChip } from "@/components/app/mail/AddressChip";
import { InboxWelcome } from "@/components/app/mail/InboxWelcome";
import { addressTone } from "@/lib/mail-identity";
import { useAssigneeName } from "@/lib/assignee-name";
import { relativeTime, type ThreadListItem } from "@/lib/mail";
import type { ApiError } from "@/lib/api";
import { cn } from "@/lib/utils";
import { useAuth } from "@/lib/auth";
import { isMaxPlan, surfaceFromSession } from "@/lib/plan-surface";
import { MaxListBar } from "@/components/app/mail/MaxListBar";
import { isLockedPreview } from "@/lib/max-mailbox";
import { ComposeOverlay } from "@/components/app/ComposeOverlay";
import { draftOpenProps, emptyFolderWords, type DraftRow } from "@/lib/mail-folder-words";

// ─── avatar helpers ───────────────────────────────────────────────────────────
const AVATAR_PALETTES = [
  "bg-blue-500/15 text-blue-400",
  "bg-violet-500/15 text-violet-400",
  "bg-emerald-500/15 text-emerald-400",
  "bg-amber-500/15 text-amber-400",
  "bg-rose-500/15 text-rose-400",
  "bg-sky-500/15 text-sky-400",
  "bg-orange-500/15 text-orange-400",
  "bg-teal-500/15 text-teal-400",
] as const;

function senderInitial(
  name: string | null | undefined,
  address: string | null | undefined,
): string {
  const src = (name ?? address ?? "?").trim();
  return (src[0] ?? "?").toUpperCase();
}

function avatarPalette(address: string | null | undefined): string {
  const src = address ?? "";
  let hash = 0;
  for (let i = 0; i < src.length; i++) hash = src.charCodeAt(i) + ((hash << 5) - hash);
  return AVATAR_PALETTES[Math.abs(hash) % AVATAR_PALETTES.length] ?? AVATAR_PALETTES[0];
}

// ─── date group headers ───────────────────────────────────────────────────────
function getDateGroup(iso: string): string {
  const d = new Date(iso);
  const now = new Date();
  const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const yesterdayStart = new Date(todayStart.getTime() - 86_400_000);
  const msgStart = new Date(d.getFullYear(), d.getMonth(), d.getDate());
  if (msgStart.getTime() >= todayStart.getTime()) return "Today";
  if (msgStart.getTime() >= yesterdayStart.getTime()) return "Yesterday";
  return d.toLocaleString("default", { month: "long", year: "numeric" });
}

/**
 * Column 2 — the thread rail. A thread is the unit of work, so every row
 * carries status, owner and label chips. Rows are draggable onto labels.
 */
type MaxSel = { selected: ReadonlySet<string>; toggle: (id: string) => void };

/**
 * Column 2 — the thread rail. Business Max (approved demo v3, 23 Dec 2026) adds the select menu, refresh, the more menu,
 * a box on every row and a file chip; every other package renders exactly as before.
 */
export function ThreadList(props: ThreadListProps) {
  const { session, organisation } = useAuth();
  const isMax = isMaxPlan(surfaceFromSession(session?.user, organisation?.slug).billed);
  const [own, setOwn] = useState<Set<string>>(() => new Set());
  // The demo v3 screen holds the pick itself (its header buttons act on it); elsewhere the list holds it.
  const selected = props.maxPick?.selected ?? own;
  const setSelected = props.maxPick?.setSelected ?? setOwn;
  useEffect(() => setSelected(new Set()), [props.folder, setSelected]);
  if (!isMax) return <ThreadListInner {...props} />;
  const toggle = (id: string) => {
    const n = new Set(selected);
    if (n.has(id)) n.delete(id);
    else n.add(id);
    setSelected(n);
  };
  return (
    <>
      <MaxListBar
        folder={props.folder}
        threads={props.threads ?? []}
        selected={selected}
        onSelect={(ids) => setSelected(new Set(ids))}
        onRefresh={props.onRetry}
        hideViews={Boolean(props.maxPick)}
      />
      <ThreadListInner {...props} maxSel={{ selected, toggle }} />
    </>
  );
}

type ThreadListProps = {
  folder: MailFolder;
  threads: ThreadListItem[] | undefined;
  isPending: boolean;
  error: ApiError | null;
  onRetry: () => void;
  activeId: string | undefined;
  cursor: number;
  onCursor: (index: number) => void;
  onSwipeArchive?: (threadId: string) => void;
  onSwipeSnooze?: (threadId: string) => void;
  onLongPress?: (threadId: string) => void;
  onStar?: (threadId: string, starred: boolean) => void;
  lowData?: boolean;
  onCompose?: () => void;
  filtered?: boolean;
  maxSel?: MaxSel;
  /** Business Max demo v3 screen: the pick lives with the screen. */
  maxPick?: { selected: ReadonlySet<string>; setSelected: (next: Set<string>) => void };
};

function ThreadListInner({
  folder,
  threads,
  isPending,
  error,
  onRetry,
  activeId,
  cursor,
  onCursor,
  onSwipeArchive,
  onSwipeSnooze,
  onLongPress,
  onStar,
  lowData = false,
  onCompose,
  filtered = false,
  maxSel,
}: {
  folder: MailFolder;
  threads: ThreadListItem[] | undefined;
  isPending: boolean;
  error: ApiError | null;
  onRetry: () => void;
  activeId: string | undefined;
  cursor: number;
  onCursor: (index: number) => void;
  /** Mobile: swipe left → archive. */
  onSwipeArchive?: (threadId: string) => void;
  /** Mobile: swipe right → snooze. */
  onSwipeSnooze?: (threadId: string) => void;
  /** Mobile: long press → select. */
  onLongPress?: (threadId: string) => void;
  onStar?: (threadId: string, starred: boolean) => void;
  lowData?: boolean;
  /** Opens the composer — the empty-inbox welcome offers it as a tap target (phones have no "C" key). */
  onCompose?: () => void;
  /** True when a label, account, category or search is narrowing the list: an empty result is then "nothing matches", not "no mail yet". */
  filtered?: boolean;
  /** Business Max only: the box on every row. */
  maxSel?: MaxSel;
}) {
  const [openDraft, setOpenDraft] = useState<DraftRow | null>(null);
  const assigneeName = useAssigneeName();
  const listRef = useRef<HTMLDivElement>(null);
  // Pull-to-refresh (mobile): only arms at the very top of the rail.
  const [pull, setPull] = useState(0);
  const pullStart = useRef<number | null>(null);

  useEffect(() => {
    const node = listRef.current?.querySelector<HTMLElement>(`[data-cursor="${cursor}"]`);
    node?.scrollIntoView({ block: "nearest" });
  }, [cursor]);

  // Phase 29 — Motion contract: the rail's own render cost is measured, not felt.
  useEffect(() => {
    if (isPending) return;
    const end = measureMotion(`mail.rail:${folder}`, "calm");
    end();
  }, [folder, isPending, threads]);

  // Inbox zero is an honest empty state, not a celebration popup.

  if (error) {
    if (error.status === 409 || error.code === "no_workspace") {
      return (
        <EmptyState
          icon={<Mail className="size-5" />}
          title="No organisation yet"
          body="Mail needs a workspace. Finish onboarding or ask an owner to add you — this list is empty because there is no org, not because mail is fake."
        />
      );
    }
    if (error.status === 401 || error.code === "unauthenticated") {
      return (
        <EmptyState
          icon={<Mail className="size-5" />}
          title="Sign in to read mail"
          body="Your session expired. Sign in again and this inbox will load from your workspace."
        />
      );
    }
    if (error.isNotImplemented || error.code === "no_api_url") {
      return (
        <div className="p-ax-4">
          <NotWired endpoint="GET /api/mail/threads" />
        </div>
      );
    }
    return <ErrorState body={error.message} onRetry={onRetry} />;
  }

  if (isPending) return <ListSkeleton rows={8} label="Loading threads" />;

  if (!threads || threads.length === 0) {
    if (folder === "inbox" && !filtered) {
      return <InboxWelcome onCompose={onCompose} />;
    }
    return (
      <EmptyState
        icon={
          <Fx3D
            scene="gem"
            variant="inbox"
            className="pointer-events-none h-24 w-32"
            fallback={<Mail className="size-5" />}
            label="Empty inbox"
          />
        }
        title="Nothing here"
        body={filtered ? "No thread matches this filter." : emptyFolderWords(folder)}
      />
    );
  }

  const listVariants = {
    hidden: {},
    show: { transition: { staggerChildren: 0.04, delayChildren: 0.03 } },
  };
  const rowVariants = {
    hidden: { opacity: 0 },
    show: {
      opacity: 1,
      transition: {
        duration: 0.22,
        ease: [0.25, 0.46, 0.45, 0.94] as [number, number, number, number],
      },
    },
  };

  // Pre-process: attach date group label to each thread
  const grouped = threads.map((thread, i) => ({
    thread,
    group: getDateGroup(thread.last_message_at),
    prevGroup: i > 0 ? getDateGroup(threads[i - 1]!.last_message_at) : null,
  }));

  return (
    <>
    {openDraft && <ComposeOverlay {...draftOpenProps(openDraft)} onClose={() => setOpenDraft(null)} />}
    <motion.div
      ref={listRef}
      className="divide-y divide-border"
      variants={listVariants}
      initial="hidden"
      animate="show"
      onTouchStart={(e) => {
        const scroller = e.currentTarget.parentElement;
        pullStart.current =
          (scroller?.scrollTop ?? 0) <= 0 ? (e.touches[0]?.clientY ?? null) : null;
      }}
      onTouchMove={(e) => {
        if (pullStart.current === null) return;
        const dy = (e.touches[0]?.clientY ?? 0) - pullStart.current;
        if (dy > 0) setPull(Math.min(dy, 72));
      }}
      onTouchEnd={() => {
        if (pull > 56) onRetry();
        pullStart.current = null;
        setPull(0);
      }}
      style={pull ? { transform: `translateY(${pull / 2}px)` } : undefined}
    >
      {pull > 0 && (
        <div className="flex items-center justify-center gap-1.5 py-2 text-[11px] text-muted-foreground">
          <RefreshCw className={cn("size-3", pull > 56 && "animate-spin")} aria-hidden="true" />
          {pull > 56 ? "Release to refresh" : "Pull to refresh"}
        </div>
      )}
      {grouped.map(({ thread, group, prevGroup }, index) => (
        <motion.div key={thread.id} variants={rowVariants}>
          {/* Date group header — only when group changes */}
          {group !== prevGroup && (
            <div className="sticky top-0 z-10 border-b border-border bg-background/95 px-ax-3 py-1 backdrop-blur">
              <span className="text-[10px] font-semibold uppercase tracking-widest text-muted-foreground/50">
                {group}
              </span>
            </div>
          )}
          <SwipeRow
            {...(onSwipeArchive ? { onArchive: () => onSwipeArchive(thread.id) } : {})}
            {...(onSwipeSnooze ? { onSnooze: () => onSwipeSnooze(thread.id) } : {})}
            {...(onLongPress ? { onLongPress: () => onLongPress(thread.id) } : {})}
          >
            <Link
              to="/app/mail/$folder/$threadId"
              params={{ folder, threadId: thread.id }}
              data-cursor={index}
              onClick={(e) => {
                // a saved draft opens in the writer again, never as an empty conversation page
                if ((thread as DraftRow).draft) {
                  e.preventDefault();
                  setOpenDraft(thread as DraftRow);
                }
              }}
              data-active={thread.id === activeId || cursor === index ? "true" : undefined}
              draggable
              onDragStart={(e) => {
                e.dataTransfer.setData("text/anexo-thread", thread.id);
                e.dataTransfer.effectAllowed = "copy";
              }}
              onMouseEnter={() => onCursor(index)}
              className={cn(
                "mx-row relative flex gap-3 px-ax-3 py-2.5 transition-opacity",
                thread.unread &&
                  Date.now() - new Date(thread.last_message_at).getTime() < 90_000 &&
                  "mx-arrive",
                thread.id === activeId
                  ? "bg-secondary opacity-100"
                  : cursor === index
                    ? "bg-secondary/50 opacity-100"
                    : thread.unread
                      ? "opacity-100 hover:opacity-90"
                      : "opacity-70 hover:opacity-100",
              )}
            >
              <span
                aria-hidden="true"
                className="mx-bar"
                style={{ background: addressTone(thread.account_address)?.color ?? "transparent" }}
              />
              {maxSel && (
                <button
                  type="button"
                  role="checkbox"
                  aria-checked={maxSel.selected.has(thread.id)}
                  aria-label={`Select ${thread.subject || "message"}`}
                  data-max-box
                  onClick={(e) => {
                    e.preventDefault();
                    e.stopPropagation();
                    maxSel.toggle(thread.id);
                  }}
                  className="ax-press mt-0.5 hidden size-7 shrink-0 items-center justify-center rounded-md sm:flex"
                >
                  <span
                    aria-hidden="true"
                    className={cn(
                      "flex size-4 items-center justify-center rounded border border-muted-foreground/60",
                      maxSel.selected.has(thread.id) && "border-primary bg-primary text-primary-foreground",
                    )}
                  >
                    {maxSel.selected.has(thread.id) && <Check className="size-3" />}
                  </span>
                </button>
              )}
              {/* Sender avatar — initials circle */}
              <div
                aria-hidden="true"
                className={cn(
                  "mt-0.5 flex size-7 shrink-0 select-none items-center justify-center rounded-full text-[11px] font-semibold",
                  avatarPalette(thread.from_address),
                )}
              >
                {senderInitial(thread.from_name, thread.from_address)}
              </div>

              <div className="min-w-0 flex-1">
                {/* Row 1: sender · star · attachment · count · date */}
                <div className="flex items-center gap-1.5">
                  {thread.unread && <span aria-hidden="true" className="mx-dot" />}
                  <span
                    className={cn(
                      "truncate text-[13px]",
                      thread.unread
                        ? "font-semibold text-foreground"
                        : "font-normal text-muted-foreground",
                    )}
                  >
                    {thread.from_name ?? thread.from_address}
                  </span>
                  <button
                    type="button"
                    aria-label={thread.starred ? "Unstar" : "Star"}
                    onClick={(e) => {
                      e.preventDefault();
                      e.stopPropagation();
                      onStar?.(thread.id, !thread.starred);
                    }}
                    className="ax-press shrink-0 rounded p-0.5 text-steel hover:text-foreground"
                  >
                    <Star
                      className={cn("size-3", thread.starred && "fill-foreground text-foreground")}
                    />
                  </button>
                  {thread.has_attachments && (
                    <Paperclip className="size-3 shrink-0 text-steel" aria-label="Has attachment" />
                  )}
                  {thread.message_count > 1 && (
                    <span className="shrink-0 text-[10px] text-steel">{thread.message_count}</span>
                  )}
                  <span className="ml-auto shrink-0 text-[10px] font-normal text-muted-foreground/60">
                    {relativeTime(thread.last_message_at)}
                  </span>
                </div>

                {/* Row 2: subject */}
                <p
                  className={cn(
                    "mt-0.5 truncate text-[13px]",
                    thread.unread
                      ? "font-medium text-foreground"
                      : "font-normal text-muted-foreground/80",
                  )}
                >
                  {thread.subject || "(no subject)"}
                </p>

                {/* Row 3: snippet — only on data-rich connections */}
                {thread.snippet && !lowData && (
                  <p className="ax-caption mt-0.5 truncate font-normal text-muted-foreground/55">
                    {maxSel && isLockedPreview(thread.snippet) ? "Locked mail — open it to read it on this device" : thread.snippet}
                  </p>
                )}

                {/* Row 3b: kaun sa address — is par aayi / is se gayi */}
                {thread.account_address && (
                  <div className="mt-1.5 flex min-w-0">
                    <AddressChip
                      address={thread.account_address}
                      dir={folder === "sent" ? "out" : "in"}
                    />
                  </div>
                )}

                {/* Business Max: a file chip under a mail that carries a file */}
                {maxSel && (isLockedPreview(thread.snippet) || thread.important || thread.purchase) && (
                  <div className="mt-1.5 flex flex-wrap gap-1">
                    {isLockedPreview(thread.snippet) && (
                      <span data-max-lock className="mk lock inline-flex items-center gap-1 rounded-full border px-1.5 py-0.5 text-[10px] font-medium">
                        <Lock className="size-2.5" aria-hidden="true" /> Locked
                      </span>
                    )}
                    {thread.important && <span data-max-important className="mk inline-flex rounded-full border px-1.5 py-0.5 text-[10px] font-medium">Important</span>}
                    {thread.purchase && <span data-max-purchase className="mk inline-flex rounded-full border px-1.5 py-0.5 text-[10px] font-medium">Purchase</span>}
                  </div>
                )}
                {maxSel && thread.has_attachments && (
                  <div className="mt-1.5 flex">
                    <span data-max-file className="inline-flex items-center gap-1 rounded-md border border-border bg-surface-2 px-1.5 py-0.5 text-[10px] font-medium text-muted-foreground">
                      <Paperclip className="size-2.5" aria-hidden="true" /> File attached
                    </span>
                  </div>
                )}

                {/* Row 4: assignee (shared inbox collision guard) + snoozed + labels */}
                {(thread.assignee || thread.snoozed_until || thread.labels.length > 0) && (
                  <div className="mt-1.5 flex flex-wrap items-center gap-1">
                    {thread.assignee && (
                      <span
                        className="flex items-center gap-1 rounded bg-primary/10 px-1.5 py-0.5 text-[10px] font-semibold text-primary"
                        title={`Owned by ${assigneeName(thread.assignee)} — shared inbox collision guard`}
                      >
                        <UserCheck className="size-2.5" />
                        {assigneeName(thread.assignee)}
                      </span>
                    )}
                    {thread.snoozed_until && (
                      <span className="flex items-center gap-1 rounded bg-secondary/60 px-1.5 py-0.5 text-[10px] text-muted-foreground">
                        <Clock className="size-2.5" />
                        {relativeTime(thread.snoozed_until)}
                      </span>
                    )}
                    {thread.labels.map((l) => (
                      <span
                        key={l}
                        className="rounded bg-surface-2 px-1.5 py-0.5 text-[10px] text-muted-foreground"
                      >
                        {l}
                      </span>
                    ))}
                  </div>
                )}
              </div>
            </Link>
          </SwipeRow>
        </motion.div>
      ))}
    </motion.div>
    </>
  );
}

/**
 * Phase 28 — mobile gestures on a thread row.
 * Swipe left → archive · swipe right → snooze · long press → select.
 * Pointer devices are untouched; the row still behaves like a link.
 */
function SwipeRow({
  children,
  onArchive,
  onSnooze,
  onLongPress,
}: {
  children: React.ReactNode;
  onArchive?: () => void;
  onSnooze?: () => void;
  onLongPress?: () => void;
}) {
  const [dx, setDx] = useState(0);
  const start = useRef<{ x: number; y: number } | null>(null);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const held = useRef(false);

  const stopHold = () => {
    if (timer.current) clearTimeout(timer.current);
    timer.current = null;
  };

  return (
    <div className="relative overflow-hidden">
      {dx !== 0 && (
        <div
          className={cn(
            "pointer-events-none absolute inset-y-0 flex items-center px-4 text-[11px] font-semibold text-muted-foreground",
            dx < 0 ? "right-0" : "left-0",
          )}
        >
          {dx < 0 ? (
            <span className="flex items-center gap-1.5">
              <Archive className="size-3.5" aria-hidden="true" /> Archive
            </span>
          ) : (
            <span className="flex items-center gap-1.5">
              <Clock className="size-3.5" aria-hidden="true" /> Snooze
            </span>
          )}
        </div>
      )}
      <div
        style={dx ? { transform: `translateX(${dx}px)` } : undefined}
        className="relative bg-background transition-transform"
        onTouchStart={(e) => {
          const t = e.touches[0];
          if (!t) return;
          start.current = { x: t.clientX, y: t.clientY };
          held.current = false;
          if (onLongPress) {
            timer.current = setTimeout(() => {
              held.current = true;
              onLongPress();
            }, 450);
          }
        }}
        onTouchMove={(e) => {
          const t = e.touches[0];
          if (!t || !start.current) return;
          const moveX = t.clientX - start.current.x;
          const moveY = t.clientY - start.current.y;
          if (Math.abs(moveX) > 8 || Math.abs(moveY) > 8) stopHold();
          if (Math.abs(moveX) > Math.abs(moveY)) setDx(Math.max(-120, Math.min(120, moveX)));
        }}
        onTouchEnd={(e) => {
          stopHold();
          const threshold = 72;
          if (dx <= -threshold && onArchive) {
            e.preventDefault();
            onArchive();
          } else if (dx >= threshold && onSnooze) {
            e.preventDefault();
            onSnooze();
          } else if (held.current) {
            e.preventDefault();
          }
          setDx(0);
          start.current = null;
        }}
      >
        {children}
      </div>
    </div>
  );
}
