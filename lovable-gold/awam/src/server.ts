import "./lib/error-capture";

import { consumeLastCapturedError } from "./lib/error-capture";
import { renderErrorPage } from "./lib/error-page";
import { CSP_REPORT_PATH, CspCounter, isHtml, readReports, reportingEndpoints, strictPolicy } from "./lib/csp-policy";

// K11.2 strict CSP (his 28 Dec 2026 02:54 word). CSP-2: every HTML answer carries the strict policy as Report-Only (nothing can break);
// CSP-3: the reports are counted by directive and blocked origin only, one log line per kind an hour. Any fault here sends the answer unchanged.
const cspCounter = new CspCounter();

async function cspReport(request: Request): Promise<Response> {
  try {
    const len = Number(request.headers.get("content-length") ?? "0");
    if (len > 16384) return new Response(null, { status: 413 });
    const text = (await request.text()).slice(0, 16385);
    for (const k of readReports(text)) {
      const r = cspCounter.note(k, Date.now());
      if (r.log) console.warn(`[csp] report-only: ${k.directive} ${k.origin} (seen ${r.n})`);
    }
  } catch {
    // a broken report is dropped quietly
  }
  return new Response(null, { status: 204, headers: { "cache-control": "no-store" } });
}

function withCsp(response: Response): Response {
  try {
    if (!isHtml(response.headers.get("content-type"))) return response;
    const headers = new Headers(response.headers);
    headers.set("content-security-policy-report-only", strictPolicy());
    headers.set("reporting-endpoints", reportingEndpoints());
    return new Response(response.body, { status: response.status, statusText: response.statusText, headers });
  } catch {
    return response;
  }
}

type ServerEntry = {
  fetch: (request: Request, env: unknown, ctx: unknown) => Promise<Response> | Response;
};

let serverEntryPromise: Promise<ServerEntry> | undefined;

async function getServerEntry(): Promise<ServerEntry> {
  if (!serverEntryPromise) {
    serverEntryPromise = import("@tanstack/react-start/server-entry").then(
      (m) => (m.default ?? m) as ServerEntry,
    );
  }
  return serverEntryPromise;
}

// h3 swallows in-handler throws into a normal 500 Response with body
// {"unhandled":true,"message":"HTTPError"} — try/catch alone never fires for those.
async function normalizeCatastrophicSsrResponse(response: Response): Promise<Response> {
  if (response.status < 500) return response;
  const contentType = response.headers.get("content-type") ?? "";
  if (!contentType.includes("application/json")) return response;

  const body = await response.clone().text();
  if (!isH3SwallowedErrorBody(body)) return response;

  console.error(consumeLastCapturedError() ?? new Error(`h3 swallowed SSR error: ${body}`));
  return new Response(renderErrorPage(), {
    status: 500,
    headers: { "content-type": "text/html; charset=utf-8" },
  });
}

function isH3SwallowedErrorBody(body: string): boolean {
  try {
    const payload = JSON.parse(body) as { unhandled?: unknown; message?: unknown };
    return payload.unhandled === true && payload.message === "HTTPError";
  } catch {
    return false;
  }
}

export default {
  async fetch(request: Request, env: unknown, ctx: unknown) {
    try {
      if (request.method === "POST" && new URL(request.url).pathname === CSP_REPORT_PATH) {
        return await cspReport(request);
      }
      const handler = await getServerEntry();
      const response = await handler.fetch(request, env, ctx);
      return withCsp(await normalizeCatastrophicSsrResponse(response));
    } catch (error) {
      console.error(error);
      return new Response(renderErrorPage(), {
        status: 500,
        headers: { "content-type": "text/html; charset=utf-8" },
      });
    }
  },
};
