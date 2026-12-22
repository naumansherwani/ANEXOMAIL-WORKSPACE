// Business Max compose, the message box with formatting (his 23 Dec 2026 01:55 word: the founder compose, moulded for the awam).
// Toolbar: bold, italic, underline, bullet list, numbered list, inline code, quote, link (https or mailto only). Paste is
// always plain text, so nothing foreign (fonts, colours, images, scripts) can enter. The DOM is turned into mail HTML by the
// allow-list walk in rich-mail-pure.ts (wall 1); the server cleans it again (wall 2). The plain twin keeps every other
// compose feature working (drafts, the mail lock, the checks, the word count).
import { forwardRef, useCallback, useImperativeHandle, useRef, useState } from "react";
import { Bold, Code, Italic, Link2, List, ListOrdered, Quote, Underline } from "lucide-react";
import { richToHtml, richToText, safeHref, type RichNode } from "@/lib/rich-mail-pure";
import { CHECK_BOX, filterBlocks, slashTrigger, todayWords, type SlashBlock, type SlashKey } from "@/lib/slash-blocks";

export type MaxRichHandle = { insertText: (t: string) => void; focus: () => void; clear: () => void };

type Cmd = { key: string; label: string; icon: typeof Bold; run: () => void };

export const MaxRichBody = forwardRef<MaxRichHandle, { initialText: string; placeholder: string; onChange: (html: string, text: string) => void }>(
  function MaxRichBody({ initialText, placeholder, onChange }, ref) {
    const box = useRef<HTMLDivElement | null>(null);
    const started = useRef(false);
    // the "/" block menu (his 23 Dec 2026 02:18 list): open while the line before the caret ends with "/word"
    const [slash, setSlash] = useState<{ items: SlashBlock[]; pick: number; len: number } | null>(null);

    const emit = useCallback(() => {
      const el = box.current;
      if (!el) return;
      const root = el as unknown as RichNode;
      onChange(richToHtml(root), richToText(root));
    }, [onChange]);

    const setBox = useCallback(
      (el: HTMLDivElement | null) => {
        box.current = el;
        if (el && !started.current) {
          started.current = true;
          // the starting words go in as text nodes (no HTML parsing of any string)
          initialText.split("\n").forEach((line, i) => {
            if (i) el.appendChild(document.createElement("br"));
            if (line) el.appendChild(document.createTextNode(line));
          });
        }
      },
      [initialText],
    );

    const exec = (command: string, value?: string) => {
      box.current?.focus();
      document.execCommand(command, false, value);
      emit();
    };

    /** Text of the current line before the caret (only inside this box). */
    const lineBeforeCaret = (): string => {
      const sel = window.getSelection();
      const el = box.current;
      if (!sel || !sel.rangeCount || !el || !el.contains(sel.anchorNode)) return "";
      const node = sel.anchorNode;
      if (!node || node.nodeType !== 3) return "";
      return (node.textContent ?? "").slice(0, sel.anchorOffset).split("\n").pop() ?? "";
    };

    const checkSlash = () => {
      const t = slashTrigger(lineBeforeCaret());
      if (!t) { setSlash(null); return; }
      const items = filterBlocks(t.query);
      setSlash(items.length ? { items, pick: 0, len: t.length } : null);
    };

    /** Removes the typed "/query" and puts the chosen block in, built from DOM nodes (never an HTML string). */
    const insertBlock = (key: SlashKey, len: number) => {
      const el = box.current;
      const sel = window.getSelection();
      setSlash(null);
      if (!el || !sel || !sel.rangeCount) return;
      el.focus();
      const r = sel.getRangeAt(0);
      if (r.startContainer.nodeType === 3 && r.startOffset >= len) {
        const del = document.createRange();
        del.setStart(r.startContainer, r.startOffset - len);
        del.setEnd(r.startContainer, r.startOffset);
        del.deleteContents();
      }
      const put = (node: Node, caretInto?: Node) => {
        const range = sel.getRangeAt(0);
        range.insertNode(node);
        const after = document.createRange();
        if (caretInto) { after.selectNodeContents(caretInto); after.collapse(false); }
        else { after.setStartAfter(node); after.collapse(true); }
        sel.removeAllRanges();
        sel.addRange(after);
      };
      if (key === "ul") { document.execCommand("insertUnorderedList"); }
      else if (key === "ol") { document.execCommand("insertOrderedList"); }
      else if (key === "quote") { document.execCommand("formatBlock", false, "blockquote"); }
      else if (key === "date") { document.execCommand("insertText", false, todayWords()); }
      else if (key === "h") {
        const h = document.createElement("h3");
        h.textContent = "Heading";
        put(h, h);
      } else if (key === "check") {
        const ul = document.createElement("ul");
        const li = document.createElement("li");
        li.textContent = CHECK_BOX;
        ul.appendChild(li);
        put(ul, li);
      } else if (key === "code") {
        const c = document.createElement("code");
        c.textContent = "code";
        put(c, c);
      } else if (key === "hr") {
        put(document.createElement("hr"));
      } else if (key === "table") {
        const table = document.createElement("table");
        const tb = document.createElement("tbody");
        const head = document.createElement("tr");
        ["Column 1", "Column 2"].forEach((t) => { const th = document.createElement("th"); th.textContent = t; head.appendChild(th); });
        const row = document.createElement("tr");
        let first: HTMLTableCellElement | null = null;
        for (let i = 0; i < 2; i += 1) { const td = document.createElement("td"); td.appendChild(document.createElement("br")); row.appendChild(td); first = first ?? td; }
        tb.append(head, row);
        table.appendChild(tb);
        put(table, first ?? undefined);
      }
      emit();
    };

    useImperativeHandle(ref, () => ({
      insertText: (t: string) => exec("insertText", t),
      focus: () => box.current?.focus(),
      clear: () => {
        if (box.current) box.current.replaceChildren();
        emit();
      },
    }));

    const cmds: Cmd[] = [
      { key: "b", label: "Bold", icon: Bold, run: () => exec("bold") },
      { key: "i", label: "Italic", icon: Italic, run: () => exec("italic") },
      { key: "u", label: "Underline", icon: Underline, run: () => exec("underline") },
      { key: "ul", label: "Bullet list", icon: List, run: () => exec("insertUnorderedList") },
      { key: "ol", label: "Numbered list", icon: ListOrdered, run: () => exec("insertOrderedList") },
      {
        key: "code",
        label: "Code",
        icon: Code,
        run: () => {
          const sel = window.getSelection();
          const text = sel?.toString() ?? "";
          if (!text || !sel?.rangeCount) return;
          const range = sel.getRangeAt(0);
          const code = document.createElement("code");
          code.textContent = text;
          range.deleteContents();
          range.insertNode(code);
          emit();
        },
      },
      { key: "q", label: "Quote", icon: Quote, run: () => exec("formatBlock", "blockquote") },
      {
        key: "a",
        label: "Link",
        icon: Link2,
        run: () => {
          const raw = window.prompt ? window.prompt("Link address (https:// or mailto:)") : null;
          const href = safeHref(raw);
          if (href) exec("createLink", href);
        },
      },
    ];

    return (
      <div data-ax-rich="">
        <div data-ax-richbar="" role="toolbar" aria-label="Formatting">
          {cmds.map((c) => (
            <button key={c.key} type="button" aria-label={c.label} title={c.label} onMouseDown={(e) => e.preventDefault()} onClick={c.run}>
              <c.icon className="size-4" aria-hidden="true" />
            </button>
          ))}
        </div>
        <div
          ref={setBox}
          id="studio-body"
          role="textbox"
          aria-multiline="true"
          aria-label="Message"
          contentEditable
          suppressContentEditableWarning
          data-ax-richbox=""
          data-placeholder={placeholder}
          onInput={() => { emit(); checkSlash(); }}
          onBlur={() => setSlash(null)}
          onPaste={(e) => {
            e.preventDefault();
            const t = e.clipboardData.getData("text/plain");
            if (t) document.execCommand("insertText", false, t);
            emit();
          }}
          onDrop={(e) => {
            if (e.dataTransfer?.types?.includes("text/html")) e.preventDefault();
          }}
          onKeyDown={(e) => {
            if (slash) {
              if (e.key === "ArrowDown" || e.key === "ArrowUp") {
                e.preventDefault();
                const step = e.key === "ArrowDown" ? 1 : -1;
                setSlash({ ...slash, pick: (slash.pick + step + slash.items.length) % slash.items.length });
                return;
              }
              if (e.key === "Enter" || e.key === "Tab") {
                e.preventDefault();
                insertBlock(slash.items[slash.pick].key, slash.len);
                return;
              }
              if (e.key === "Escape") { e.preventDefault(); setSlash(null); return; }
            }
            if (!(e.ctrlKey || e.metaKey)) return;
            const k = e.key.toLowerCase();
            if (k === "b" || k === "i" || k === "u") {
              e.preventDefault();
              exec(k === "b" ? "bold" : k === "i" ? "italic" : "underline");
            }
          }}
        />
        {slash ? (
          <ul data-ax-slash="" role="listbox" aria-label="Insert a block">
            {slash.items.map((b, i) => (
              <li key={b.key} role="option" aria-selected={i === slash.pick}>
                <button type="button" onMouseDown={(e) => { e.preventDefault(); insertBlock(b.key, slash.len); }}>
                  <b>{b.label}</b>
                  <span>{b.hint}</span>
                </button>
              </li>
            ))}
          </ul>
        ) : null}
        <small data-ax-slashhint="">Type / for headings, checklists, tables and more</small>
      </div>
    );
  },
);
