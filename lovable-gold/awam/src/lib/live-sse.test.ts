import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { parseSse, startSse, validEventId } from "@/lib/live-sse";
import { LIVE_WORDS, liveWords, pickRoad, stateFor, STREAM_AFTER_MS } from "@/lib/live";
import { liveChip } from "@/lib/max-dashboard-pure";

const enc = new TextEncoder();
function body(chunks: string[], hold = false): ReadableStream<Uint8Array> {
  let i = 0;
  return new ReadableStream({
    pull(c) {
      if (i < chunks.length) c.enqueue(enc.encode(chunks[i++]));
      else if (!hold) c.close();
    },
  });
}
const tick = (ms = 20) => new Promise((r) => setTimeout(r, ms));

describe("P5 event stream reader", () => {
  test("parses id, event, data, retry and skips comments; keeps the unfinished rest", () => {
    const { events, rest } = parseSse("retry: 3000\n\n: ping\n\nid: a.1\nevent: event\ndata: {\"x\":1}\n\nid: a.2\nevent: ev");
    expect(events).toEqual([
      { id: undefined, event: "message", data: "", retry: 3000 },
      { id: "a.1", event: "event", data: '{"x":1}', retry: undefined },
    ]);
    expect(rest).toBe("id: a.2\nevent: ev");
    expect(parseSse("event: ready\r\ndata: {}\r\n\r\n").events[0]?.event).toBe("ready");
    expect(parseSse("retry: abc\n\n").events[0]?.retry).toBeUndefined();
  });

  test("event ids have the server's strict shape only", () => {
    expect(validEventId("deadbeef.42")).toBe(true);
    for (const bad of [undefined, "", "DEAD.1", "a.", ".1", "a.b", "1.2.3", "a".repeat(17) + ".1"]) expect(validEventId(bad)).toBe(false);
  });

  test("sends Bearer (never a token in the URL), invalidates by topic, resumes with Last-Event-ID, resync refreshes all", async () => {
    const calls: { url: string; headers: Record<string, string> }[] = [];
    const inval: string[][][] = [];
    const lives: boolean[] = [];
    let n = 0;
    const fakeFetch = (async (url: string, init: RequestInit) => {
      calls.push({ url, headers: init.headers as Record<string, string> });
      n++;
      if (n === 1)
        return new Response(body(["retry: 1000\n\nid: e1.0\nevent: ready\ndata: {\"type\":\"ready\"}\n\n", 'id: e1.4\nevent: event\ndata: {"type":"event","topic":"crm","seq":4}\n\n']), { status: 200 });
      if (n === 2) return new Response(body(["id: e1.4\nevent: ready\ndata: {}\n\nid: e1.4\nevent: resync\ndata: {\"type\":\"resync\"}\n\n"], true), { status: 200 });
      return new Response(null, { status: 503 });
    }) as unknown as typeof fetch;
    const ctl = startSse({
      url: () => "/rpc/live.stream",
      token: () => "tok-123",
      fetch: fakeFetch,
      invalidate: (k) => inval.push(k),
      onLive: (on) => lives.push(on),
      sleep: () => tick(5),
    });
    await tick(120);
    ctl.stop();
    expect(calls[0]?.url).toBe("/rpc/live.stream");
    expect(calls[0]?.url).not.toContain("tok-123");
    expect(calls[0]?.headers.authorization).toBe("Bearer tok-123");
    expect(calls[0]?.headers["last-event-id"]).toBeUndefined();
    expect(calls[1]?.headers["last-event-id"]).toBe("e1.4");
    expect(inval.some((k) => JSON.stringify(k) === JSON.stringify([["crm"], ["contacts"], ["companies"]]))).toBe(true);
    expect(inval.filter((k) => k.length > 5).length).toBeGreaterThanOrEqual(2); // first connect + resync = refresh everything
    expect(lives[0]).toBe(true);
    expect(ctl.lastId()).toBe("e1.4");
  });

  test("a refused sign-in waits a minute and a missing stream waits five, never a tight loop", async () => {
    for (const [status, want] of [[401, 60_000], [404, 300_000]] as const) {
      const waits: number[] = [];
      const ctl = startSse({
        url: () => "/rpc/live.stream",
        token: () => "t",
        fetch: (async () => new Response(null, { status })) as unknown as typeof fetch,
        invalidate: () => {},
        onLive: () => {},
        sleep: (ms) => {
          waits.push(ms);
          return tick(5);
        },
      });
      await tick(30);
      ctl.stop();
      expect(waits[0]).toBe(want);
    }
  });
});

describe("P5 words and roads", () => {
  test("WebTransport first, the HTTP/3 stream second, the slow refresh last; plain words only", () => {
    expect(pickRoad(true, true)).toBe("webtransport");
    expect(pickRoad(false, true)).toBe("stream");
    expect(pickRoad(false, false)).toBe("poll");
    expect(stateFor("stream")).toEqual({ transport: "webtransport", detail: "Live", road: "stream" });
    expect(stateFor("poll")).toEqual({ transport: "poll", detail: "Updating", road: "poll" });
    expect(liveWords("webtransport")).toBe(LIVE_WORDS.live);
    expect(liveChip("webtransport").text).toBe("Live");
    expect(liveChip("poll").text).toBe("Updating");
    expect(STREAM_AFTER_MS).toBe(5000);
  });

  test("no technology word reaches a screen from the live files", () => {
    for (const f of ["./live.ts", "./max-dashboard-pure.ts"]) {
      const src = readFileSync(new URL(f, import.meta.url), "utf8").replace(/\/\*[\s\S]*?\*\//g, "").replace(/^\s*\/\/.*$/gm, "");
      const strings = src.match(/"[^"\n]*"/g) ?? [];
      for (const s of strings) expect(/WebTransport|QUIC|HTTP|poll \(|Rust/i.test(s) && !/^"(webtransport|poll|stream|WebTransport)"$/.test(s) /* "WebTransport" in window = the browser feature check, never shown */ && !s.includes("/rpc/") && !s.includes("VITE_")).toBe(false);
    }
  });

  test("the stream never uses EventSource or a token in the URL", () => {
    const src = readFileSync(new URL("./live-sse.ts", import.meta.url), "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
    expect(src.includes("new EventSource")).toBe(false);
    expect(/[?&]token=/.test(src)).toBe(false);
    expect(src).toContain("authorization: `Bearer ${token}`");
  });
});
