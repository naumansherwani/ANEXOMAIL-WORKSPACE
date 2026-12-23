import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";

// The shell heading must never read an internal record id out loud (found live 23 Dec 2026: "Mail · Inbox · 8671b949 cb02 ...").
const src = readFileSync(new URL("../components/app/AppShell.tsx", import.meta.url), "utf8");
const body = src.slice(src.indexOf("export function pageHeading"), src.indexOf("export function AppShell"));
const pageHeading = new Function(body.replace("export function pageHeading(pathname: string): string", "return function (pathname)").replace(/: string/g, ""))() as (p: string) => string;

describe("page heading", () => {
  it("names an open conversation, never its id", () => {
    expect(pageHeading("/app/mail/inbox/8671b949-cb02-4ca7-ac41-33d0a95122d3")).toBe("Mail · Inbox · Conversation");
  });
  it("keeps the old headings", () => {
    expect(pageHeading("/app")).toBe("Workspace dashboard");
    expect(pageHeading("/app/settings/mailkey")).toBe("Settings · Mail security");
    expect(pageHeading("/app/mail/sent")).toBe("Mail · Sent");
    expect(pageHeading("/app/crm")).toBe("CRM");
  });
});
