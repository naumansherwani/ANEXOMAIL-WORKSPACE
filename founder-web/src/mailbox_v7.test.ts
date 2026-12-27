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
