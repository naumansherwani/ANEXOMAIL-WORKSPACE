import { describe, expect, test } from "bun:test";
import { blockedOrigin, CspCounter, isHtml, readReports, reportingEndpoints, strictPolicy } from "./csp-policy";

describe("K11.2 strict CSP policy", () => {
  test("the policy is strict: no unsafe-inline, no unsafe-eval, objects off, WASM allowed for the kernel", () => {
    const p = strictPolicy();
    expect(p).toContain("script-src 'self' 'wasm-unsafe-eval'");
    expect(p).toContain("object-src 'none'");
    expect(p).toContain("base-uri 'self'");
    expect(p).toContain("frame-ancestors 'self'");
    expect(p).toContain("report-uri /csp-report");
    expect(p).not.toContain("'unsafe-inline'");
    expect(p).not.toMatch(/'unsafe-eval'/);
    expect(reportingEndpoints()).toBe('csp="/csp-report"');
  });

  test("only HTML answers carry it", () => {
    expect(isHtml("text/html; charset=utf-8")).toBe(true);
    expect(isHtml("application/json")).toBe(false);
    expect(isHtml(null)).toBe(false);
  });

  test("a report keeps only the directive and the origin, never a path, a query or a person", () => {
    const old = JSON.stringify({ "csp-report": { "effective-directive": "script-src-elem", "blocked-uri": "https://evil.example/x.js?user=alice@a.com" } });
    expect(readReports(old)).toEqual([{ directive: "script-src-elem", origin: "https://evil.example" }]);
    const api = JSON.stringify([{ type: "csp-violation", body: { effectiveDirective: "script-src-elem", blockedURL: "inline" } }, { type: "deprecation", body: {} }]);
    expect(readReports(api)).toEqual([{ directive: "script-src-elem", origin: "inline" }]);
    expect(blockedOrigin("data:text/html,hi")).toBe("data");
    expect(blockedOrigin("not a url")).toBe("unknown");
    expect(readReports("{bad json")).toEqual([]);
    expect(readReports("x".repeat(20000))).toEqual([]);
    expect(readReports(JSON.stringify({ "csp-report": { "effective-directive": "script src; drop" } }))).toEqual([]);
  });

  test("a kind is logged the first time and then at most once an hour", () => {
    const c = new CspCounter();
    const k = { directive: "script-src-elem", origin: "inline" };
    expect(c.note(k, 0)).toEqual({ log: true, n: 1 });
    expect(c.note(k, 1000)).toEqual({ log: false, n: 2 });
    expect(c.note(k, 3_600_000)).toEqual({ log: true, n: 3 });
  });
});
