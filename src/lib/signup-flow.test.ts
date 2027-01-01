import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";
import { MAX_RHYTHMS } from "./billing-rhythm";
import { K3P_VERIFIED, K3_VERIFIED } from "./answer-verify";
import { closedFrom, carryLink, keyFromHash, keyOk, newKey, pounds, startAddress } from "./signup-flow";
const read = (p: string) => readFileSync(new URL(`../../${p}`, import.meta.url), "utf8");

describe("AW-SIGNUP-FLOW (his 31 Dec 2026 06:57 words)", () => {
  it("every plan button of a visitor opens Create your workspace with its own plan and period", () => {
    expect(startAddress("POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY")).toBe("/create-workspace?plan=business_premium&cycle=yearly");
    expect(MAX_RHYTHMS.map((r) => startAddress(r.productKey))).toEqual(["/create-workspace?plan=business_max&cycle=quarterly", "/create-workspace?plan=business_max&cycle=six_monthly"]);
    for (const other of ["POLAR_PRODUCT_MOVEIN_SMALL", "", "POLAR_PRODUCT_PLAN_PRO", "x"]) expect(startAddress(other)).toBeNull();
    expect(read("src/components/site/PlanCheckoutButton.tsx")).toContain('const start = status !== "signed-in" ? startAddress(pk) : null;');
  });
  it("the key is 32 random bytes and travels only behind #", () => {
    const k = newKey();
    expect(keyOk(k) && k !== newKey()).toBe(true);
    for (const bad of ["a".repeat(64), k.toUpperCase() + "X", k.slice(1), null, 5]) expect(keyOk(bad)).toBe(false);
    const u = new URL(carryLink("https://anexomail.com", k));
    expect([u.search, u.pathname, keyFromHash(u.hash)]).toEqual(["", "/create-workspace", k]);
    expect(keyFromHash("#key=1&x=2")).toBeNull();
  });
  it("prices are written as in the price book", () => {
    expect([pounds(36000), pounds(28125000), pounds(1050), pounds(4000)]).toEqual(["£360", "£281,250", "£10.50", "£40"]);
  });
  it("every answer of the flow is signed and checked, and the person is never taken from the call", () => {
    for (const p of ["signup.plans", "signup.open", "signup.state", "signup.checkout"]) expect(K3P_VERIFIED).toContain(p);
    expect(K3_VERIFIED).toContain("signup.join");
    const g = read("server/rust/startx_glue.rs");
    expect(g).toContain('ask("signup_join295", json!({ "p_user": uid, "k256": k }))');
    expect(g.indexOf('ask("signup_checkout295"')).toBeLessThan(g.indexOf("billx_glue::engine_checkout(&intent"));
  });
  it("the joining stands after every sign-in, and the page after the payment waits for a visitor too", () => {
    expect(read("src/routes/__root.tsx")).toContain("<PaidStartJoin />");
    expect(read("src/routes/auth.tsx")).toContain("await joinPaidStart()");
    expect(read("src/routes/checkout.done.tsx")).toContain("startState(visitor)");
  });
  it("no word of the payment company or of the engine on the page", () => {
    const page = read("src/routes/create-workspace.tsx").replace(/\/\*[\s\S]*?\*\/|^\s*\/\/.*$/gm, "");
    expect(page).not.toMatch(/polar|rust|token|supabase/i);
  });
});

it("the Monthly and Yearly button takes the place of the drop-down; the saving is worked out of the price book", async () => {
  const { savedPence } = await import("@/components/site/BillingToggle");
  const basic = [{ cycle: "monthly", pence: 4000 }, { cycle: "yearly", pence: 44000 }];
  expect(savedPence(basic, "yearly")).toBe(4000);
  expect(savedPence(basic, "monthly")).toBe(0);
  expect(savedPence([{ cycle: "monthly", pence: 12500000 }, { cycle: "quarterly", pence: 28125000 }], "quarterly")).toBe(9375000);
  expect(savedPence([{ cycle: "yearly", pence: 1 }], "yearly")).toBe(0);
  const page = readFileSync("src/routes/create-workspace.tsx", "utf8");
  expect(page).toContain("<CycleToggle");
  expect(page).not.toContain("<select");
});

describe("closed countries", () => {
  it("the closed countries of the signed answer can only add to the page's own four, never open one", () => {
    expect(closedFrom(undefined)).toEqual(["AF", "IL", "KP", "SY"]);
    expect(closedFrom([])).toEqual(["AF", "IL", "KP", "SY"]);
    expect(closedFrom(["XX", "af", 7, null, "<b>", "SY"])).toEqual(["AF", "IL", "KP", "SY", "XX"]);
  });
});

describe("AW-ONBOARD, the two questions (his 1 Jan 2027 11:59 and 13:34 words)", () => {
  it("a domain is understood the way people write it, and nothing else passes", async () => {
    const { cleanDomain } = await import("./signup-flow");
    for (const w of ["Acme.com", " https://www.acme.com/about?x=1 ", "me@acme.com", "acme.com.", "http://acme.com:8080"]) expect(cleanDomain(w)).toBe("acme.com");
    expect(cleanDomain("bücher.de")).toBe("xn--bcher-kva.de");
    for (const w of ["", "acme", "1.2.3.4", "a b.com", "-a.com", "a..com", "x.com\r\nBcc: q@y.zz", "a".repeat(400) + ".com", "https://"]) expect(cleanDomain(w)).toBeNull();
  });
  it("a package that is too small is named with the one that fits, never a smaller one", async () => {
    const { fitsBetter, peopleWords } = await import("./signup-flow");
    const s = [{ people: 5, from: 1, last: false, plan: "basic", label: "Basic" }, { people: 20, from: 6, last: false, plan: "pro", label: "Pro" }, { people: 7000, from: 21, last: true, plan: "max", label: "Max" }];
    expect(fitsBetter(s, "basic", 20)?.better.plan).toBe("pro");
    for (const [p, n] of [["pro", 20], ["pro", 5], ["pro", null], ["gone", 20]] as const) expect(fitsBetter(s, p, n)).toBeNull();
    expect(s.map(peopleWords)).toEqual(["1 to 5", "6 to 20", "More than 20"]);
  });
  it("the page is easy: the first answer stands, both questions can stay as they are, no trial is promised, the guidance line is on both pages", () => {
    const page = read("src/routes/create-workspace.tsx") + read("src/components/site/StartQuestions.tsx");
    expect(page).toContain("const [own, setOwn] = useState(false)");
    expect(page).not.toMatch(/trial/i);
    expect(read("src/components/site/AgreeBox.tsx")).toContain("For further guidance, please visit our page");
    for (const p of ["src/routes/create-workspace.tsx", "src/routes/auth.tsx"]) expect(read(p)).toContain("<AgreeBox");
  });
});
