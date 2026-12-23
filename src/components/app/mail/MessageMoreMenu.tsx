import { useNavigate, useParams } from "@tanstack/react-router";
import { Download, FileCode2, Forward, MailX, MoreVertical, Printer, Reply, ReplyAll, Search, ShieldAlert, Trash2, Undo2 } from "lucide-react";
import { useState } from "react";

import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";
import { useAuth } from "@/lib/auth";
import { useThreadAction, type MailMessage } from "@/lib/mail";
import { useMaxMarkRead } from "@/lib/max-mailbox";
import {
  MAIL_REPLY_EVENT,
  canMarkUnread,
  emlFilename,
  messageSource,
  type ReplyMode,
  type ReplyRequest,
} from "@/lib/message-menu-pure";
import { notify } from "@/lib/notify";
import { surfaceFromSession } from "@/lib/plan-surface";

/** Put text into the mailbox search box (the same box the person types into) so the list shows it at once. */
function fillMailSearch(text: string): boolean {
  const el = document.getElementById("mail-search") as HTMLInputElement | null;
  if (!el) return false;
  const set = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value")?.set;
  set?.call(el, text);
  el.dispatchEvent(new Event("input", { bubbles: true }));
  el.focus();
  return true;
}

/**
 * His 23 Dec 2026 07:52 / 08:04 words: the Gmail three-dot menu on every message, every package, each item real.
 * Reply / Reply all / Forward open the composer under the conversation for THIS message; Delete, Report spam and
 * Report phishing move the conversation through the existing mail doors; Print prints only this message;
 * Message source and Download message use the message as the workspace keeps it.
 */
