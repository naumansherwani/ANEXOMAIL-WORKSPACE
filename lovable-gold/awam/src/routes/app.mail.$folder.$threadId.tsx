import { Link, createFileRoute, useNavigate } from "@tanstack/react-router";
import { motion } from "framer-motion";
import { type MouseEvent, useEffect, useRef, useState } from "react";
import { ArrowLeft, ChevronsUpDown, MailOpen, MoreHorizontal, Paperclip, X } from "lucide-react";

import { NotWired } from "@/components/app/dashboard/DashboardCard";
import { EmptyState } from "@/components/app/Panel";
import { InlineReply } from "@/components/app/mail/InlineReply";
import { QuoteInChat } from "@/components/app/mail/QuoteInChat";
import { SafeMailBody } from "@/components/app/mail/SafeMailBody";
import { LockedMailBody } from "@/components/app/mail/LockedMailBody";
import { MailSecurityBadges } from "@/components/app/mail/MailSecurityBadges";
import { MessageMoreMenu } from "@/components/app/mail/MessageMoreMenu";
import { isLockedBody } from "@/lib/mail-device-key";
import { ThreadHeaderActions } from "@/components/app/mail/ThreadHeaderActions";
import { ThreadInsights } from "@/components/app/mail/ThreadInsights";
import { ThreadNote } from "@/components/app/mail/ThreadNote";
import { ThreadSkeleton } from "@/components/state/Skeletons";
import { ErrorState } from "@/components/state/StateBlock";
import { measureMotion } from "@/lib/experience";
import { useAssigneeName } from "@/lib/assignee-name";
import { type MailThread, formatBytes, useThread } from "@/lib/mail";
import { useCancelScheduled } from "@/lib/compose";
import { AttachmentChip } from "@/components/app/files/AttachmentChip";
import { notify } from "@/lib/notify";
import { ZoomButtons } from "@/components/app/ZoomButtons";
import { collapsedPreview, conversationRows, splitQuotedText } from "@/lib/mail-read-pure";
import { READ_ZOOM, useStoredStep } from "@/lib/zoom-prefs";

export const Route = createFileRoute("/app/mail/$folder/$threadId")({
  head: () => ({
    meta: [{ title: "Thread — ANEXOMAIL Workspace" }, { name: "robots", content: "noindex" }],
  }),
  component: ThreadPage,
});

