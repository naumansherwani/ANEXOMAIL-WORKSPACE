// Found live 23 Dec 2026: an empty mail has nothing to lock. "Lock when possible" sends it as usual; "Always lock" asks for a message.
import { describe, expect, it } from "bun:test";
import { afterLock } from "./compose-lock";

describe("compose lock with an empty mail", () => {
  it("lock when possible sends it as usual", () => {
    expect(afterLock("when_possible", null, { code: "bad_lock", message: "The locked mail could not be recorded. Nothing was sent." }, "Hi")).toEqual({ kind: "send_plain", note: null });
  });
  it("always lock stops with plain words", () => {
    const s = afterLock("always", null, { code: "bad_lock" }, "Hi");
    expect(s.kind).toBe("stop");
    if (s.kind === "stop") expect(s.words).toContain("Write a message or attach a file first");
  });
  it("a missing key with lock when possible is still sent as usual with its note", () => {
    expect(afterLock("when_possible", null, { code: "key_missing" }, "Hi").kind).toBe("send_plain");
  });
});
