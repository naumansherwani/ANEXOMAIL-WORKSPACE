// Strict tier isolation (his 17 Dec 2026 00:38 PKT word, F series and T series): every package sees ONLY its own features.
// No button, dot, preview, locked element or "upgrade" line of another package on a working screen. These tests read the
// real screen files, so a lock or an upgrade nudge that comes back fails here (and the gate looks into the same code).
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { PRICE_VERIFIED, isPriceVerified } from "./answer-verify";
import { WORK_RETURN_KEY, checkoutReturnOk, rememberWorkPage, workPathOk, workReturnTarget } from "./return-context";

const root = join(import.meta.dir, "..", "..");
const read = (p: string) => readFileSync(join(root, p), "utf8");
// code only: comment lines and block comments do not count
const code = (p: string) => read(p).replace(/\/\*[\s\S]*?\*\//g, "").split("\n").filter((l) => !l.trim().startsWith("//") && !l.trim().startsWith("*")).join("\n");

describe("T1, T2: the calendar shows a package only its own tools", () => {
  test("no lock button and no lock section is mounted", () => {
    for (const f of ["src/routes/app.calendar.tsx", "src/components/app/calendar/CalendarClassic.tsx", "src/components/app/calendar/EventDetail.tsx"]) {
      expect(code(f)).not.toContain("<ProLockButton");
      expect(code(f)).not.toContain("<ProLockSection");
    }
    expect(code("src/components/app/calendar/EventDetail.tsx")).toContain("{proCal ? <EventFiles eventId={event.id} /> : null}");
    expect(code("src/routes/app.calendar.tsx")).toContain("!proCal ? null : (");
  });
});

describe("T3 to T7: no other package's element on a working screen", () => {
  test("T3 mail: no locked chip", () => {
    expect(code("src/components/app/mail/ThreadHeaderActions.tsx")).not.toContain("<FeatureGate");
  });
  test("T4 dashboard: no analytics ghost and no upgrade line for a package without it", () => {
    const s = code("src/components/app/dashboard/Panels.tsx");
    expect(s).toContain("if (!proAccess) return null;");
    expect(s).not.toContain("<LockedAnalyticsGhost");
  });
  test("T5 work: no promises ghost box", () => {
    expect(code("src/routes/app.work.tsx")).not.toContain("<LockedProWorkPreview");
  });
  test("T6 work parts: no line that names another package", () => {
    for (const [f, words] of [
      ["src/components/app/work/DecisionLedger.tsx", ["part of Business and above", "part of Business Pro and above"]],
      ["src/components/app/work/PromiseRecovery.tsx", ["Promise recovery is part of", "Your plan is"]],
      ["src/components/app/work/FileContextCard.tsx", ["Included from Business upwards", "The connections map is part of"]],
      ["src/components/app/work/ConversationTruth.tsx", ["are part of Business and"]],
    ] as const) for (const w of words) expect(code(f)).not.toContain(w);
    expect(code("src/components/app/work/FileContextCard.tsx")).toContain("const graphAllowed = showCrmGraph(billed, null, kind);");
  });
  test("T7 CRM: the own count stays, no upgrade link, no plans link", () => {
    const s = code("src/routes/app.crm.setup.tsx");
    expect(s).not.toContain("Upgrade for more");
    expect(s).not.toContain("See plans");
    expect(s).not.toContain("is on Pro and above");
  });
});

describe("T8, T9: a typed address and the remaining texts", () => {
  test("T8: one plain line, no plan card, no package link", () => {
    const s = code("src/components/app/PlanSurfaceGate.tsx");
    expect(s).toContain('export const PAGE_NOT_IN_PLAN = "This page is not part of your plan";');
    expect(s).toContain("{t(PAGE_NOT_IN_PLAN)}");
    const ret = s.slice(s.indexOf("if (!denial) return children;"));
    expect(ret).not.toContain("<UpgradePlanCard");
    expect(ret).not.toContain("See what each package includes");
    expect(ret).not.toContain("<Lock ");
    expect(ret).toContain("Back to dashboard");
  });
  test("T9: chat, company emoji and the plan card never name another package or say Upgrade", () => {
    expect(code("src/routes/app.chat.tsx")).not.toContain("ANEXOChat is on Business plans");
    expect(code("src/routes/app.org.emoji.tsx")).not.toContain("part of the Business plans");
    expect(code("src/components/app/AppShell.tsx")).not.toContain('t("Upgrade")');
  });
});

describe("F3: back to the exact working page", () => {
  const mem = () => {
    const m = new Map<string, string>();
    return { getItem: (k: string) => m.get(k) ?? null, setItem: (k: string, v: string) => void m.set(k, v) };
  };
  test("only an internal /app page, never billing, never another website", () => {
    for (const ok of ["/app", "/app/calendar", "/app/mail/inbox"]) expect(workPathOk(ok)).toBe(true);
    for (const bad of ["/app/billing", "/app/billing/x", "/", "/plans", "//evil.com", "/\\evil.com", "https://evil.com", "/app/../x", "app/calendar", 5, null]) expect(workPathOk(bad)).toBe(false);
  });
  test("remember and return", () => {
    const s = mem();
    expect(workReturnTarget("/dashboard", s)).toBe("/dashboard");
    rememberWorkPage("/app/calendar", s);
    rememberWorkPage("/app/billing", s);
    expect(s.getItem(WORK_RETURN_KEY)).toBe("/app/calendar");
    expect(workReturnTarget("/dashboard", s)).toBe("/app/calendar");
    expect(workReturnTarget("/dashboard", null)).toBe("/dashboard");
  });
  test("the checkout return page follows only an internal path (the backslash loophole closed)", () => {
    expect(checkoutReturnOk("/app/calendar")).toBe("/app/calendar");
    for (const bad of ["/\\evil.com", "//evil.com", "https://evil.com", "javascript:alert(1)", ""]) expect(checkoutReturnOk(bad)).toBeNull();
    const s = code("src/routes/checkout.done.tsx");
    expect(s).toContain("const fromQuery = checkoutReturnOk(search.return_to);");
    expect(s).toContain('checkoutReturnOk(window.sessionStorage.getItem("anexo.pending.return_to"))');
    expect(code("src/components/site/PlanCheckoutButton.tsx")).toContain('workReturnTarget("/dashboard")');
    expect(code("src/components/app/AppShell.tsx")).toContain("useEffect(() => rememberWorkPage(pathname), [pathname]);");
  });
});

describe("F6: a price only from the verified answer", () => {
  test("the browser list equals the server's exact list", () => {
    const core = read("server/rust/ansign_core.rs");
    const line = core.split("\n").find((l) => l.startsWith("pub const SIGNED_EXACT_PRICE"))!;
    expect([...line.matchAll(/"\/rpc\/([^"]+)"/g)].map((m) => m[1])).toEqual([...PRICE_VERIFIED]);
    expect(core).toContain("SIGNED_EXACT_PRICE.contains(&path) ||");
    expect(isPriceVerified("billing.subscription")).toBe(true);
    for (const p of ["billing.intent", "billing.change-plan", "billing.subscriptionx", "billing.invoices"]) expect(isPriceVerified(p)).toBe(false);
  });
  test("the key page says it and the rpc road uses it", () => {
    expect(read("server/rust/ansign_glue.rs")).toContain('\\"price\\":1');
    expect(code("src/lib/rpc.ts")).toContain("if (isPriceVerified(procedure) && sessionToken.get() && (await engineSignsPrice())) {");
  });
});

describe("T3b snoozed folder", () => {
  test("Basic gets no Snoozed folder, Pro does", async () => {
    const { mailFoldersFor } = await import("./ia");
    expect(mailFoldersFor(false).some((f) => f.id === "snoozed")).toBe(false);
    expect(mailFoldersFor(true).some((f) => f.id === "snoozed")).toBe(true);
  });
  test("a typed /app/mail/snoozed on Basic gets the plain line", async () => {
    const { surfaceDenial } = await import("./plan-surface");
    const d = surfaceDenial("/app/mail/snoozed", { plan: "basic", kind: "business" } as never);
    expect(d?.title).toBe("This page is not part of your plan");
    expect(surfaceDenial("/app/mail/snoozed", { plan: "pro", kind: "business" } as never)).toBeNull();
    expect(surfaceDenial("/app/mail/inbox", { plan: "basic", kind: "business" } as never)).toBeNull();
  });
  test("rail and palette use the plan list", () => {
    const rail = readFileSync(join(root, "src/components/app/mail/MailRail.tsx"), "utf8");
    const pal = readFileSync(join(root, "src/components/app/CommandPalette.tsx"), "utf8");
    expect(rail).toContain("{mailFoldersFor(proMail).map((f) => {");
    expect(pal).toContain("{mailFoldersFor(showProMailTools(billed, null, kind)).map((f) => (");
    expect(rail).not.toContain("MAIL_FOLDERS.map");
    // T3b-4: phone and tablet chips (his 17 Dec 01:58 word "FIX IT NOW")
    const chips = readFileSync(join(root, "src/routes/app.mail.$folder.tsx"), "utf8");
    expect(chips).toContain("{mailFoldersFor(proMail).map((f) => {");
    expect(chips).not.toContain("MAIL_FOLDERS.map");
    expect(pal).not.toContain("MAIL_FOLDERS.map");
  });
});

describe("his 17 Dec 01:18 word: upgrade line and Billing button", () => {
  const read = (f: string) => readFileSync(join(root, f), "utf8");
  test("one shared button goes to Billing with its icon and the exact words", () => {
    const b = read("src/components/app/PlanBillingButton.tsx");
    expect(b).toContain('export const PLEASE_UPGRADE = "or please upgrade your plan";');
    expect(b).toContain('to="/app/billing"');
    expect(b).toContain("<CreditCard");
    expect(b).not.toMatch(/Business Pro|Premium|Business Max/);
  });
  test("every not-in-plan place shows the line and the button", () => {
    for (const f of [
      "src/components/app/PlanSurfaceGate.tsx",
      "src/routes/app.chat.tsx",
      "src/routes/app.org.emoji.tsx",
      "src/routes/app.crm.setup.tsx",
    ]) {
      const s = read(f);
      expect(s).toContain("PLEASE_UPGRADE");
      expect(s).toContain("<PlanBillingButton />");
    }
  });
});
