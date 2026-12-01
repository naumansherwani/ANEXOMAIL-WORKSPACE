import { expect, test } from "bun:test";
import { clampLeft, lockSay, mmss, parseStatus, pickKey } from "./desk_vault_lock_pure";
import { navFor, VAULT_KEY } from "./desk_cards";
test("a non-owner (404) sees nothing, an error is not a lock", () => {
  expect(parseStatus(404, {})).toEqual({ kind: "hidden" });
  expect(parseStatus(500, {}).kind).toBe("error");
  expect(parseStatus(200, { owner: false }).kind).toBe("error");
});
test("the owner status: seconds are clamped to 5 minutes and only count while open", () => {
  expect(parseStatus(200, { owner: true, open: true, seconds_left: 99999, keys: 2, needs_keys: 2, pq_key: true })).toEqual({ kind: "ok", open: true, secondsLeft: 300, keys: 2, needsKeys: 2, pqKey: true, dbsc: false, dbscRequired: false, keepOpen: false });
  expect(parseStatus(200, { owner: true, open: true, seconds_left: 99999, keep_open: true, keys: 2, needs_keys: 2, pq_key: true })).toMatchObject({ secondsLeft: 43200, keepOpen: true });   // the keep-open option: capped at 12 hours
  expect(parseStatus(200, { owner: true, open: false, seconds_left: 200, keys: 1 })).toEqual({ kind: "ok", open: false, secondsLeft: 0, keys: 1, needsKeys: 2, pqKey: false, dbsc: false, dbscRequired: false, keepOpen: false });
  expect(clampLeft(-5)).toBe(0); expect(clampLeft("x")).toBe(0); expect(clampLeft(42.9)).toBe(42);
});
test("words are closed and plain, and mmss counts", () => {
  expect(lockSay("bad_pq")).toContain("post-quantum"); expect(lockSay("<script>")).toBe("Refused."); expect(mmss(300)).toBe("5:00"); expect(mmss(61)).toBe("1:01"); expect(mmss(-3)).toBe("0:00");
});
test("the DBSC fields come through and a bare answer means not bound", () => {
  const s = parseStatus(200, { owner: true, open: false, dbsc: true, dbsc_required: true }); expect(s.kind === "ok" && s.dbsc && s.dbscRequired).toBe(true);
  expect(lockSay("needs_dbsc")).toContain("DBSC");
});
test("the key to touch is the first one that can do PRF", () => {
  expect(pickKey([{ prf: false, id: 1 }, { prf: true, id: 2 }, { prf: true, id: 3 }])?.id).toBe(2); expect(pickKey([{ prf: false }])).toBeNull(); expect(pickKey([])).toBeNull();
});
test("the folder is in the rail for the owner only", () => {
  const nav = [{ key: "a" }, { key: VAULT_KEY }];
  expect(navFor(nav, "owner").length).toBe(2); expect(navFor(nav, "agent").map((n) => n.key)).toEqual(["a"]); expect(navFor(nav, undefined).length).toBe(1);
});
