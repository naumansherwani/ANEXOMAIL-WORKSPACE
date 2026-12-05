import { expect, test } from "bun:test";
import { ALERT_LINE, blocksOpen, NO_HISTORY, READY_LINE, buttonLabel, historyLine, nextVersion, parseHistory, parseRenewStatus, RENEW_WORDS, renewView, REVIEW, STEPS, stepOf, stepText, TITLE_RESUME, WHY_KEYS, WHY_NEW, WHY_RESUME } from "./desk_vault_renew_pure";

const st = (state: string, extra: Record<string, unknown> = {}) => parseRenewStatus({ state, keys_here: 2, wrapped_here: 0, vault_version: 3, needs_keys: 2, ...extra });
test("status: closed shape, unknown state or bad count = null", () => {
  expect(st("renew")).toEqual({ state: "renew", keysHere: 2, wrappedHere: 0, vaultVersion: 3, needsKeys: 2 });
  expect(st("delete_all")).toBeNull(); expect(st("renew", { keys_here: -1 })).toBeNull(); expect(st("renew", { keys_here: "2" })).toBeNull();
  expect(st("no_vault", { vault_version: null })?.vaultVersion).toBe(0); expect(parseRenewStatus(null)).toBeNull();
});
test("history: closed rows, only 8 characters of a key, max 20", () => {
  const ok = { at: "2026-12-06T10:00:00Z", served: "commandcenteros.anexomail.com", old_end: "a1b2c3d4", new_end: "00ff00ff", old_version: 3, sealed: true };
  const h = parseHistory({ pending: true, rows: [ok, { ...ok, new_end: "a".repeat(64) }, { ...ok, at: "now" }, ...Array(30).fill(ok)] })!;
  expect(h.pending).toBe(true); expect(h.rows.length).toBe(18); expect(h.rows[0].newEnd).toBe("00ff00ff");
  expect(parseHistory({ rows: "x" })).toBeNull(); expect(parseHistory({ rows: [] })!.pending).toBe(false);
});
test("view: only renew and needs_keys take over; half-finished = resume", () => {
  expect(renewView(null, null, false)).toBe("hidden"); expect(renewView(st("openable"), null, false)).toBe("ready");
  expect(renewView(st("no_vault"), null, false)).toBe("hidden"); expect(renewView(st("needs_keys"), null, false)).toBe("needs_keys");
  expect(renewView(st("renew"), { pending: false, rows: [] }, false)).toBe("renew");
  expect(renewView(st("renew"), { pending: true, rows: [] }, false)).toBe("resume"); expect(renewView(st("renew"), null, true)).toBe("resume");
});
test("progress 1 of 3, Try again after a failure, next version", () => {
  expect(stepOf({})).toBe(1); expect(stepOf({ renewed: true })).toBe(2); expect(stepOf({ renewed: true, body: {} })).toBe(3);
  expect(stepText({ renewed: true })).toBe("Step 2 of 3. " + STEPS[1]);
  expect(buttonLabel("renew", true, {})).toBe("Try again"); expect(buttonLabel("renew", false, {})).toBe("Make the new vault"); expect(buttonLabel("renew", false, { renewed: true })).toBe(TITLE_RESUME);
  expect(nextVersion(st("renew")!)).toBe(4);
});
test("history line is plain and marks an unfinished change", () => {
  const r = { at: "2026-12-06T10:05:00Z", served: "x", oldEnd: "a1b2c3d4", newEnd: "00ff00ff", oldVersion: 3, sealed: false };
  expect(historyLine(r)).toBe("2026-12-06 10:05 UTC · key ending a1b2c3d4 replaced by key ending 00ff00ff · not finished");
  expect(historyLine({ ...r, sealed: true }).includes("not finished")).toBe(false);
});
test("words: plain, no jargon, no founder, no Administrator, no old address, nothing exported", () => {
  const all = [REVIEW, WHY_NEW, WHY_RESUME, WHY_KEYS, ALERT_LINE, ...STEPS, ...Object.values(RENEW_WORDS)].join(" ");
  for (const bad of ["founder", "Administrator", "owner", "admindesk", "fingerprint", "PRF", "rotate", "export", "download the key", "Skip"]) expect(all.toLowerCase().includes(bad.toLowerCase())).toBe(false);
  expect(REVIEW.includes("not carried over")).toBe(true); expect(RENEW_WORDS.not_verified.length > 0).toBe(true);
});

test("the card is seen when the vault works here, and only real work hides the Open buttons", () => {
  expect(blocksOpen("ready")).toBe(false); expect(blocksOpen("hidden")).toBe(false);
  expect(blocksOpen("renew")).toBe(true); expect(blocksOpen("resume")).toBe(true); expect(blocksOpen("needs_keys")).toBe(true);
  for (const w of ["founder", "Administrator", "owner", "admindesk"]) { expect(READY_LINE.includes(w)).toBe(false); expect(NO_HISTORY.includes(w)).toBe(false); }
});