function ThreadPage() {
  const { folder, threadId } = Route.useParams();
  const query = useThread(threadId);
  const assigneeName = useAssigneeName();
  const navigate = useNavigate();
  const readZoom = useStoredStep(READ_ZOOM);

  // Esc = thread band karke list par wapas (Gmail/Zoho jaisa). Text likhte waqt (input/textarea/editor) Esc ko nahi chhedte.
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key !== "Escape" || e.defaultPrevented) return;
      const el = e.target as HTMLElement | null;
      if (el && (el.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(el.tagName))) return;
      if (
        document.querySelector(
          '[role="dialog"][data-state="open"], [role="alertdialog"][data-state="open"]',
        )
      )
        return;
      void navigate({ to: "/app/mail/$folder", params: { folder } });
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [folder, navigate]);

  // Phase 29 — Motion contract: opening a thread must land inside the calm budget.
  useEffect(() => {
    if (query.isPending) return;
    const end = measureMotion("mail.thread:open", "calm");
    end();
  }, [threadId, query.isPending]);

  if (query.error) {
    if (query.error.isNotImplemented || query.error.code === "no_api_url") {
      return (
        <div className="p-ax-6">
          <NotWired endpoint="GET /api/mail/thread/:id" />
        </div>
      );
    }
    return (
      <ErrorState
        title="Thread didn't load"
        body={query.error.message}
        onRetry={() => void query.refetch()}
      />
    );
  }

  if (query.isPending) return <ThreadSkeleton />;

  const thread = query.data;
  if (!thread) {
    return (
      <EmptyState
        icon={<MailOpen className="size-5" />}
        title="This thread isn't available"
        body="It may have been moved, deleted or it belongs to another workspace."
      />
    );
  }

  return (
    <motion.div
      className="flex min-h-full flex-col"
      initial={{ opacity: 0, x: 12 }}
      animate={{ opacity: 1, x: 0 }}
      transition={{ duration: 0.18, ease: [0.25, 0.46, 0.45, 0.94] }}
    >
      <div className="sticky top-0 z-10 flex min-h-14 shrink-0 flex-wrap items-center gap-x-ax-3 gap-y-2 border-b border-border bg-background/95 px-5 py-2 backdrop-blur">
        {/* Phase 28 — 1-panel morph: back to the list on a phone. */}
        <Link
          to="/app/mail/$folder"
          params={{ folder }}
          aria-label="Back to list"
          className="ax-press ax-tap -ml-2 grid shrink-0 place-items-center rounded-lg p-2 text-muted-foreground lg:hidden"
        >
          <ArrowLeft className="size-4" aria-hidden="true" />
        </Link>
        <div className="min-w-0 flex-1">
          <h2 className="truncate text-sm font-bold tracking-tight text-foreground">
            {thread.subject || "(no subject)"}
          </h2>
          {thread.account_address && (
            <p className="truncate text-[11px] text-muted-foreground">
              {thread.account_address}
              {thread.assignee ? ` · ${assigneeName(thread.assignee)}` : ""}
            </p>
          )}
        </div>
        {/* Padhne ka zoom: sirf mail ki body ke liye (lambi cheez padhne mein kaam aata hai) */}
        <ZoomButtons
          label="Reading size"
          value={`${readZoom.value}%`}
          canOut={readZoom.canOut}
          canIn={readZoom.canIn}
          onStep={readZoom.step}
          onReset={readZoom.reset}
          className="shrink-0"
        />
        {/* Phone par actions apni line mein (subject kat-ta nahi), desktop par dayein. */}
        {/* Pane tang ho (laptop) to buttons katte nahi: they wrap to a second line (his 23 Dec 2026 07:36 word). */}
        <div className="order-last flex w-full items-center gap-1 md:order-none md:ml-auto md:w-auto md:min-w-0 md:max-w-full">
          {/* His 23 Dec 2026 07:36 words: no sideways strip with arrows over the words; the actions wrap (Outlook way). */}
          <div data-ax-actions="" className="flex min-w-0 flex-1 flex-wrap items-center gap-1">
            <ThreadHeaderActions
              threadId={thread.id}
              status={thread.status}
              snoozedUntil={thread.snoozed_until ?? null}
              assignee={thread.assignee ?? null}
              {...(thread.subject ? { subject: thread.subject } : {})}
              participants={thread.messages
                .map((m) => m.from_address)
                .filter((a): a is string => Boolean(a))
                .filter((a, i, arr) => arr.indexOf(a) === i)}
            />
          </div>
          {/* Desktop/tablet par band karne ka button (phone par upar wala ← hai). Esc bhi yahi karta hai. */}
          <Link
            to="/app/mail/$folder"
            params={{ folder }}
            aria-label="Close message"
            title="Close (Esc)"
            className="ax-press ax-tap ax-focus hidden size-9 shrink-0 place-items-center rounded-lg text-muted-foreground transition-colors hover:bg-muted hover:text-foreground lg:grid"
          >
            <X className="size-4" aria-hidden="true" />
          </Link>
        </div>
      </div>

      <div className="flex flex-col gap-ax-4 p-ax-5">
        <ThreadInsights threadId={thread.id} />
        {/* THREAD LAW (his 23 Dec 2026 07:06 + 07:13 words): Gmail conversation view, every package. */}
        <Conversation messages={thread.messages} threadId={thread.id} subject={thread.subject} />

        <ThreadNote threadId={thread.id} />

        {/* Locked: reply is inline, the thread never leaves the panel. */}
        <InlineReply thread={thread} />
      </div>
    </motion.div>
  );
}

