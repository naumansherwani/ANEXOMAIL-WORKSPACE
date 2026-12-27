import { describe, expect, mock, test } from "bun:test";

// K11.2 CSP-2 and CSP-3: the real src/server.ts wrapper with the TanStack entry replaced by a stand-in
mock.module("@tanstack/react-start/server-entry", () => ({
  default: {
    fetch: (req: Request) =>
      new URL(req.url).pathname === "/api-like"
        ? new Response('{"ok":true}', { headers: { "content-type": "application/json" } })
        : new Response("<!doctype html><p>hi</p>", { status: 200, headers: { "content-type": "text/html; charset=utf-8", "x-keep": "1" } }),
  },
}));

const server = (await import("./server")).default;

describe("K11.2 strict CSP on the page server", () => {
  test("an HTML answer carries the strict policy as report-only and keeps its own headers and body", async () => {
    const r = await server.fetch(new Request("https://anexomail.com/about"), {}, {});
    expect(r.status).toBe(200);
    expect(r.headers.get("content-security-policy-report-only")).toContain("script-src 'self' 'wasm-unsafe-eval'");
    expect(r.headers.get("content-security-policy")).toBeNull();
    expect(r.headers.get("reporting-endpoints")).toBe('csp="/csp-report"');
    expect(r.headers.get("x-keep")).toBe("1");
    expect(await r.text()).toBe("<!doctype html><p>hi</p>");
  });

  test("a JSON answer is untouched", async () => {
    const r = await server.fetch(new Request("https://anexomail.com/api-like"), {}, {});
    expect(r.headers.get("content-security-policy-report-only")).toBeNull();
  });

  test("a report is accepted with 204 and a broken or huge one never fails", async () => {
    const body = JSON.stringify({ "csp-report": { "effective-directive": "script-src-elem", "blocked-uri": "inline" } });
    expect((await server.fetch(new Request("https://anexomail.com/csp-report", { method: "POST", body }), {}, {})).status).toBe(204);
    expect((await server.fetch(new Request("https://anexomail.com/csp-report", { method: "POST", body: "{bad" }), {}, {})).status).toBe(204);
    const big = new Request("https://anexomail.com/csp-report", { method: "POST", body: "x".repeat(20000), headers: { "content-length": "20000" } });
    expect((await server.fetch(big, {}, {})).status).toBe(413);
  });
});
