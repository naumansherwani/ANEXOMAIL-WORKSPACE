import { describe, expect, it } from "bun:test";

import { summariseInvites } from "./team-report";

describe("O-65 seat refusal in the invite summary", () => {
  it("shows the plain sentence of the engine when the seat rule stopped the rest of the list", () => {
    const words = "1 seat is still held after someone left. Write to resolved@anexomail.com to release it, then invite again.";
    const s = summariseInvites({ invited: ["a@acme.com"], seat_refused: words }, 2);
    expect(s.tone).toBe("done");
    expect(s.detail).toContain(words);
    expect(s.detail).not.toContain("E238");
  });
  it("says nothing extra when no seat refusal came back", () => {
    const s = summariseInvites({ invited: ["a@acme.com"] }, 1);
    expect(s.detail).toBe("They join when they open the link and press Join.");
  });
});