// ─── avatar helpers (mirrored from ThreadList) ────────────────────────────────
const MSG_PALETTES = [
  "bg-blue-500/15 text-blue-400",
  "bg-violet-500/15 text-violet-400",
  "bg-emerald-500/15 text-emerald-400",
  "bg-amber-500/15 text-amber-400",
  "bg-rose-500/15 text-rose-400",
  "bg-sky-500/15 text-sky-400",
  "bg-orange-500/15 text-orange-400",
  "bg-teal-500/15 text-teal-400",
] as const;

function msgAvatarPalette(address: string | null | undefined): string {
  const src = address ?? "";
  let hash = 0;
  for (let i = 0; i < src.length; i++) hash = src.charCodeAt(i) + ((hash << 5) - hash);
  return MSG_PALETTES[Math.abs(hash) % MSG_PALETTES.length] ?? MSG_PALETTES[0];
}

/** Gmail jaisa waqt: "Oct 20, 6:57 AM (1 hour ago)" — poora waqt hover par. */
function mailWhen(iso: string): string {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return "";
  const now = Date.now();
  const sameYear = d.getFullYear() === new Date(now).getFullYear();
  const abs = d.toLocaleString(undefined, {
    month: "short",
    day: "numeric",
    ...(sameYear ? {} : { year: "numeric" }),
    hour: "numeric",
    minute: "2-digit",
  });
  const mins = Math.round((now - d.getTime()) / 60000);
  const rel =
    mins < 1
      ? "just now"
      : mins < 60
        ? `${mins} min ago`
        : mins < 1440
          ? `${Math.round(mins / 60)} hour${Math.round(mins / 60) === 1 ? "" : "s"} ago`
          : mins < 10080
            ? `${Math.round(mins / 1440)} day${Math.round(mins / 1440) === 1 ? "" : "s"} ago`
            : "";
  return rel ? `${abs} (${rel})` : abs;
}

function msgInitial(name: string | null | undefined, addr: string | null | undefined): string {
  return ((name ?? addr ?? "?").trim()[0] ?? "?").toUpperCase();
}

/** Gmail conversation view: the newest mail open, the earlier ones one line each, a long middle folded, Expand all. */
function Conversation({ messages, threadId, subject }: { messages: MailThread["messages"]; threadId: string; subject: string }) {
  const [opened, setOpened] = useState<ReadonlySet<number>>(() => new Set());
  const [all, setAll] = useState(false);
  const toggle = (i: number) =>
    setOpened((prev) => {
      const next = new Set(prev);
      if (next.has(i)) next.delete(i);
      else next.add(i);
      return next;
    });
  const rows = conversationRows(messages.length, opened, all);
  return (
    <section className="flex flex-col" data-ax-conversation="1" aria-label="Conversation">
      {messages.length > 1 ? (
        <div className="mb-1 flex items-center justify-between gap-2 text-[11px] text-muted-foreground">
          <span>
            {messages.length} messages in this conversation
          </span>
          <button
            type="button"
            onClick={() => {
              setAll((v) => !v);
              setOpened(new Set());
            }}
            className="ax-focus ax-press inline-flex items-center gap-1 rounded-md px-2 py-1 font-medium hover:bg-muted hover:text-foreground"
          >
            <ChevronsUpDown className="size-3.5" aria-hidden="true" />
            {all ? "Collapse all" : "Expand all"}
          </button>
        </div>
      ) : null}
      {rows.map((row) => {
        if (row.kind === "older") {
          return (
            <button
              key={`older-${row.from}`}
              type="button"
              data-ax-older="1"
              onClick={() => setAll(true)}
              className="ax-focus my-1 flex items-center gap-3 border-y border-border/60 px-1 py-2 text-left text-[12px] font-semibold text-primary hover:bg-muted/40"
            >
              <span className="grid size-7 place-items-center rounded-full border border-border text-[11px]">{row.count}</span>
              {row.count} older messages
            </button>
          );
        }
        const message = messages[row.index]!;
        if (row.kind === "line") {
          return (
            <button
              key={message.id}
              type="button"
              data-ax-msg-line="1"
              onClick={() => toggle(row.index)}
              className="ax-focus group flex w-full items-center gap-3 border-b border-border/60 px-1 py-2.5 text-left hover:bg-muted/30"
            >
              <span
                aria-hidden="true"
                className={`flex size-7 shrink-0 items-center justify-center rounded-full text-[11px] font-semibold ${msgAvatarPalette(message.from_address)}`}
              >
                {msgInitial(message.from_name, message.from_address)}
              </span>
              <span className="w-40 shrink-0 truncate text-[13px] font-semibold text-foreground">
                {message.from_name ?? message.from_address}
              </span>
              <span className="min-w-0 flex-1 truncate text-[12.5px] text-muted-foreground">
                {collapsedPreview(message.body_text, message.body_html)}
              </span>
              <span className="shrink-0 text-[11px] text-muted-foreground/70">{mailWhen(message.sent_at).split(" (")[0]}</span>
            </button>
          );
        }
        const canClose = !all && row.index !== messages.length - 1;
        return (
          <MailMessage
            key={message.id}
            message={message}
            threadId={threadId}
            threadSubject={subject}
            {...(canClose ? { onCollapse: () => toggle(row.index) } : {})}
          />
        );
      })}
    </section>
  );
}

