import { describe, expect, test } from "bun:test";
import { richToHtml, richToText, safeHref, type RichNode } from "./rich-mail-pure";

const t = (s: string): RichNode => ({ nodeType: 3, nodeName: "#text", textContent: s, childNodes: [] });
const el = (name: string, kids: RichNode[], attrs: Record<string, string> = {}): RichNode => ({
  nodeType: 1, nodeName: name.toUpperCase(), textContent: kids.map((k) => k.textContent ?? "").join(""), childNodes: kids,
  getAttribute: (n) => attrs[n] ?? null,
});

describe("rich mail allow-list (browser wall 1)", () => {
  test("keeps the founder set: bold, italic, underline, code, lists, quote, link, break", () => {
    const root = el("div", [el("div", [el("b", [t("Hi")]), t(" "), el("i", [t("there")]), el("u", [t("!")])]), el("ul", [el("li", [t("one")])]), el("blockquote", [t("q")]), el("a", [t("site")], { href: "https://anexomail.com" }), el("br", []), el("code", [t("x")])]);
    expect(richToHtml(root)).toBe('<p><strong>Hi</strong> <em>there</em><u>!</u></p><ul><li>one</li></ul><blockquote>q</blockquote><a href="https://anexomail.com">site</a><br><code>x</code>');
  });
  test("drops scripts, styles, event handlers, unsafe links and foreign tags, escapes text", () => {
    const root = el("div", [el("script", [t("alert(1)")]), el("span", [t("<b>x</b>")], { onclick: "evil()", style: "color:red" }), el("a", [t("bad")], { href: "javascript:alert(1)" }), el("img", [], { src: "x", onerror: "y" })]);
    const h = richToHtml(root);
    expect(h).toBe("&lt;b&gt;x&lt;/b&gt;bad");
    expect(h).not.toMatch(/script|onclick|onerror|javascript|style=|<img|<span/i);
  });
  test("only https and mailto links", () => {
    expect(safeHref("https://x.com")).toBe("https://x.com");
    expect(safeHref("mailto:a@b.com")).toBe("mailto:a@b.com");
    for (const bad of ["http://x.com", "javascript:x", "data:text/html,x", "https://x.com\" onmouseover=\"y", ""]) expect(safeHref(bad)).toBeNull();
  });
  test("an empty editor gives no html; the plain twin keeps the words", () => {
    expect(richToHtml(el("div", [el("div", [el("br", [])])]))).toBe("");
    expect(richToText(el("div", [el("div", [t("Hello")]), el("ul", [el("li", [t("a")])]), el("a", [t("x")], { href: "https://y.com" })]))).toBe("Hello\n• a\nx (https://y.com)");
  });
});
