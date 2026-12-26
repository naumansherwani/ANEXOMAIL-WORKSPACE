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
    const text = html.replace(/<style>[^]*?<\/style>/, "").replace(/<[^>]+>/g, " ").replace(/&amp;/g, "&").replace(/&#x27;|&#39;/g, "'").replace(/&quot;/g, '"').replace(/\s+/g, " ");
    for (const s of ["Attachment key copy", "Not ready", "The main key, on your own server", "A locked copy of the key", "Holds only the lock", "Daily check", "Monthly open test", "Lock renewal", "Reads left today", "New machine hold", "Key machine", "Alerts open", "Signals", "Nothing needs you now.", "What we watch", "Alerts, last 30 days", "Look back", "Check it yourself", "Check both fingerprints"]) expect(text).toContain(s);
    // his 26 Dec 2026 03:25 word: no blueprint text or information on the Hub screen (the comparison table and the plan lines are gone; the sealed answer still carries them)
    for (const gone of ["Honest limits", "Compared with Bitcoin", "Bitcoin today", "Coming next", "In this card", "next part", "planned", "B-1 ", "B-19"]) expect(text.includes(gone) ? gone : "").toBe("");
    if (v.state === "verified") expect(K.secondChannel(v.v.checkpoint).head).toMatch(/Record line \d+ on this card, mark [0-9A-F]{4} [0-9A-F]{4} [0-9A-F]{4} [0-9A-F]{4}\./);
    // his 26 Dec 2026 02:30 word: no backend text on the screen (the links to the sources keep their address, which is not shown text)
    for (const w of K.BACKEND_WORDS) expect(text.includes(w) ? w : "").toBe("");   // the ledger mark for the second channel
  });
  // His 26 Dec 2026 05:55 word ("YEH GRAPH FAKE MOCK DATA DIKHTA HAI ... NO FAKE NO MOCK DATA"): a day without an alert draws NO bar; only real alerts of
  // the record get a bar, and the number of bars equals the number of days that really had an alert.
  test("a day without an alert draws no bar, so the chart never looks like made-up data", () => {
    const { v, html } = screen(REAL_NOW); expect(v.state).toBe("verified");
    const chart = (html.match(/<div class="dkc-chart"[^]*?<\/div>/) ?? [""])[0];
    const bars = (chart.match(/<i [^>]*style="height:\d+px"/g) ?? []).length;
    const zero = (chart.match(/<i [^>]*data-zero=""/g) ?? []).length;
    const c = (v as { v: { days: { opened: number }[] } }).v;
    expect(bars).toBe(c.days.filter((d) => d.opened > 0).length);
    expect(zero).toBe(c.days.filter((d) => d.opened === 0).length);
    expect(bars + zero).toBe(c.days.length);
    expect(here("./DeskKeyCopy.tsx")).not.toContain("Math.max(2, Math.round((d.opened / peak)");
  });
  test("the old capped time would have hidden it all, and a fake time still does", () => {
    for (const t of [1000, 999_999_999]) { const h = screen(t).html; expect(h).toContain("<b>Data unavailable.</b>"); expect(h).not.toContain("Signals"); }
  });
});