export function MessageMoreMenu({ message, threadId, threadSubject }: { message: MailMessage; threadId: string; threadSubject: string }) {
  const { session, organisation } = useAuth();
  const { billed } = surfaceFromSession(session?.user, organisation?.slug);
  const act = useThreadAction();
  const markRead = useMaxMarkRead();
  const navigate = useNavigate();
  const params = useParams({ strict: false }) as { folder?: string };
  const [source, setSource] = useState(false);

  const reply = (mode: ReplyMode) =>
    window.dispatchEvent(new CustomEvent<ReplyRequest>(MAIL_REPLY_EVENT, { detail: { mode, messageId: message.id } }));

  const move = (folder: "trash" | "spam", done: string) =>
    act.mutate(
      { threadId, action: { kind: "move", folder } },
      {
        onSuccess: () => {
          notify.done(done);
          void navigate({ to: "/app/mail/$folder", params: { folder: params.folder ?? "inbox" } });
        },
        onError: (e) => notify.failed("That did not work", { description: e.message }),
      },
    );

  const print = () => {
    const card = document.querySelector(`[data-ax-msg-id="${CSS.escape(message.id)}"]`);
    card?.setAttribute("data-ax-printing", "1");
    document.body.setAttribute("data-ax-print-msg", "1");
    const clear = () => {
      document.body.removeAttribute("data-ax-print-msg");
      card?.removeAttribute("data-ax-printing");
      window.removeEventListener("afterprint", clear);
    };
    window.addEventListener("afterprint", clear);
    window.print();
  };

  const download = () => {
    const blob = new Blob([messageSource(message, threadSubject)], { type: "message/rfc822" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = emlFilename(message.subject ?? threadSubject, message.sent_at);
    document.body.appendChild(a);
    a.click();
    a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 4000);
  };

  const findLikeThis = () => {
    // the search matches the sender address itself (main.rs mail_q_safe keeps letters, digits, @ . - _)
    const q = message.from_address;
    if (!fillMailSearch(q)) {
      void navigate({ to: "/app/mail/$folder", params: { folder: params.folder ?? "inbox" } });
      setTimeout(() => fillMailSearch(q), 400);
    }
  };

  const text = messageSource(message, threadSubject);

  return (
    <>
      <DropdownMenu>
        <DropdownMenuTrigger
          data-ax-msg-menu=""
          aria-label="More options for this message"
          title="More"
          className="ax-focus ax-press grid size-8 shrink-0 place-items-center rounded-lg text-muted-foreground hover:bg-muted hover:text-foreground"
        >
          <MoreVertical className="size-4" aria-hidden="true" />
        </DropdownMenuTrigger>
        <DropdownMenuContent align="end" className="w-60">
          <DropdownMenuItem onSelect={() => reply("reply")}>
            <Reply className="size-4" aria-hidden="true" /> Reply
          </DropdownMenuItem>
          <DropdownMenuItem onSelect={() => reply("all")}>
            <ReplyAll className="size-4" aria-hidden="true" /> Reply all
          </DropdownMenuItem>
          <DropdownMenuItem onSelect={() => reply("forward")}>
            <Forward className="size-4" aria-hidden="true" /> Forward
          </DropdownMenuItem>
          <DropdownMenuSeparator />
          <DropdownMenuItem onSelect={() => move("trash", "Conversation moved to Trash.")}>
            <Trash2 className="size-4" aria-hidden="true" /> Delete conversation
          </DropdownMenuItem>
          {canMarkUnread(billed) ? (
            <DropdownMenuItem
              onSelect={() =>
                markRead.mutate(
                  { ids: [threadId], unread: true },
                  {
                    onSuccess: () => {
                      notify.done("Marked unread.");
                      void navigate({ to: "/app/mail/$folder", params: { folder: params.folder ?? "inbox" } });
                    },
                    onError: (e) => notify.failed("That did not work", { description: (e as Error).message }),
                  },
                )
              }
            >
              <Undo2 className="size-4" aria-hidden="true" /> Mark unread from here
            </DropdownMenuItem>
          ) : null}
          <DropdownMenuItem onSelect={() => move("spam", "Reported as spam and moved to Spam.")}>
            <MailX className="size-4" aria-hidden="true" /> Report spam
          </DropdownMenuItem>
          <DropdownMenuItem onSelect={() => move("spam", "Reported as phishing and moved to Spam.")}>
            <ShieldAlert className="size-4" aria-hidden="true" /> Report phishing
          </DropdownMenuItem>
          <DropdownMenuItem onSelect={findLikeThis}>
            <Search className="size-4" aria-hidden="true" /> Find mail from this sender
          </DropdownMenuItem>
          <DropdownMenuSeparator />
          <DropdownMenuItem onSelect={print}>
            <Printer className="size-4" aria-hidden="true" /> Print
          </DropdownMenuItem>
          <DropdownMenuItem onSelect={() => setSource(true)}>
            <FileCode2 className="size-4" aria-hidden="true" /> Message source
          </DropdownMenuItem>
          <DropdownMenuItem onSelect={download}>
            <Download className="size-4" aria-hidden="true" /> Download message
          </DropdownMenuItem>
        </DropdownMenuContent>
      </DropdownMenu>

      <Dialog open={source} onOpenChange={setSource}>
        <DialogContent className="max-w-3xl">
          <DialogHeader>
            <DialogTitle>Message source</DialogTitle>
            <DialogDescription>The headers and parts of this message as your workspace keeps them.</DialogDescription>
          </DialogHeader>
          <pre data-ax-msg-source="" className="max-h-[60vh] overflow-auto whitespace-pre-wrap break-all rounded-lg border border-border bg-muted/40 p-3 text-[12px] leading-relaxed">
            {text}
          </pre>
          <div className="flex flex-wrap justify-end gap-2">
            <button
              type="button"
              className="ax-focus ax-press min-h-10 rounded-lg border border-border px-3 text-sm"
              onClick={() =>
                navigator.clipboard.writeText(text).then(
                  () => notify.done("Copied."),
                  () => notify.failed("Could not copy"),
                )
              }
            >
              Copy
            </button>
            <button type="button" className="ax-focus ax-press min-h-10 rounded-lg bg-primary px-3 text-sm text-primary-foreground" onClick={download}>
              Download message
            </button>
          </div>
        </DialogContent>
      </Dialog>
    </>
  );
}