/** Plain text with Gmail "Show trimmed content": the quoted earlier mail stays behind three dots until pressed. */
function TrimmedText({ text }: { text: string | null }) {
  const [show, setShow] = useState(false);
  const { main, quoted } = splitQuotedText(text);
  return (
    <div className="mt-ax-3">
      <p className="whitespace-pre-wrap text-[13.5px] leading-relaxed text-foreground">{main}</p>
      {quoted ? (
        <>
          <button
            type="button"
            onClick={() => setShow((v) => !v)}
            aria-expanded={show}
            title={show ? "Hide trimmed content" : "Show trimmed content"}
            className="ax-focus ax-press mt-2 inline-grid h-6 w-9 place-items-center rounded-md bg-muted/60 text-muted-foreground hover:bg-muted hover:text-foreground"
          >
            <MoreHorizontal className="size-4" aria-hidden="true" />
            <span className="sr-only">{show ? "Hide trimmed content" : "Show trimmed content"}</span>
          </button>
          {show ? (
            <p className="mt-2 whitespace-pre-wrap border-l-2 border-border pl-3 text-[12.5px] leading-relaxed text-muted-foreground">
              {quoted}
            </p>
          ) : null}
        </>
      ) : null}
    </div>
  );
}

/** Ek mail message — body + Phase 29 "Quote in chat" (selected text par). */
function MailMessage({
  message,
  threadId,
  threadSubject,
  onCollapse,
}: {
  message: MailThread["messages"][number];
  threadId: string;
  threadSubject: string;
  /** Gmail: click the header of an open earlier mail to fold it back into one line. */
  onCollapse?: () => void;
}) {
  const bodyRef = useRef<HTMLDivElement | null>(null);
  const cancel = useCancelScheduled();
  // Lambi schedule ki hui mail (abhi nikli nahi) ko roka ja sake: pehle sirf 30s ke Undo toast se hota tha.
  const pending = Boolean(message.scheduled_at && new Date(message.scheduled_at).getTime() > Date.now());
  return (
    <article className="ax-plane rounded-2xl p-ax-5" data-ax-msg="1" data-ax-msg-id={message.id}>
      <header
        className={`flex items-start gap-3${onCollapse ? " cursor-pointer" : ""}`}
        {...(onCollapse ? { onClick: (e: MouseEvent) => { if (!(e.target as HTMLElement).closest("button,a")) onCollapse(); }, title: "Collapse this message" } : {})}
      >
        {/* Sender avatar */}
        <div
          aria-hidden="true"
          className={`flex size-8 shrink-0 select-none items-center justify-center rounded-full text-[12px] font-semibold ${msgAvatarPalette(message.from_address)}`}
        >
          {msgInitial(message.from_name, message.from_address)}
        </div>
        <div className="flex min-w-0 flex-1 flex-wrap items-baseline gap-x-2 gap-y-0.5">
          <span className="text-[13px] font-semibold text-foreground">
            {message.from_name ?? message.from_address}
          </span>
          <span className="text-[11px] text-muted-foreground">{message.from_address}</span>
          <span className="ml-auto text-[11px] text-muted-foreground/60">
            {message.scheduled_at
              ? `Scheduled · ${new Date(message.scheduled_at).toLocaleString()}`
              : mailWhen(message.sent_at)}
          </span>
          {pending ? (
            <button
              type="button"
              disabled={cancel.isPending}
              className="ax-focus ax-press rounded-lg border border-border px-2 py-0.5 text-[11px] font-semibold text-foreground"
              onClick={() =>
                cancel.mutate(
                  { id: message.id },
                  {
                    onSuccess: () => notify.done("Not sent", "Your scheduled message was stopped before it left."),
                    onError: (e: { status?: number; message?: string }) =>
                      notify.failed(e?.status === 409 ? "Already sent" : "Could not cancel", {
                        description: e?.status === 409 ? "It left your workspace before you cancelled." : e?.message,
                      }),
                  },
                )
              }
            >
              Cancel send
            </button>
          ) : null}
        </div>
        <MessageMoreMenu message={message} threadId={threadId} threadSubject={threadSubject} />
      </header>
      {message.to.length > 0 && (
        <p className="ml-11 mt-1 text-[11px] text-muted-foreground/70">
          To {message.to.join(", ")}
          {message.cc.length ? ` · Cc ${message.cc.join(", ")}` : ""}
        </p>
      )}

      <MailSecurityBadges message={message} />
      <div ref={bodyRef}>
        {isLockedBody(message.body_text) ? (
          // AW-PQC N2: a locked mail is opened only here, on this device (demo v3 words)
          <LockedMailBody body={message.body_text ?? ""} addresses={[...message.to, ...message.cc, message.from_address]} />
        ) : message.body_html ? (
          // Bahar ki HTML kabhi app ke page mein seedha nahi: band dabba (koi script nahi, tracking images default band).
          <SafeMailBody html={message.body_html} />
        ) : (
          <TrimmedText text={message.body_text} />
        )}
      </div>

      {/* Phase 29: selected text -> real chat message + sealed quote. */}
      <div className="mt-ax-2">
        <QuoteInChat threadId={threadId} mailMessageId={message.id} containerRef={bodyRef} />
      </div>

      {message.attachments.length > 0 && (
        <ul className="mt-ax-3 flex flex-wrap gap-2">
          {message.attachments.map((file) => (
            <li key={file.id}>
              {/* G38: sirf woh file download hoti hai jis ke asli bytes server par hain (bheji hui mail / staged). Baqi par jhootha link nahi. */}
              {file.stored || (message.direction === "out" && file.stored !== false) ? (
                <AttachmentChip id={file.id} filename={file.filename} sizeBytes={file.size_bytes} />
              ) : file.blocked ? (
                <span
                  data-testid="attachment-blocked"
                  className="flex items-center gap-1.5 rounded-lg border border-destructive/40 px-2 py-1 text-[11px] text-destructive"
                  title="Our virus scanner flagged this file, so it was not kept."
                >
                  <Paperclip className="size-3" />
                  <span className="max-w-[40vw] truncate sm:max-w-xs line-through">
                    {file.filename}
                  </span>
                  <span>Removed: looks malicious</span>
                </span>
              ) : (
                <span
                  data-testid="attachment-pending"
                  className="flex items-center gap-1.5 rounded-lg border border-border px-2 py-1 text-[11px] text-muted-foreground"
                  title="Not available to download yet. Incoming files are scanned and saved within a minute; very large files may not be kept."
                >
                  <Paperclip className="size-3" />
                  <span className="max-w-[40vw] truncate sm:max-w-xs">{file.filename}</span>
                  <span className="text-steel">{formatBytes(file.size_bytes)}</span>
                </span>
              )}
            </li>
          ))}
        </ul>
      )}
    </article>
  );
}
