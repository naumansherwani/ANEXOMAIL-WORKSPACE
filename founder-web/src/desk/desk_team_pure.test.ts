import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import type { StaffPerson } from "./desk_staff_pure";
import { filterCounts, hasHistory, slashWantsSearch, CHAIR_WORD, isFounder, isMe, matchesSearch, meOf, nameOf, presenceOf, PRESENCE_WORDS, profileFacts, readView, roleOf, roleWord, statusOf, TEAM_WORDS, teamHeadline, teamList, writeView } from "./desk_team_pure";
const P = (name: string, o: Partial<StaffPerson> = {}): StaffPerson => ({ name, role: "agent", online: false, scheduled: false, on_shift: false, signed_in_minutes: null, id: null, ...o });
const ME = "11111111-1111-4111-8111-111111111111";
const team = [P("Zed", { online: true }), P("Command Head", { role: "owner", online: true, id: ME, signed_in_minutes: 3 }), P("Amna", { scheduled: true, on_shift: true }), P("Bilal")];
describe("Team page (D5c part 3f PP-25)", () => {
  test("his 9 Dec word: the Hub account reads Command Head, a staff member Executive; no other title", () => {
    expect(roleWord("owner")).toBe("Command Head"); expect(roleWord("agent")).toBe("Executive");
    const all = JSON.stringify(TEAM_WORDS) + readFileSync(new URL("./DeskTeam.tsx", import.meta.url), "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
    for (const w of ["Administrator", "Admin Desk", "admindesk", "Owner"]) expect(all).not.toContain(w);
    expect(all.replace(/Founder\/Chairman/g, "")).not.toContain("Chairman");   // the word Chairman appears only inside Founder/Chairman, never beside the Command Head
    expect(roleOf(team[1])).toBe("Command Head");
  });
  test("his 04:04 word: his own entry (the bridge principal) ALWAYS reads Founder/Chairman, name and role, and never online or offline", () => {
    const f = P("Founder bridge");
    expect(CHAIR_WORD).toBe("Founder/Chairman"); expect(isFounder(f)).toBe(true); expect(nameOf(f)).toBe("Founder/Chairman"); expect(roleOf(f)).toBe("Founder/Chairman"); expect(statusOf(f)).toBe("Works through Executive Command");
    expect(profileFacts(f, { id: null, email: null })[0]).toEqual({ k: "Role", v: "Founder/Chairman" });
    expect(isFounder(P("Founder bridge", { role: "owner" }))).toBe(false); expect(isFounder(P("Amna"))).toBe(false);
    expect(teamList([f, P("Amna")], "all", "chairman", null).map((p) => p.name)).toEqual(["Founder bridge"]); expect(teamList([f], "all", "founder", null).length).toBe(1);
    expect(statusOf(team[0])).toBe("Online");
  });
  test("the staff dashboard data lives in this screen under the one name Anexo Team, and the sidebar and the card open the same one", () => {
    const t = readFileSync(new URL("./DeskTeam.tsx", import.meta.url), "utf8"), c = readFileSync(new URL("./DeskCards.tsx", import.meta.url), "utf8"), m = readFileSync(new URL("./modules/company/team/meta.ts", import.meta.url), "utf8");
    for (const w of ["Online now", "Last 24 hours", "on shift now", "temporary access", "Temporary access right now"]) expect(t).toContain(w);
    for (const f of [t, c, m, readFileSync(new URL("./desk_cards.ts", import.meta.url), "utf8")]) { expect(f).not.toContain("Staff online and shifts"); expect(f).not.toContain("Staff card"); expect(f).not.toContain(">Staff online<"); }
    expect(m).toContain('"label": "Anexo Team"'); expect(c).toContain('card.id === "staff") return <Shell title="Anexo Team"'); expect(c).toContain('sub === "team") return <Shell title="Anexo Team"'); expect(c).not.toContain("<DeskStaff");
  });
  test("you first, then online, then on shift, then the rest", () => { expect(teamList(team, "all", "", ME).map((p) => p.name)).toEqual(["Command Head", "Zed", "Amna", "Bilal"]); });
  test("filters and their counts come from the same rule", () => {
    expect(filterCounts(team)).toEqual({ all: 4, online: 2, shift: 1, offline: 2 });
    expect(teamList(team, "online", "", ME).length).toBe(2); expect(teamList(team, "shift", "", ME).map((p) => p.name)).toEqual(["Amna"]); expect(teamList(team, "offline", "", ME).map((p) => p.name)).toEqual(["Amna", "Bilal"]);
  });
  test("search by name or role word, case and spaces ignored", () => {
    expect(teamList(team, "all", "  COMMAND   head ", ME).map((p) => p.name)).toEqual(["Command Head"]); expect(teamList(team, "all", "exec", ME).length).toBe(3); expect(matchesSearch(team[0], "")).toBe(true); expect(teamList(team, "all", "nobody", ME)).toEqual([]);
  });
  test("presence is a shape and a word", () => { expect(presenceOf(team[0])).toBe("on"); expect(presenceOf(team[2])).toBe("gap"); expect(presenceOf(team[3])).toBe("off"); expect(PRESENCE_WORDS.gap).toBe("On shift, not online"); });
  test("the sign-in address shows only for the person himself; a colleague never gets one", () => {
    const mine = profileFacts(team[1], { id: ME, email: "resolutionhub@anexomail.com" }); expect(mine.find((x) => x.k === "Email")?.v).toBe("resolutionhub@anexomail.com"); expect(mine.find((x) => x.k === "Last sign-in")?.v).toBe("Signed in 3 min ago");
    expect(profileFacts(team[0], { id: ME, email: "resolutionhub@anexomail.com" }).some((x) => x.k === "Email")).toBe(false);
    expect(isMe(P("x"), ME)).toBe(false); expect(isMe(team[1], null)).toBe(false);
  });
  test("headline, own account answer and the remembered view fail safe", () => {
    expect(teamHeadline(team)).toBe("4 people · 2 online"); expect(teamHeadline([])).toBe("No active staff account yet"); expect(teamHeadline([P("a")])).toBe("1 person · 0 online");
    expect(meOf({ id: ME, email: "a@b.c" })).toEqual({ id: ME, email: "a@b.c" }); expect(meOf({ id: "NOT-A-UUID", email: 5 })).toEqual({ id: null, email: null }); expect(meOf(null)).toEqual({ id: null, email: null });
    expect(readView(() => "list")).toBe("list"); expect(readView(() => "evil")).toBe("cards"); expect(readView(() => { throw new Error("blocked"); })).toBe("cards");
    expect(() => writeView(() => { throw new Error("blocked"); }, "list")).not.toThrow();
  });
  test("the screen uses the signed doors only and the Hub colours (no green)", () => {
    const src = readFileSync(new URL("./DeskTeam.tsx", import.meta.url), "utf8");
    expect(src).toContain('deskCall("POST", "/desk/v1/staff/board"'); expect(src).not.toContain("openPhotoDialog"); expect(src).not.toContain("dtm-cam"); expect(TEAM_WORDS.ownPicture).toContain("account button"); expect(src).not.toMatch(/fetch\(|5ec79a|#7fd1a0/i);
  });
  test("his 9 Dec 04:25 word: the title is written like the logo lockup, the A mark with ANEXO and TEAM spread under it", () => {
    const src = readFileSync(new URL("./DeskTeam.tsx", import.meta.url), "utf8");
    expect(src).toContain("BrandMark compact"); expect(src).toContain("ANEXO"); expect(src).toContain('"TEAM".split("")'); expect(src).toContain("ax-platinum-text"); expect(src).toContain('aria-label="Anexo Team"');
  });
  test("demo V2 match: slash key, copy email, last sign-in, the founder card has no second badge", () => {
    const src = readFileSync(new URL("./DeskTeam.tsx", import.meta.url), "utf8");
    expect(src).toContain("slashWantsSearch"); expect(src).toContain("W.copyEmail"); expect(src).toContain("clipboard.writeText"); expect(src).toContain("!isFounder(p) && <span className=\"dtm-role\">"); expect(TEAM_WORDS.onlySelf("Amna")).toBe("You can see this picture, but only Amna can change it.");
    expect(profileFacts(team[1], { id: ME, email: "a@b.c" }).map((x) => x.k)).toContain("Last sign-in");
  });
  test("the slash key jumps to the search only when nobody is typing and no panel is open", () => {
    expect(slashWantsSearch("/", false, false, false, "BODY", false, false)).toBe(true);
    expect(slashWantsSearch("/", false, false, false, "INPUT", false, false)).toBe(false); expect(slashWantsSearch("/", false, false, false, "div", true, false)).toBe(false);
    expect(slashWantsSearch("/", true, false, false, "BODY", false, false)).toBe(false); expect(slashWantsSearch("/", false, false, false, "BODY", false, true)).toBe(false); expect(slashWantsSearch("a", false, false, false, "BODY", false, false)).toBe(false);
  });
  test("the 24 hour line is drawn only with two hours in a row", () => {
    expect(hasHistory([null, null, 0, null, 1, null])).toBe(false); expect(hasHistory([])).toBe(false); expect(hasHistory([null, 1, 2, null])).toBe(true);
  });
});
