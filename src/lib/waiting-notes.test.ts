import { expect, test } from "bun:test";

import { ApiError, plainServerMessage } from "./api";
import { afterSync, isOffline, type WaitingNote } from "./waiting-notes";

const n = (id: string): WaitingNote => ({ client_id: id, email: "a@b.test", body: "x", written_at: "2026-12-29T00:00:00Z" });

test("a written note leaves, a refused one stays, an unnamed one stays", () => {
  expect(afterSync([n("aaaaaaaa"), n("bbbbbbbb"), n("cccccccc")], { notes: [{ client_id: "aaaaaaaa", ok: true }, { client_id: "bbbbbbbb", ok: false }] }).map((x) => x.client_id)).toEqual(["bbbbbbbb", "cccccccc"]);
  expect(afterSync([n("aaaaaaaa")], {}).length).toBe(1);
});
test("only a lost connection makes a note wait", () => {
  expect(isOffline(new ApiError("x", 0, "network"))).toBe(true);
  expect(isOffline(new ApiError("x", 403, "no_role"))).toBe(false);
});
test("a customer never reads engine-room words", () => {
  for (const m of ["Booking pages are not installed yet (SQL E59).", "x Rust pe nahi hai, legacy REST use karo.", "Calendar v2 SQL (E31) is not installed yet."]) expect(plainServerMessage("any_code", m)).not.toContain("SQL");
  expect(plainServerMessage("x", "legacy REST use karo")).not.toContain("REST");
  expect(plainServerMessage("x", "Please write a name.")).toBe("Please write a name.");
});
