import {
  Outlet,
  createFileRoute,
  notFound,
  useNavigate,
  useRouterState,
} from "@tanstack/react-router";
import { Mail, PenLine, Search, X } from "lucide-react";
import { useCallback, useEffect, useState, type CSSProperties } from "react";

import { ComposeOverlay } from "@/components/app/ComposeOverlay";
import { DetailPanel, EmptyState, ListPanel } from "@/components/app/Panel";
import { HScroll } from "@/components/app/HScroll";
import { MailRail } from "@/components/app/mail/MailRail";
import { ThreadList } from "@/components/app/mail/ThreadList";
import { MaxMailbox } from "@/components/app/mail/max/MaxMailbox";
import { filterMaxTab, type MaxTab } from "@/lib/max-mailbox";
import { HandoffBanner } from "@/components/app/CrossPlatformBar";
import { MAIL_FOLDERS, isMailFolder, mailFoldersFor } from "@/lib/ia";
import { useNetwork } from "@/lib/network";
import { notify } from "@/lib/notify";
import { addressTone } from "@/lib/mail-identity";
import {
  THREAD_CATEGORIES,
  useAccounts,
  useFolderCounts,
  useMailLive,
  useThreadAction,
  useThreads,
  type ThreadCategory,
} from "@/lib/mail";
import { cn } from "@/lib/utils";
import { useAuth } from "@/lib/auth";
import { isMaxPlan, showProMailTools, surfaceFromSession } from "@/lib/plan-surface";

export const Route = createFileRoute("/app/mail/$folder")({
  loader: ({ params }) => {
    if (!isMailFolder(params.folder)) throw notFound();
    return { folder: params.folder };
  },
  head: ({ loaderData }) => {
    const label = loaderData
      ? MAIL_FOLDERS.find((f) => f.id === loaderData.folder)?.label
      : undefined;
    return {
      meta: [
        { title: `${label ?? "Mail"} — ANEXOMAIL Workspace` },
        { name: "robots", content: "noindex" },
      ],
    };
  },
  component: MailFolderPage,
  notFoundComponent: UnknownFolder,
});

function UnknownFolder() {
  return (
    <EmptyState
      icon={<Mail className="size-5" />}
      title="That folder doesn't exist"
      body="Pick a folder from the list, or press Cmd+K to jump anywhere in the workspace."
    />
  );
}

