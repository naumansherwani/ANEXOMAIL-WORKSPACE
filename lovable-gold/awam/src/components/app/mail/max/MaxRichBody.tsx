// Business Max compose, the message box with formatting (his 23 Dec 2026 01:55 word: the founder compose, moulded for the awam).
// Toolbar: bold, italic, underline, bullet list, numbered list, inline code, quote, link (https or mailto only). Paste is
// always plain text, so nothing foreign (fonts, colours, images, scripts) can enter. The DOM is turned into mail HTML by the
// allow-list walk in rich-mail-pure.ts (wall 1); the server cleans it again (wall 2). The plain twin keeps every other
// compose feature working (drafts, the mail lock, the checks, the word count).
import { forwardRef, useCallback, useImperativeHandle, useRef } from "react";
import { Bold, Code, Italic, Link2, List, ListOrdered, Quote, Underline } from "lucide-react";
import { richToHtml, richToText, safeHref, type RichNode } from "@/lib/rich-mail-pure";

export type MaxRichHandle = { insertText: (t: string) => void; focus: () => void; clear: () => void };

type Cmd = { key: string; label: string; icon: typeof Bold; run: () => void };

export const MaxRichBody = forwardRef<MaxRichHandle, { initialText: string; placeholder: string; onChange: (html: string, text: string) => void }>(
  function MaxRichBody({ initialText, placeholder, onChange }, ref) {
    const box = useRef<HTMLDivElement | null>(null);
    const started = useRef(false);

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
          onInput={emit}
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
            if (!(e.ctrlKey || e.metaKey)) return;
            const k = e.key.toLowerCase();
            if (k === "b" || k === "i" || k === "u") {
              e.preventDefault();
              exec(k === "b" ? "bold" : k === "i" ? "italic" : "underline");
            }
          }}
        />
      </div>
    );
  },
);
