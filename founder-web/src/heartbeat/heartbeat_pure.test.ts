import { describe, expect, test } from "bun:test";
import { isStale, overallDot, parseHeartbeat, rowDot, STALE_S } from "./heartbeat_pure";
const good = { why: "ok", every_s: 4, stale_s: 12, services: [{ service: "db", label: "Founder database", critical: true, state: "operational", age_s: 2, latency_ms: 14 }, { service: "mail_in", label: "Inbound mail", critical: true, state: "unknown", age_s: null, latency_ms: null }] };
describe("founder heartbeat pure", () => {
  test("a good answer parses", () => { const h = parseHeartbeat(good); expect(h?.rows.length).toBe(2); expect(h?.rows[1]!.state).toBe("unknown"); });
  test("a wrong shape is null, never a half answer", () => {
    expect(parseHeartbeat(null)).toBeNull(); expect(parseHeartbeat({})).toBeNull(); expect(parseHeartbeat({ ...good, why: "no" })).toBeNull();
    expect(parseHeartbeat({ ...good, services: [{ ...good.services[0], state: "green" }] })).toBeNull();
    expect(parseHeartbeat({ ...good, services: [{ ...good.services[0], service: "DROP;" }] })).toBeNull();
    expect(parseHeartbeat({ ...good, services: [{ ...good.services[0], latency_ms: -1 }] })).toBeNull();
  });
  test("stale after 12 seconds", () => { expect(STALE_S).toBe(12); expect(isStale(null, 0)).toBe(true); expect(isStale(1000, 12000)).toBe(false); expect(isStale(1000, 13500)).toBe(true); });
  test("the dot counts only measured services", () => {
    const h = parseHeartbeat(good)!;
    expect(overallDot(h, false)).toBe("ok");           // the unmeasured mail row is not a warning
    expect(overallDot(h, true)).toBe("warn");          // an old answer is never green
    expect(overallDot(null, false)).toBe("unknown");
    const down = parseHeartbeat({ ...good, services: [{ ...good.services[0], state: "outage" }] })!; expect(overallDot(down, false)).toBe("fail");
    const none = parseHeartbeat({ ...good, services: [good.services[1]] })!; expect(overallDot(none, false)).toBe("unknown");
  });
  test("a stale row is never green", () => { expect(rowDot(parseHeartbeat(good)!.rows[0]!, true)).toBe("unknown"); expect(rowDot(parseHeartbeat(good)!.rows[0]!, false)).toBe("ok"); });
});
