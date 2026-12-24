/**
 * ANEXOMAIL — B4: React side of the shared live connection (see live-core.ts). Mount `useLiveEvents()` ONCE (AppShell); any component
 * may read the state with `useLiveState()` and `liveRefetch()` relaxes polling while the push connection is healthy.
 */
import { useQueryClient } from "@tanstack/react-query";
import { useEffect, useState } from "react";

import { sessionToken } from "@/lib/api";
import { getKernel } from "@/lib/kernel/boot";
import { allKeys, startLive, TOPIC_KEYS, type LiveState, type WTLike } from "@/lib/live-core";
import { startSse } from "@/lib/live-sse";
import { wtBaseUrl } from "@/lib/wt-url";

/** P5: the words a person sees. Plain and quiet, never a technology name (his rule). */
export const LIVE_WORDS = { live: "Live", updating: "Updating" } as const;
/** P5: the HTTP/3 event stream starts when WebTransport has not come up for this long. */
export const STREAM_AFTER_MS = 5000;
const STREAM_PATH = "/rpc/live.stream";

export type LiveRoad = NonNullable<LiveState["road"]>;

export function liveWords(road: LiveRoad): string {
  return road === "poll" ? LIVE_WORDS.updating : LIVE_WORDS.live;
}

/** Which road the screen is on: WebTransport first, the HTTP/3 stream when WebTransport is down, the slow refresh only as the last resort. */
export function pickRoad(wtLive: boolean, streamLive: boolean): LiveRoad {
  return wtLive ? "webtransport" : streamLive ? "stream" : "poll";
}

/** The shared state for a road (transport stays the two-value field the screens already read). */
export function stateFor(road: LiveRoad): LiveState {
  return { transport: road === "poll" ? "poll" : "webtransport", detail: liveWords(road), road };
}

let state: LiveState = stateFor("poll");
const listeners = new Set<(s: LiveState) => void>();
let wtLive = false;
let streamLive = false;
function publishState() {
  const s = stateFor(pickRoad(wtLive, streamLive));
  if (s.road === state.road) return;
  state = s;
  listeners.forEach((l) => l(s));
}
/** Called by the WebTransport side only (kernel live@1 or live-core): it reports WebTransport up or down. */
function setState(s: LiveState) {
  wtLive = s.transport === "webtransport";
  publishState();
}

export function liveConnected(): boolean {
  return state.transport === "webtransport";
}

/** react-query `refetchInterval`: slow safety net while pushes arrive, the normal interval when they cannot. */
export function liveRefetch(pollMs: number, liveMs = 60_000): () => number {
  return () => (liveConnected() ? Math.max(liveMs, pollMs) : pollMs);
}

export function useLiveState(): LiveState {
  const [s, set] = useState(state);
  useEffect(() => {
    listeners.add(set);
    set(state);
    return () => void listeners.delete(set);
  }, []);
  return s;
}

/** Mount once. Safe to mount twice (second mount reuses nothing and is cheap), but AppShell is the one place. */
export function useLiveEvents(): void {
  const qc = useQueryClient();
  useEffect(() => {
    if (typeof window === "undefined") return;
    let ctl: { stop: () => void; resync: () => void; setToken?: (t: string) => void } | null = null;
    let dead = false;
    const invalidate = (keys: string[][]) => keys.forEach((k) => void qc.invalidateQueries({ queryKey: k }));
    // P5: the HTTP/3 event stream runs only while WebTransport is down for STREAM_AFTER_MS, and stops the moment WebTransport is up.
    const apiBase = ((import.meta.env["VITE_API_URL"] as string | undefined) ?? "").replace(/\/$/, "");
    let sse: { stop: () => void } | null = null;
    let downSince = Date.now();
    const supervise = window.setInterval(() => {
      if (dead) return;
      if (wtLive) {
        downSince = Date.now();
        if (sse) {
          sse.stop();
          sse = null;
          streamLive = false;
          publishState();
        }
        return;
      }
      if (!sse && Date.now() - downSince >= STREAM_AFTER_MS && typeof fetch === "function") {
        sse = startSse({
          url: () => `${apiBase}${STREAM_PATH}`,
          token: () => sessionToken.get(),
          fetch: (...a) => fetch(...a),
          invalidate,
          onLive: (on) => {
            streamLive = on;
            publishState();
          },
        });
      }
    }, 1000);
    const tsLive = () =>
      startLive({
        url: wtBaseUrl,
        token: () => sessionToken.get(),
        WT: () => ("WebTransport" in window ? ((window as unknown as { WebTransport: new (u: string) => WTLike }).WebTransport) : null),
        invalidate,
        onState: setState,
      });
    // Pehle WASM kernel (Rust live@1, wahi QUIC connection ke saath); na chale to TypeScript live-core (parity tested).
    void getKernel().then((k) => {
      if (dead) return;
      const base = wtBaseUrl();
      if (!k || !base || !("WebTransport" in window)) {
        ctl = tsLive();
        return;
      }
      const h = k.liveStart(base, sessionToken.get() ?? "", {
        onState: (wt, detail) => setState({ transport: wt ? "webtransport" : "poll", detail }),
        onEvent: (t) => invalidate(TOPIC_KEYS[t]),
        onResync: () => invalidate(allKeys()),
      });
      ctl = { stop: h.stop, resync: () => invalidate(allKeys()), setToken: h.setToken };
    });
    const vis = () => {
      if (document.visibilityState !== "visible") return;
      ctl?.setToken?.(sessionToken.get() ?? "");
      ctl?.resync();
    };
    document.addEventListener("visibilitychange", vis);
    return () => {
      dead = true;
      window.clearInterval(supervise);
      document.removeEventListener("visibilitychange", vis);
      ctl?.stop();
      sse?.stop();
      streamLive = false;
      setState(stateFor("poll"));
    };
  }, [qc]);
}
