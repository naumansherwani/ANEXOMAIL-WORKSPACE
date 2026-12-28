// K11.3.E: the REAL old server file (server/index.ts) mounts are read, and the closing layer is run on a REAL Express server and attacked over TCP.
import { afterAll, beforeAll, describe, expect, test } from "bun:test";
import { readFileSync, readdirSync } from "node:fs";
import net from "node:net";
import express from "express";
import { awamRetired, KEPT, keptOnOldServer } from "./awam-retired";

let server: any, port = 0, ran: string[] = [];
beforeAll(async () => {
  const app = express();
  app.use("/api", awamRetired);
  app.use("/api", (req, res) => { ran.push(req.originalUrl); res.status(200).json({ data: "OLD CODE RAN" }); });
  await new Promise<void>((ok) => { server = app.listen(0, "127.0.0.1", () => { port = server.address().port; ok(); }); });
});
afterAll(() => server?.close());
const raw = (line: string, extra = "") => new Promise<string>((ok, no) => {
  const s = net.connect(port, "127.0.0.1", () => s.write(`${line} HTTP/1.1\r\nHost: x\r\nConnection: close\r\n${extra}\r\n`));
  let b = ""; s.on("data", (d) => (b += d)); s.on("end", () => ok(b)); s.on("error", no);
});

describe("K11.3.E the old server is closed by default", () => {
  test("every address the old route files define is closed, except the kept sides", async () => {
    const paths = new Set<string>();
    for (const f of readdirSync("server/routes").filter((x) => x.endsWith(".ts") && !x.endsWith(".test.ts")))
      for (const m of readFileSync("server/routes/" + f, "utf8").matchAll(/\.(?:get|post|put|patch|delete)\(\s*"(\/[^"]*)"/g)) paths.add(m[1].replace(/:[A-Za-z_]+/g, "x1"));
    const mounts = ["", "/auth", "/workspace", "/dashboard", "/mail", "/mail/predict", "/integrations", "/settings", "/admin", "/security", "/perf", "/public", "/trial", "/account-deletion", "/billing", "/movein", "/storage"];
    let closed = 0;
    for (const m of mounts) for (const p of paths) { const full = m + (p === "/" ? "" : p) || "/"; if (!keptOnOldServer(full)) closed++; else expect(/^\/(health|leo|ai|knowledge|founder|internal|integrations\/leo-actions|public\/(polar|billing\/sync|(trial|movein|glitch)\/sweep))/.test(full.toLowerCase()), full).toBe(true); }
    expect(paths.size).toBeGreaterThan(300);
    expect(closed).toBeGreaterThan(4000);
  });
  test("ways round it, sent as raw bytes: none reaches the old code", async () => {
    ran = [];
    const tries = ["/api/mail/threads", "/API/Mail/Threads", "/api/mail/threads/", "/api//mail/threads", "/api/ai/../mail/threads", "/api/ai/%2e%2e/mail/threads", "/api/ai%2f..%2fmail", "/api/founder/../crm/pipeline", "/api/founder%2f%2e%2e%2fcrm",
      "/api/%61uth/session", "/api/auth/login?x=/api/ai/", "/api/auth/session#/api/ai", "/api/aix", "/api/founders", "/api/healthz", "/api/health/../auth/session", "/api/public/status", "/api/public/trial/sweep/x", "/api/public/polar/../status", "/api/internalx", "/api/ai\\..\\mail", "/api/ai/./x/../../mail", "/api/", "/api"];
    for (const t of tries) for (const m of ["GET", "HEAD", "POST", "PUT", "DELETE", "OPTIONS", "PATCH"]) expect((await raw(`${m} ${t}`)).split("\r\n")[0], `${m} ${t}`).toMatch(/ (410|400|404) /);
    expect((await raw("GET http://evil.test/api/mail/threads")).split("\r\n")[0]).toMatch(/ (410|400|404) /);
    expect((await raw("POST /api/ai/x", "X-HTTP-Method-Override: GET\r\nX-Original-URL: /api/mail/threads\r\nX-Rewrite-URL: /api/mail/threads\r\n"))).toContain("200");
    expect(ran).toEqual(["/api/ai/x"]);
  });
  test("a refusal carries no data and is never kept by a cache", async () => {
    const r = await raw("GET /api/crm/pipeline", "Authorization: Bearer x\r\n");
    expect(r).toContain("410"); expect(r.toLowerCase()).toContain("cache-control: no-store"); expect(r).toContain("moved_to_rust"); expect(r).not.toContain("OLD CODE");
  });
  test("it stands before every customer router and the kept list did not grow", () => {
    const s = readFileSync("server/index.ts", "utf8"), at = s.indexOf('app.use("/api", awamRetired);');
    expect(at).toBeGreaterThan(0);
    for (const r of ['app.use("/api/auth"', 'app.use("/api/mail"', 'app.use("/api", crm)', 'app.use("/api", org)', 'app.use("/api", calendar)', 'app.use("/api/public"', 'app.use("/api/billing"', 'app.use("/api", contactsRouter)']) expect(s.indexOf(r), r).toBeGreaterThan(at);
    expect(KEPT.length).toBe(6);
  });
});
