import { MessageSquare } from "lucide-react";

import { MaxTile } from "@/components/app/MaxSkin";
import { useChatUnread } from "@/lib/chat";
import { COMING_SOON, isParked } from "@/lib/coming-soon-pure";

/**
 * PHASE 6 — ANEXOMAIL integration.
 * ANEXOChat sidebar item: click = NAYA browser tab (same session, same
 * workspace, same permissions — cookie/token wahi rehta hai).
 * Badge sirf DB ka asli unread count (chat_unread_total) dikhata hai;
 * entitlement na ho to koi number nahi — kuch invent nahi hota.
 */
export function ChatRailLinkLive({ collapsed, active, tile = false }: { collapsed: boolean; active: boolean; tile?: boolean }) {
  const unread = useChatUnread();
  const count = unread.data?.unread ?? 0;
  const href = (import.meta.env["VITE_ANEXOCHAT_URL"] as string | undefined) || "/app/chat";

  return (
    <a
      href={href}
      target="_blank"
      rel="noreferrer"
      title={collapsed ? "ANEXOChat (opens in a new tab)" : undefined}
      aria-label={count > 0 ? `ANEXOChat, ${count} unread` : "ANEXOChat"}
      className={`flex min-h-[42px] items-center gap-3 rounded-xl py-2.5 text-[14px] font-medium transition-colors ${
        collapsed ? "justify-center px-0" : "px-3"
      } ${
        active
          ? "bg-secondary text-foreground"
          : "text-muted-foreground hover:bg-secondary/60 hover:text-foreground"
      }`}
    >
      <span className="relative flex shrink-0 items-center">
        {tile ? (
          <MaxTile label="ANEXOChat">
            <MessageSquare className="size-4" />
          </MaxTile>
        ) : (
          <MessageSquare className="size-4" />
        )}
        {collapsed && count > 0 ? (
          <span className="absolute -right-1.5 -top-1.5 size-2 rounded-full bg-primary" />
        ) : null}
      </span>
      {!collapsed && (
        <>
          <span className="truncate">ANEXOChat</span>
          {count > 0 ? (
            <span className="ml-auto rounded-full bg-primary/15 px-1.5 text-[11px] text-foreground">
              {count}
            </span>
          ) : null}
        </>
      )}
    </a>
  );
}

/**
 * ANEXOChat is parked until after the awam launch (his 21 Dec 2026 22:42 word): the sidebar item stays in its place
 * with a blocked cursor and the words Coming soon; nothing opens and no unread count is asked for.
 * ChatRailLinkLive above is kept intact for the day it comes back.
 */
export function ChatRailLink({ collapsed, active, tile = false }: { collapsed: boolean; active: boolean; tile?: boolean }) {
  if (!isParked("anexochat")) return <ChatRailLinkLive collapsed={collapsed} active={active} tile={tile} />;
  return (
    <span
      role="link"
      aria-disabled="true"
      title={COMING_SOON}
      data-coming-soon
      className={`flex min-h-[42px] cursor-not-allowed select-none items-center gap-3 rounded-xl py-2.5 text-[14px] font-medium text-muted-foreground/60 ${
        collapsed ? "justify-center px-0" : "px-3"
      }`}
    >
      <span className="relative flex shrink-0 items-center opacity-60">
        {tile ? (
          <MaxTile label="ANEXOChat">
            <MessageSquare className="size-4" />
          </MaxTile>
        ) : (
          <MessageSquare className="size-4" />
        )}
      </span>
      {!collapsed && (
        <>
          <span className="truncate">ANEXOChat</span>
          <span className="ml-auto rounded-full border border-border px-1.5 text-[10px] font-semibold">{COMING_SOON}</span>
        </>
      )}
    </span>
  );
}