function MailFolderPage() {
  const { folder } = Route.useLoaderData();
  const navigate = useNavigate();
  const pathname = useRouterState({ select: (s) => s.location.pathname });
  const activeId = pathname.split("/")[4];
  // Phase 28: on a phone the panels morph — list OR thread, never both.
  const threadOpen = Boolean(activeId);
  const net = useNetwork();
  const { session, organisation } = useAuth();
  const { billed, kind } = surfaceFromSession(session?.user, organisation?.slug);
  const proMail = showProMailTools(billed, null, kind);
  // Business Max: the approved demo v3 screen. Every other package keeps the screen below exactly as it was.
  const isMax = isMaxPlan(billed);
  const [maxTab, setMaxTab] = useState<MaxTab>("all");

  const [label, setLabel] = useState<string | null>(null);
  const [account, setAccount] = useState<string | null>(null);
  const [category, setCategory] = useState<ThreadCategory | null>(null);
  const [q, setQ] = useState("");
  const [cursor, setCursor] = useState(0);
  const [composing, setComposing] = useState(false);

  const query = useThreads({ folder, label, account, category, q });
  const threads = isMax ? filterMaxTab(query.data?.threads, maxTab) : query.data?.threads;
  const action = useThreadAction();
  const counts = useFolderCounts();
  const accounts = useAccounts();
  const activeAccount = accounts.data?.accounts.find((a) => a.id === account);
  const live = useMailLive();
  const unreadHere = counts.data?.folders[folder]?.unread ?? 0;

  const act = useCallback(
    (
      threadId: string,
      payload: Parameters<typeof action.mutate>[0]["action"],
      okMessage: string,
      endpoint: string,
    ) =>
      action.mutate(
        { threadId, action: payload },
        {
          onSuccess: () => notify.done(okMessage),
          onError: (error) =>
            notify.failed("Action failed", {
              description: error.message,
            }),
        },
      ),
    [action],
  );

  // Keyboard shortcuts — j/k move, Enter opens, e archives, s snoozes, c composes.
  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      const target = event.target as HTMLElement | null;
      if (event.metaKey || event.ctrlKey || event.altKey) return;
      if (target && /input|textarea|select/i.test(target.tagName)) return;
      if (target?.isContentEditable) return;

      const list = threads ?? [];
      const current = list[cursor];

      switch (event.key) {
        case "j":
          event.preventDefault();
          setCursor((i) => Math.min(i + 1, Math.max(list.length - 1, 0)));
          break;
        case "k":
          event.preventDefault();
          setCursor((i) => Math.max(i - 1, 0));
          break;
        case "Enter":
          if (!current) return;
          event.preventDefault();
          void navigate({
            to: "/app/mail/$folder/$threadId",
            params: { folder, threadId: current.id },
          });
          break;
        case "e":
          if (!current) return;
          event.preventDefault();
          act(
            current.id,
            { kind: "move", folder: "archive" },
            "Archived",
            "POST /api/mail/thread/:id/move",
          );
          break;
        case "s":
          if (!proMail || !current) return;
          event.preventDefault();
          act(
            current.id,
            { kind: "snooze", until: new Date(Date.now() + 86_400_000).toISOString() },
            "Snoozed until tomorrow",
            "POST /api/mail/thread/:id/snooze",
          );
          break;
        case "c":
          event.preventDefault();
          setComposing(true);
          break;
        case "/":
          event.preventDefault();
          document.getElementById("mail-search")?.focus();
          break;
        default:
          break;
      }
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [threads, cursor, folder, navigate, act, proMail]);

  const folderLabel = MAIL_FOLDERS.find((f) => f.id === folder)?.label ?? "Mail";

  if (isMax) {
    const move = (id: string, to: "archive" | "trash") =>
      act(id, { kind: "move", folder: to }, to === "archive" ? "Archived" : "Moved to Trash", "POST /api/mail/thread/:id/move");
    return (
      <>
        <MaxMailbox
          folder={folder}
          folderLabel={folderLabel}
          activeId={activeId}
          label={label}
          onLabel={setLabel}
          account={account}
          onAccount={setAccount}
          accounts={accounts.data?.accounts}
          accountsPending={accounts.isPending}
          accountsError={accounts.error?.message ?? null}
          category={category}
          onCategory={setCategory}
          tab={maxTab}
          onTab={(next) => {
            setMaxTab(next);
            setCursor(0);
          }}
          q={q}
          onQ={setQ}
          threads={threads}
          isPending={query.isPending}
          error={query.error}
          onRetry={() => void query.refetch()}
          cursor={cursor}
          onCursor={setCursor}
          lowData={net.lowData}
          unreadByFolder={(f) => counts.data?.folders[f]?.unread ?? 0}
          liveWords={live.transport === "webtransport" ? "Live" : "Updating"}
          onCompose={() => setComposing(true)}
          onDropLabel={(labelId, threadId) =>
            act(threadId, { kind: "labels", add: [labelId] }, "Filed", "POST /api/mail/thread/:id/labels")
          }
          onArchive={(id) => move(id, "archive")}
          onTrash={(id) => move(id, "trash")}
          onSnooze={(id) =>
            act(
              id,
              { kind: "snooze", until: new Date(Date.now() + 86_400_000).toISOString() },
              "Snoozed until tomorrow",
              "POST /api/mail/thread/:id/snooze",
            )
          }
          onStar={(id, starred) =>
            act(id, { kind: "star", starred }, starred ? "Starred" : "Star removed", "POST /api/mail/thread/:id/star")
          }
        >
          <Outlet />
        </MaxMailbox>
        {composing && <ComposeOverlay onClose={() => setComposing(false)} />}
      </>
    );
  }

  return (
    <>
      <MailRail
        folder={folder}
        label={label}
        account={account}
        onLabel={setLabel}
        onAccount={setAccount}
        onCompose={() => setComposing(true)}
        onDropLabel={(labelId, threadId) =>
          act(
            threadId,
            { kind: "labels", add: [labelId] },
            "Filed",
            "POST /api/mail/thread/:id/labels",
          )
        }
      />

      <ListPanel
        mobileHidden={threadOpen}
        stackBelow="lg"
        title={
          activeAccount
            ? `${folderLabel} · ${activeAccount.address}`
            : (accounts.data?.accounts.length ?? 0) > 1
              ? `${folderLabel} · All addresses`
              : folderLabel
        }
        action={
          <div className="flex items-center gap-1.5">
            {unreadHere > 0 && (
              <span className="hidden tabular-nums text-[10px] font-semibold text-muted-foreground sm:inline">
                {unreadHere} unread
              </span>
            )}
            <button
              type="button"
              onClick={() => setComposing(true)}
              className="ax-press ax-tap inline-flex items-center gap-1.5 rounded-lg border border-border bg-secondary px-2.5 py-1.5 text-xs font-semibold text-foreground transition-colors hover:bg-surface-2"
            >
              <PenLine className="size-3.5" />
              Compose
            </button>
          </div>
        }
      >
        <HandoffBanner />
        <div className="mx-head sticky top-0 z-10 flex flex-col gap-ax-2 border-b border-border bg-background/95 px-ax-3 py-ax-2 backdrop-blur">
          {accounts.data && accounts.data.accounts.length > 1 && (
            <HScroll className="flex items-center gap-1.5 overflow-x-auto pb-0.5" aria-label="Addresses">
              <button
                type="button"
                onClick={() => setAccount(null)}
                className={cn("mx-chip ax-hit shrink-0", account === null && "mx-chip-on")}
              >
                All addresses
              </button>
              {accounts.data.accounts.map((a) => {
                const tone = addressTone(a.address);
                return (
                  <button
                    key={a.id}
                    type="button"
                    onClick={() => setAccount(a.id === account ? null : a.id)}
                    className={cn("mx-chip ax-hit shrink-0", a.id === account && "mx-chip-on")}
                    style={tone ? ({ "--mx-tone": tone.color } as CSSProperties) : undefined}
                  >
                    <span aria-hidden="true" className="mx-chip-dot" />
                    <span className="max-w-[9.5rem] truncate">{a.address}</span>
                    {a.unread ? (
                      <span className="tabular-nums font-semibold text-foreground">{a.unread}</span>
                    ) : null}
                  </button>
                );
              })}
            </HScroll>
          )}
          <HScroll wrapperClassName="lg:hidden" className="flex items-center gap-1 overflow-x-auto">
            {mailFoldersFor(proMail).map((f) => {
              const unread = counts.data?.folders[f.id]?.unread ?? 0;
              return (
                <button
                  key={f.id}
                  type="button"
                  onClick={() =>
                    void navigate({ to: "/app/mail/$folder", params: { folder: f.id } })
                  }
                  className={cn(
                    "ax-hit shrink-0 rounded-full px-2.5 py-1 text-[11px] font-semibold transition-colors",
                    f.id === folder
                      ? "bg-secondary text-foreground"
                      : "text-muted-foreground hover:text-foreground",
                  )}
                >
                  {f.label}
                  {unread > 0 ? ` ${unread}` : ""}
                </button>
              );
            })}
          </HScroll>
          <div className="flex min-h-11 items-center gap-2.5 rounded-[14px] border border-border bg-card px-3 transition-shadow focus-within:border-primary/70 focus-within:ring-2 focus-within:ring-primary/40">
            <Search className="size-[18px] shrink-0 text-primary" aria-hidden="true" />
            <input
              id="mail-search"
              value={q}
              onChange={(e) => setQ(e.target.value)}
              placeholder="Search mail  ( / )"
              aria-label="Search mail" className="min-h-11 min-w-0 flex-1 bg-transparent text-sm outline-none placeholder:text-muted-foreground"
            />
            {q && (
              <button type="button" aria-label="Clear search" onClick={() => setQ("")}>
                <X className="size-3.5 text-steel" />
              </button>
            )}
          </div>

          <HScroll className="flex items-center gap-1 overflow-x-auto">
            <button
              type="button"
              onClick={() => setCategory(null)}
              className={cn(
                "ax-hit shrink-0 rounded-full px-2.5 py-1 text-[11px] font-semibold transition-colors",
                category === null
                  ? "bg-secondary text-foreground"
                  : "text-muted-foreground hover:text-foreground",
              )}
            >
              All
            </button>
            {THREAD_CATEGORIES.map((c) => (
              <button
                key={c.id}
                type="button"
                onClick={() => setCategory(c.id === category ? null : c.id)}
                className={cn(
                  "ax-hit shrink-0 rounded-full px-2.5 py-1 text-[11px] font-semibold transition-colors",
                  category === c.id
                    ? "bg-secondary text-foreground"
                    : "text-muted-foreground hover:text-foreground",
                )}
              >
                {c.label}
              </button>
            ))}
            <span className="ml-auto hidden shrink-0 pl-2 text-[10px] text-steel sm:block">
              {live.transport === "webtransport" ? "Live" : "Updating"} · j/k · ↵
            </span>
          </HScroll>
        </div>

        <ThreadList
          folder={folder}
          threads={threads}
          isPending={query.isPending}
          error={query.error}
          onRetry={() => void query.refetch()}
          activeId={activeId}
          cursor={cursor}
          onCursor={setCursor}
          lowData={net.lowData}
          onCompose={() => setComposing(true)}
          filtered={Boolean(label || account || category || q)}
          onSwipeArchive={(id) =>
            act(
              id,
              { kind: "move", folder: "archive" },
              "Archived",
              "POST /api/mail/thread/:id/move",
            )
          }
          onSwipeSnooze={
            proMail
              ? (id) =>
                  act(
                    id,
                    { kind: "snooze", until: new Date(Date.now() + 86_400_000).toISOString() },
                    "Snoozed until tomorrow",
                    "POST /api/mail/thread/:id/snooze",
                  )
              : undefined
          }
          onLongPress={(id) => {
            const index = (threads ?? []).findIndex((t) => t.id === id);
            if (index >= 0) setCursor(index);
          }}
          onStar={(id, starred) =>
            act(
              id,
              { kind: "star", starred },
              starred ? "Starred" : "Star removed",
              "POST /api/mail/thread/:id/star",
            )
          }
        />
      </ListPanel>

      <DetailPanel mobileVisible={threadOpen} stackBelow="lg">
        {activeId ? (
          <Outlet />
        ) : (
          <div className="mx-aurora flex h-full flex-col items-center justify-center gap-2 px-6 text-center">
            <Mail className="size-6 text-primary/70" aria-hidden="true" />
            <p className="select-none text-[13px] text-muted-foreground">
              Select a message to read it here
            </p>
            <p className="select-none text-[11px] text-muted-foreground/60">
              j / k to move · Enter to open · c to compose
            </p>
          </div>
        )}
      </DetailPanel>

      {composing && <ComposeOverlay onClose={() => setComposing(false)} />}
    </>
  );
}
