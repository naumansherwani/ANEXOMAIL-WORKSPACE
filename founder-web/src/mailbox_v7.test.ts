import { expect, test } from "bun:test";
import { readFileSync } from "node:fs";
const R = (f: string) => readFileSync(new URL(f, import.meta.url), "utf8");
const box = R("./MailBox.tsx"), css = R("./mailbox_v7.css");

test("27 Dec: approved demo V7 is in the real founder mailbox (look only)", () => {
  expect(box).toContain('import "./mailbox_v7.css";');
  expect(box).toContain('className={`mbx v7 ${sel ? "has-sel" : ""} ${fold ? "fold" : ""} ${lay === "reader" ? "reader" : ""}`}');
  // the search sits in the top band, not in the list any more
  expect(box).toContain('className={`mbx-tsearch ${qFocus ? "on" : ""}`}');
  expect(box).not.toContain('className="mbx-srow"');
  // fold and Full / Reader, both remembered on this device, both safe when the store is blocked
  expect(box).toContain('"anexo.mbx.fold"'); expect(box).toContain('"anexo.mbx.lay"');
  expect(box).toContain('className="mbx-rfold"'); expect(box).toContain('className="mbx-lay"');
  // the founder's own New mail button stays word for word
  expect(box).toContain('className="mbx-new mbx-glow idle sa-navy"');
});

test("27 Dec: V7 rules never leak outside the founder mailbox and never touch the compose window", () => {
  const rules = css.replace(/\/\*[\s\S]*?\*\//g, "").split("}").map((r) => r.split("{")[0].trim()).filter((s) => s && !s.startsWith("@"));
  for (const sel of rules) for (const part of sel.split(",")) expect(part.trim().startsWith(".mbx.v7")).toBe(true);
  expect(css).not.toMatch(/mbx-compose|\.mc\b/);
  // one glow on click: the founder ring turns off while the V7 border shows (his 09:02 word)
  expect(css).toContain(".mbx.v7 .mbx-tsearch .mbx-sbox.on::before,.mbx.v7 .mbx-tsearch .mbx-sbox.on::after{opacity:0}");
});

test("V6 scroll bar is really drawn in Chrome: the global scrollbar-width and colour are set back to auto for the mailbox areas", () => {
  const css = require("node:fs").readFileSync(new URL("./mailbox_v7.css", import.meta.url), "utf8");
  expect(css).toContain(".mbx.v7 .mbx-rows,.mbx.v7 .mbx-apps,.mbx.v7 .mbx-read{scrollbar-width:auto;scrollbar-color:auto}");
  expect(css).toMatch(/\.mbx-read::-webkit-scrollbar-thumb\{[^}]*background-image:linear-gradient/);
});

test("the mailbox is wide on laptop and computer: the 1080 px page cap is lifted for .mbx.v7 only", () => {
  const css = R("./mailbox_v7.css");
  expect(css).toContain(".mbx.v7{max-width:none;margin-left:0;margin-right:0;padding-bottom:0}");
  expect(css).toContain("calc(100dvh - 172px)");
});

test("his 27 Dec 11:08 word: New mail sits in the search line above the mailbox, search between band and box", () => {
  const box = readFileSync(new URL("./MailBox.tsx", import.meta.url), "utf8");
  const css = readFileSync(new URL("./mailbox_v7.css", import.meta.url), "utf8");
  const nrow = box.indexOf('className="mbx-nrow"'), body = box.indexOf('<div className="mbx-body">'), nav = box.indexOf('<nav className="mbx-apps"');
  expect(nrow).toBeGreaterThan(0); expect(nrow).toBeLessThan(body); expect(nav).toBeGreaterThan(body);
  expect(css).toContain(".mbx.v7 .mbx-tsearch{transform:translateY(59px);z-index:3}");
  expect(css).toContain("@media (max-width:760px){.mbx.v7>.mbx-nrow{display:none}}");
  expect(css).toContain("calc(100dvh - 216px)");
});

test("his 27 Dec 11:44 photo: folded signs stand on one centre line (an empty count takes no room)", () => {
  const css = require("node:fs").readFileSync(new URL("./mailbox_v7.css", import.meta.url), "utf8");
  expect(css).toContain(".mbx.v7.fold .mbx-fc:empty{display:none}");
  expect(css).toContain(".mbx.v7.fold .mbx-ft{margin:0 auto}");
});

test("his 27 Dec 11:57 photo: the folders scroll bar keeps off the mail rows", () => {
  const css = require("fs").readFileSync(__dirname + "/mailbox_v7.css", "utf8");
  expect(css).toContain(".mbx.v7 .mbx-apps::-webkit-scrollbar-thumb{border-width:2px 5px 2px 2px}");
  expect(css).toContain("position:absolute;left:3px;top:13px;bottom:13px;width:3px;border-radius:3px;");
});
