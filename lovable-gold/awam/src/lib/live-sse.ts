/**
 * ANEXOMAIL — P5 (his 24 Dec 2026 21:27 word): the fallback of the shared live connection when WebTransport cannot open.
 * GET /rpc/live.stream on the same HTTP/3 road as every call: an open line that sends a change the moment it happens.
 *
 * Read with fetch() + a streaming reader (WHATWG "Server-sent events" format: id / event / data / retry), NOT EventSource:
 * EventSource cannot send the Authorization header, and a session token must never travel in a URL.
 * Resume: the last event id ("<epoch>.<seq>") is sent back as Last-Event-ID, so a broken line continues exactly where it stopped;
 * when the server cannot replay (restart, gap) it sends ONE resync frame and every subscribed screen refreshes. Never a stale screen.
 * No React in here (unit-tested with a fake fetch).
 */
import { allKeys, backoffMs, isAuthError, parseFrame, TOPIC_KEYS } from "@/lib/live-core";

export type SseEvent = { id?: string; event: string; data: string; retry?: number };

/** Splits a buffer into complete SSE events (blank line = end of an event). Comment lines (":") are ignored. Returns the unfinished rest. */
export function parseSse(buf: string): { events: SseEvent[]; rest: string } {
  const norm = buf.replace(/\r\n?/g, "\n");
  const parts = norm.split("\n\n");
  const rest = parts.pop() ?? "";
  const events: SseEvent[] = [];
  for (const block of parts) {
    let id: string | undefined;
    let event = "message";
    let retry: number | undefined;
    const data: string[] = [];
    let any = false;
    for (const line of block.split("\n")) {
      if (!line || line.startsWith(":")) continue;
      const i = line.indexOf(":");
      const field = i < 0 ? line : line.slice(0, i);
      const value = i < 0 ? "" : line.slice(i + 1).replace(/^ /, "");
      if (field === "data") {
        data.push(value);
        any = true;
      } else if (field === "event") {
        event = value || "message";
        any = true;
      } else if (field === "id") {
        if (!value.includes("\0")) id = value;
        any = true;
      } else if (field === "retry") {
        if (/^\d{1,7}$/.test(value)) retry = Number(value);
        any = true;
      }
    }
    if (any) events.push({ id, event, data: data.join("\n"), retry });
  }
  return { events, rest };
}

/** The same strict shape as the server (livesse_core::parse_last_id): lowercase hex epoch, a dot, a decimal seq. */
export function validEventId(id: string | undefined): id is string {
  return !!id && id.length <= 48 && /^[0-9a-f]{1,16}\.\d{1,20}$/.test(id);
}

export type SseDeps = {
  url: () => string;
  token: () => string | null | undefined;
  fetch: typeof fetch;
  invalidate: (keys: string[][]) => void;
  onLive: (live: boolean) => void;
  sleep?: (ms: number) => Promise<void>;
  rand?: () => number;
  /** ms without any byte (the server pings every 25 s) after which the line counts as dead. */
  idleMs?: number;
};

/** Starts the stream. Never throws. stop() ends it for good. */
export function startSse(d: SseDeps): { stop: () => void; lastId: () => string | undefined } {
  let stopped = false;
  let lastId: string | undefined;
  let ctrl: AbortController | null = null;
  const sleep = d.sleep ?? ((ms: number) => new Promise<void>((r) => setTimeout(r, ms)));
  const rand = d.rand ?? Math.random;
  const idleMs = d.idleMs ?? 60_000;

  const run = async () => {
    let attempt = 0;
    let retryMs = 3000;
    while (!stopped) {
      const token = d.token();
      const url = d.url();
      if (!token) {
        d.onLive(false);
        await sleep(15_000);
        continue;
      }
      let wait = 0;
      let live = false;
      ctrl = new AbortController();
      let idle: ReturnType<typeof setTimeout> | null = null;
      const arm = () => {
        if (idle) clearTimeout(idle);
        idle = setTimeout(() => ctrl?.abort(), idleMs);
      };
      try {
        const headers: Record<string, string> = { authorization: `Bearer ${token}`, accept: "text/event-stream" };
        if (validEventId(lastId)) headers["last-event-id"] = lastId;
        arm();
        const res = await d.fetch(url, { method: "GET", headers, cache: "no-store", signal: ctrl.signal });
        if (res.status === 401 || res.status === 403) wait = 60_000; // the sign-in is gone, not the network
        else if (res.status === 404) wait = 300_000; // the stream is not on this server: the normal refresh keeps the screen true
        else if (!res.ok || !res.body) wait = backoffMs(attempt++, rand());
        else {
          const reader = res.body.getReader();
          const dec = new TextDecoder();
          let buf = "";
          while (!stopped) {
            const { value, done } = await reader.read();
            if (done) break;
            arm();
            buf += dec.decode(value, { stream: true });
            const { events, rest } = parseSse(buf);
            buf = rest.length > 262_144 ? "" : rest;
            let fatal = false;
            for (const ev of events) {
              if (ev.retry !== undefined) retryMs = Math.min(Math.max(ev.retry, 1000), 60_000);
              if (validEventId(ev.id)) lastId = ev.id;
              if (ev.event === "ready") {
                if (!live) {
                  live = true;
                  attempt = 0;
                  d.onLive(true);
                }
                if (!headers["last-event-id"]) d.invalidate(allKeys()); // a first connect: anything missed before it
              } else if (ev.event === "event") {
                const f = parseFrame(ev.data);
                if (f.kind === "event") d.invalidate(TOPIC_KEYS[f.topic]);
              } else if (ev.event === "resync") {
                d.invalidate(allKeys());
              } else if (ev.event === "error") {
                const f = parseFrame(ev.data);
                if (f.kind === "error" && isAuthError(f.code)) fatal = true;
              }
            }
            if (fatal) {
              wait = 60_000;
              break;
            }
          }
          try {
            reader.cancel();
          } catch {
            /* already closed */
          }
          if (!wait) wait = Math.max(retryMs, live ? retryMs : backoffMs(attempt++, rand()));
        }
      } catch {
        wait = backoffMs(attempt++, rand());
      } finally {
        if (idle) clearTimeout(idle);
        ctrl = null;
      }
      if (stopped) return;
      d.onLive(false);
      await sleep(wait);
    }
  };
  void run();
  return {
    stop: () => {
      stopped = true;
      try {
        ctrl?.abort();
      } catch {
        /* already done */
      }
    },
    lastId: () => lastId,
  };
}
