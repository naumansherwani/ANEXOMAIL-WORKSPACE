/**
 * Business Max mailbox, approved demo v3 (23 Dec 2026): the bar above the list.
 * Select menu (All, None, Read, Unread, Starred, Unstarred), "N selected", Refresh, and the more menu (Mark all as read,
 * Mark as read, Mark as unread). On a phone it also carries the three Max views, because the rail is hidden there.
 * Shown only on Business Max; nothing here exists for another package.
 */
import { Link } from "@tanstack/react-router";
import { Check, ChevronDown, Minus, MoreVertical, RefreshCw } from "lucide-react";
import { useEffect, useRef, useState } from "react";

import { MAX_VIEW_FOLDERS, type MailFolder } from "@/lib/ia";
import type { ThreadListItem } from "@/lib/mail";
import { MAX_SELECT_OPTIONS, boxState, pickIds, selectedWords, useMaxMarkRead } from "@/lib/max-mailbox";
import { cn } from "@/lib/utils";

export function MaxListBar({
  folder,
  threads,
  selected,
  onSelect,
  onRefresh,
  hideViews = false,
}: {
  folder: MailFolder;
  threads: ThreadListItem[];
  selected: ReadonlySet<string>;
  onSelect: (ids: string[]) => void;
  onRefresh: () => void;
  /** The demo v3 screen carries its own folder chips on a phone. */
  hideViews?: boolean;
}) {
  const [menu, setMenu] = useState<"none" | "select" | "more">("none");
  const [note, setNote] = useState<string | null>(null);
  const [spin, setSpin] = useState(false);
  const root = useRef<HTMLDivElement>(null);
  const mark = useMaxMarkRead();
  const live = threads.filter((t) => selected.has(t.id)).map((t) => t.id);
  const state = boxState(live.length, threads.length);
  const unreadIds = threads.filter((t) => t.unread).map((t) => t.id);

  useEffect(() => {
    if (menu === "none") return;
    const close = (e: MouseEvent | KeyboardEvent) => {
      if (e instanceof KeyboardEvent ? e.key === "Escape" : !root.current?.contains(e.target as Node)) setMenu("none");
    };
    document.addEventListener("mousedown", close);
    document.addEventListener("keydown", close);
    return () => {
      document.removeEventListener("mousedown", close);
      document.removeEventListener("keydown", close);
    };
  }, [menu]);

  const run = (ids: string[], unread: boolean, done: string) => {
    setMenu("none");
    if (ids.length === 0) return;
    setNote(null);
    mark.mutate(
      { ids, unread },
      {
        onSuccess: () => {
          setNote(done);
          onSelect([]);
        },
        onError: (e) => setNote((e as Error).message || "That did not work. Please try again."),
      },
    );
  };

  const item = "ax-press flex min-h-9 w-full items-center px-3 text-left text-[13px] text-foreground hover:bg-secondary disabled:opacity-50";
  const icon = "ax-press flex size-9 items-center justify-center rounded-lg text-muted-foreground hover:bg-secondary hover:text-foreground";

  return (
    <div ref={root} data-max-listbar className="relative flex flex-col gap-1 border-b border-border px-ax-3 py-1.5">
      <div className="flex min-w-0 items-center gap-1">
        <button
          type="button"
          role="checkbox"
          aria-checked={state === "all" ? true : state === "some" ? "mixed" : false}
          aria-label="Select all messages"
          className={icon}
          onClick={() => onSelect(state === "none" ? pickIds(threads, "all") : [])}
        >
          <span
            aria-hidden="true"
            className={cn(
              "flex size-4 items-center justify-center rounded border border-muted-foreground/60",
              state !== "none" && "border-primary bg-primary text-primary-foreground",
            )}
          >
            {state === "all" ? <Check className="size-3" /> : state === "some" ? <Minus className="size-3" /> : null}
          </span>
        </button>
        <button
          type="button"
          aria-haspopup="menu"
          aria-expanded={menu === "select"}
          aria-label="Choose which messages to select"
          className={icon}
          onClick={() => setMenu(menu === "select" ? "none" : "select")}
        >
          <ChevronDown className="size-4" aria-hidden="true" />
        </button>
        <button
          type="button"
          aria-label="Refresh"
          className={icon}
          onClick={() => {
            setSpin(true);
            onRefresh();
            setNote("Up to date.");
            window.setTimeout(() => setSpin(false), 700);
          }}
        >
          <RefreshCw className={cn("size-4", spin && "animate-spin")} aria-hidden="true" />
        </button>
        <button
          type="button"
          aria-haspopup="menu"
          aria-expanded={menu === "more"}
          aria-label="More actions"
          className={icon}
          onClick={() => setMenu(menu === "more" ? "none" : "more")}
        >
          <MoreVertical className="size-4" aria-hidden="true" />
        </button>
        <span className="ml-auto truncate text-[12px] text-muted-foreground" role="status" data-max-count>
          {live.length > 0 ? selectedWords(live.length) : (note ?? "")}
        </span>
      </div>

      {menu === "select" && (
        <div role="menu" className="absolute left-10 top-11 z-30 w-40 overflow-hidden rounded-xl border border-border bg-card py-1 shadow-xl">
          {MAX_SELECT_OPTIONS.map((o) => (
            <button
              key={o.id}
              type="button"
              role="menuitem"
              className={item}
              onClick={() => {
                onSelect(pickIds(threads, o.id));
                setMenu("none");
              }}
            >
              {o.label}
            </button>
          ))}
        </div>
      )}
      {menu === "more" && (
        <div role="menu" className="absolute left-24 top-11 z-30 w-56 overflow-hidden rounded-xl border border-border bg-card py-1 shadow-xl">
          <button type="button" role="menuitem" className={item} disabled={unreadIds.length === 0} onClick={() => run(unreadIds, false, "All marked as read.")}>
            Mark all as read
          </button>
          <button type="button" role="menuitem" className={item} disabled={live.length === 0} onClick={() => run(live, false, "Marked as read.")}>
            Mark as read
          </button>
          <button type="button" role="menuitem" className={item} disabled={live.length === 0} onClick={() => run(live, true, "Marked as unread.")}>
            Mark as unread
          </button>
          {live.length === 0 && <p className="px-3 py-1.5 text-[11px] text-muted-foreground">Select messages to see more actions</p>}
        </div>
      )}

      {/* Phone and tablet: the rail is hidden, so the Max views are offered here. */}
      <nav className={cn("flex gap-1.5 overflow-x-auto lg:hidden", hideViews && "hidden")} aria-label="Business Max views">
        {MAX_VIEW_FOLDERS.map(({ id, label }) => (
          <Link
            key={id}
            to="/app/mail/$folder"
            params={{ folder: id }}
            className={cn(
              "ax-press flex min-h-9 shrink-0 items-center rounded-full border border-border px-3 text-[12px] font-medium",
              id === folder ? "bg-secondary text-foreground" : "text-muted-foreground",
            )}
          >
            {label}
          </Link>
        ))}
      </nav>
    </div>
  );
}
