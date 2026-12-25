import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { renderToStaticMarkup } from "react-dom/server";
import { initSync, key_copy_view } from "./kernel/anexomail_desk_kernel.js";
import * as K from "./desk_keycopy_pure";
import { DeskKeyCopy } from "./DeskKeyCopy";
// His 26 Dec 2026 02:00 word: every part of demo v2 must be ON THE SCREEN, not only in the code. The live card showed only "Data unavailable"
// because a real Unix time failed a 999,999,999 cap. This test draws the real card from the real sealed answer at a real time of today.
const here = (f: string) => readFileSync(new URL(f, import.meta.url), "utf8");
const V = JSON.parse(here("./desk_keycopy_vector.json"));
initSync({ module: readFileSync(new URL("./kernel/anexomail_desk_kernel_bg.wasm", import.meta.url)) });
const REAL_NOW = 1_798_230_000;
const screen = (answeredAt: number) => { const k = JSON.parse(key_copy_view(V.pub, V.pq_pub, V.now + 5, 0, JSON.stringify(V.answers[0].signed), "")); const v = K.parseCard({ ...k, answered_at: answeredAt }); return { v, html: renderToStaticMarkup(<DeskKeyCopy seed={v} />) }; };
describe("key copy card on the screen at a real time", () => {
  test("a real answer of today draws every part of demo v2", () => {
    const { v, html } = screen(REAL_NOW); expect(v.state).toBe("verified");
    expect(html).not.toContain("<b>Data unavailable.</b>");   // the refusal line; the words may still appear inside the explanation of a caught change
    const text = html.replace(/<[^>]+>/g, " ").replace(/&amp;/g, "&").replace(/&#x27;|&#39;/g, "'").replace(/&quot;/g, '"').replace(/\s+/g, " ");
    for (const s of ["Attachment key copy", "Not ready", "Vault key on the Hetzner server", "Sealed copy (AES-256-GCM)", "Lock key only", "Daily hash check", "Monthly open test", "Lock key renewal", "Reads left today", "New machine hold", "Engine machine", "Alerts open", "Signals", "Alerts, last 30 days", "Look back", "Check it yourself", "Check both fingerprints", "Honest limits", "Compared with Bitcoin key custody", "Bitcoin today", "Anexomail key copy", ...K.LIMITS]) expect(text).toContain(s);
    for (const id of Array.from({ length: 19 }, (_, i) => `B-${i + 1}`)) expect(text).toContain(id);
    expect(text).toMatch(/[0-9A-F]{4} [0-9A-F]{4} [0-9A-F]{4} [0-9A-F]{4}/);   // the ledger mark for the second channel
  });
  test("the old capped time would have hidden it all, and a fake time still does", () => {
    for (const t of [1000, 999_999_999]) { const h = screen(t).html; expect(h).toContain("<b>Data unavailable.</b>"); expect(h).not.toContain("Honest limits"); }
  });
});
