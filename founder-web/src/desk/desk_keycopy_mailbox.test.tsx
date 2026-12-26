import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { renderToStaticMarkup } from "react-dom/server";
import { initSync, key_copy_mailbox } from "./kernel/anexomail_desk_kernel.js";
import * as K from "./desk_keycopy_pure";
import { KeyCopyMailbox } from "./DeskKeyCopy";
// His 26 Dec 2026 06:29 word: "MAILBOX BANYE GA USE MAIN JAYE GI security@anexomail.com ... SECUITY VAULT MAIN BANYE GA ... FOLDER EK BANYE GA USE MAIN IS KA MAILBOX KE NAAM SE ... SIRF IS KI MAILS HOGI".
initSync({ module: readFileSync(new URL("./kernel/anexomail_desk_kernel_bg.wasm", import.meta.url)) });
const NOW = 1_798_230_000;
const body = { schema: "e283.securitybox.v1", mailbox: "security@anexomail.com", folder: "Attachment key copy", count: 2, mails: [
  { id: 2, notice: 9, level: "critical", state: "queued", head_size: 18, head_mark: "8F35 4E11 4592 E9A0", witnessed: 1, queued_at: "2026-12-26T01:40:00Z", sent_at: null, text256: null },
  { id: 1, notice: 4, level: "high", state: "sent", head_size: 17, head_mark: "1A2B 3C4D 5E6F 7A8B", witnessed: 2, queued_at: "2026-12-26T01:00:00Z", sent_at: "2026-12-26T01:01:00Z", text256: "d".repeat(64) }] };
const text = (h: string) => h.replace(/<style>[^]*?<\/style>/, "").replace(/<[^>]+>/g, " ").replace(/\s+/g, " ");
describe("security@anexomail.com folder in the Security Vault", () => {
  test("a verified folder draws only the key copy notices, newest first, in plain words", () => {
    const v = K.parseMailbox({ state: "verified", body, answered_at: NOW }); expect(v.state).toBe("verified");
    const t = text(renderToStaticMarkup(<KeyCopyMailbox seed={v} />));
    for (const s of ["security@anexomail.com", "Attachment key copy (2)", "Notice 9", "Waiting to send", "Notice 4", "Delivered", "Record line 17, mark 1A2B 3C4D 5E6F 7A8B", "Countersigned by 2 of 2 witnesses", "PKT"]) expect(t).toContain(s);
    expect(t.indexOf("Notice 9")).toBeLessThan(t.indexOf("Notice 4"));
    for (const w of K.BACKEND_WORDS) expect(t.includes(w) ? w : "").toBe("");
  });
  test("an empty folder says so, with no made-up notice", () => {
    const t = text(renderToStaticMarkup(<KeyCopyMailbox seed={K.parseMailbox({ state: "verified", body: { ...body, count: 0, mails: [] }, answered_at: NOW })} />));
    expect(t).toContain(K.MAILBOX_EMPTY); expect(t).not.toContain("Notice ");
  });
  test("another mailbox, another folder or a changed notice is never drawn", () => {
    for (const bad of [{ ...body, mailbox: "ceo@anexomail.com" }, { ...body, folder: "Inbox" }, { ...body, mails: [{ ...body.mails[0], state: "read" }] }, { ...body, mails: [{ ...body.mails[0], head_mark: "nope" }] }])
      expect(K.parseMailbox({ state: "verified", body: bad, answered_at: NOW }).state).toBe("unavailable");
    const t = text(renderToStaticMarkup(<KeyCopyMailbox seed={K.parseMailbox({ state: "refused", why: "signature_ed25519" })} />)); expect(t).toContain("Data unavailable."); expect(t).not.toContain("Notice ");
  });
  test("the real kernel refuses an unsigned or half signed folder", () => {
    const doc = JSON.stringify({ v: 1, method: "mailbox", answered_at: NOW, text: JSON.stringify(body), sha256: "0".repeat(64), sha512: "0".repeat(128) });
    expect(JSON.parse(key_copy_mailbox("00".repeat(32), "", NOW, JSON.stringify({ doc, ed: "00", pq: "00" }))).state).toBe("refused");
    expect(JSON.parse(key_copy_mailbox("00".repeat(32), "11", NOW, "not json")).why).toBe("shape");
  });
});
describe("plain words never double a word", () => {
  test("the Supabase project becomes the lock store, once", () => {
    expect(K.plain("Check the Supabase project; the engine retries by itself.")).toBe("Check the lock store; the system retries by itself.");
    expect(K.plain("Supabase Vault not reachable")).toBe("The lock store not reachable");
  });
});
