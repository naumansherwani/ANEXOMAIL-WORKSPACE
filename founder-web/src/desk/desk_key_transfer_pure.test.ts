import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { NEW_HOST, DEFAULT_HOST } from "./desk_host_pure";
import { clearStash, isFinishHost, leftSeconds, linkIsDead, maskLink, mmss, parseStatus, readSecret, stash, STASH_KEY, TRANSFER_MS, TRANSFER_WORDS, transferSay, transferTarget, unstash } from "./desk_key_transfer_pure";

const SEC = "ab".repeat(32);
const mem = () => { const m = new Map<string, string>(); return { getItem: (k: string) => m.get(k) ?? null, setItem: (k: string, v: string) => void m.set(k, v), removeItem: (k: string) => void m.delete(k), m }; };

describe("MIG-4 key transfer, pure rules", () => {
  test("a key moves only to the new Hub address, and never from it", () => {
    expect(transferTarget(DEFAULT_HOST)).toBe(DEFAULT_HOST === NEW_HOST ? null : NEW_HOST);
    expect(transferTarget(NEW_HOST)).toBeNull();
    expect(isFinishHost(NEW_HOST)).toBe(true);
  });
  test("the secret is read only from an exact #transfer=<64 hex> fragment", () => {
    expect(readSecret("#transfer=" + SEC)).toBe(SEC);
    for (const bad of ["", null, "#transfer=" + SEC + "0", "#transfer=" + SEC.slice(2), "#transfer=" + SEC.toUpperCase(), "#x=" + SEC, "#transfer=" + SEC + "&a=1", "transfer=" + SEC]) expect(readSecret(bad)).toBeNull();
  });
  test("the drawn link never carries the secret", () => {
    const m = maskLink("https://" + NEW_HOST + "/#transfer=" + SEC);
    expect(m.startsWith("https://" + NEW_HOST + "/#transfer=")).toBe(true);
    expect(m.includes(SEC)).toBe(false); expect(m.includes("ab")).toBe(false);
    expect(maskLink("https://" + NEW_HOST + "/")).toBe("");
  });
  test("the kept secret lives ten minutes, then it is removed", () => {
    const s = mem(); stash(s, SEC, 1000);
    expect(unstash(s, 1000 + TRANSFER_MS - 1)).toBe(SEC);
    expect(unstash(s, 1000 + TRANSFER_MS)).toBeNull(); expect(s.m.has(STASH_KEY)).toBe(false);
    stash(s, SEC, 5000); expect(unstash(s, 4000)).toBeNull();          // a clock that went back is not trusted
    s.setItem(STASH_KEY, "{not json"); expect(unstash(s, 1)).toBeNull();
    s.setItem(STASH_KEY, JSON.stringify({ s: "zz", t: 1 })); expect(unstash(s, 2)).toBeNull();
    stash(s, SEC, 1); clearStash(s); expect(unstash(s, 2)).toBeNull();
  });
  test("countdown", () => {
    expect(leftSeconds("2026-12-06T10:10:00Z", Date.parse("2026-12-06T10:00:00Z"))).toBe(600);
    expect(leftSeconds("2026-12-06T10:00:00Z", Date.parse("2026-12-06T10:00:01Z"))).toBe(0);
    expect(leftSeconds("nonsense", 0)).toBe(0); expect(leftSeconds(null, 0)).toBe(0);
    expect(mmss(600)).toBe("10:00"); expect(mmss(59)).toBe("0:59"); expect(mmss(-4)).toBe("0:00");
  });
  test("every answer word of the Rust doors has plain words, and no screen word names a role or a backend", () => {
    for (const w of ["ok", "no_change", "bad_input", "not_chairman", "vault_closed", "no_fresh_touch", "unknown_host", "same_host", "already_open", "rate_limited", "wrong_host", "no_grant", "expired", "bad_challenge", "duplicate", "too_many", "nothing_open", "refused"]) expect(TRANSFER_WORDS[w]).toBeTruthy();
    expect(transferSay("something_new")).toBe("Refused.");
    for (const v of Object.values(TRANSFER_WORDS)) { expect(/founder|administrator|owner|fadm_|admindesk/i.test(v)).toBe(false); expect(/_/.test(v)).toBe(false); }
    expect(linkIsDead("expired") && linkIsDead("no_grant") && linkIsDead("wrong_host")).toBe(true); expect(linkIsDead("bad_challenge")).toBe(false);
  });
  test("the status answer is taken only in its closed shape", () => {
    expect(parseStatus({ served: "a", open: true, to: NEW_HOST, expires_at: "2026-12-06T10:10:00Z", keys_here: 2, keys_elsewhere: 0 })).toEqual({ served: "a", open: true, to: NEW_HOST, expiresAt: "2026-12-06T10:10:00Z", keysHere: 2, keysElsewhere: 0 });
    expect(parseStatus({ served: "a", open: false })?.keysHere).toBe(0);
    for (const bad of [null, 1, "x", {}, { served: 1, open: true }, { served: "a", open: "yes" }]) expect(parseStatus(bad)).toBeNull();
  });
  test("the screen files never write the old name, never draw the secret and make no raw network call", () => {
    for (const f of ["DeskKeyTransfer.tsx", "desk_key_transfer.ts", "desk_key_transfer_pure.ts"]) {
      const src = readFileSync(new URL("./" + f, import.meta.url), "utf8");
      expect(/admindesk/i.test(src)).toBe(false);
      expect(/\bfetch\(|XMLHttpRequest|WebSocket|localStorage/.test(src)).toBe(false);
      expect(/console\.(log|info|debug)/.test(src)).toBe(false);
    }
    const ui = readFileSync(new URL("./DeskKeyTransfer.tsx", import.meta.url), "utf8");
    expect(ui.includes("maskLink(link.link)")).toBe(true);
    expect(ui.includes('rel="noreferrer" referrerPolicy="no-referrer"')).toBe(true);   // the link page never tells another page where it came from
    expect(/>\s*\{link\.link\}/.test(ui)).toBe(false);
    for (const t of ["Move to the new address.", "Start key transfer", "Transfer started.", "Copy link", "Cancel transfer", "Finish key transfer", "Add my key here", "Your security key now works at this address.", "This link has ended or was already used."]) expect(ui.includes(t)).toBe(true);
  });
  test("the three mounts are in place", () => {
    const rd = (f: string) => readFileSync(new URL("./" + f, import.meta.url), "utf8");
    expect(rd("DeskVault.tsx").includes("<KeyTransferRow keys={prfKeys} />")).toBe(true);
    expect(rd("DeskCards.tsx").includes("<KeyTransferFinish /><DeskLock>")).toBe(true);
    expect(rd("main.tsx").includes("bootTransfer();")).toBe(true);
  });
});
