// LOOK A "Glass" drop-down in the original logo colours (navy + platinum), approved and locked by his word 4 Dec 2026. One code for phone, tablet and laptop.
// A button opens a dark glass list; the chosen row carries a platinum bar and a tick (never colour alone); 44 px rows; arrows, Home, End, Enter, Space, Escape and typing a letter work;
// a click outside closes it. No outside library. The list never turns white because it is not the browser's own list.
import { useEffect, useId, useRef, useState } from "react";
import { findByText, nextIndex, shownLabel, type Opt } from "./glass_select_pure";
import "./glass_select.css";

export function GlassSelect({ value, options, onChange, placeholder = "Choose", invalid = false, describedBy }: { value: string; options: readonly Opt[]; onChange: (word: string) => void; placeholder?: string; invalid?: boolean; describedBy?: string }) {
  const [open, setOpen] = useState(false);
  const [at, setAt] = useState(-1);
  const [up, setUp] = useState(false);
  const root = useRef<HTMLDivElement>(null), list = useRef<HTMLDivElement>(null), btn = useRef<HTMLButtonElement>(null);
  const typed = useRef({ text: "", t: 0 });
  const id = useId();
  const show = () => { setAt(Math.max(0, options.findIndex((o) => o.word === value))); setOpen(true); };
  const hide = (focus: boolean) => { setOpen(false); if (focus) btn.current?.focus(); };
  const pick = (i: number) => { const o = options[i]; if (o) onChange(o.word); hide(true); };
  useEffect(() => {
    if (!open) return;
    const out = (e: PointerEvent) => { if (root.current && !root.current.contains(e.target as Node)) setOpen(false); };
    document.addEventListener("pointerdown", out); return () => document.removeEventListener("pointerdown", out);
  }, [open]);
  // room check: when the list would run off the bottom of the screen and there is more room above, it opens upward; it is never cut off
  useEffect(() => {
    if (!open) { setUp(false); return; }
    const b = btn.current?.getBoundingClientRect(), h = list.current?.offsetHeight ?? 0; if (!b) return;
    const below = window.innerHeight - b.bottom, above = b.top; setUp(below < h + 12 && above > below);
  }, [open, options.length]);
  useEffect(() => { if (open && at >= 0) list.current?.querySelector<HTMLElement>(`[data-i="${at}"]`)?.scrollIntoView({ block: "nearest" }); }, [open, at]);
  const key = (e: React.KeyboardEvent) => {
    if (e.key === "Escape") { if (open) { e.preventDefault(); hide(true); } return; }
    if (e.key === "Tab") { setOpen(false); return; }
    if (e.key === "Enter" || e.key === " ") { e.preventDefault(); if (open) pick(at); else show(); return; }
    if (["ArrowDown", "ArrowUp", "Home", "End", "PageUp", "PageDown"].includes(e.key)) { e.preventDefault(); if (!open) { show(); return; } setAt((a) => nextIndex(e.key, a, options.length)); return; }
    if (e.key.length === 1 && !e.ctrlKey && !e.metaKey && !e.altKey) {
      const now = Date.now(); typed.current = { text: now - typed.current.t < 700 ? typed.current.text + e.key : e.key, t: now };
      if (!open) show(); setAt((a) => findByText(options, typed.current.text, typed.current.text.length > 1 ? a - 1 : a));
    }
  };
  return (
    <div className={"gsel" + (open ? " open" : "") + (up ? " up" : "")} ref={root}>
      <button type="button" ref={btn} className="gsel-btn" role="combobox" aria-haspopup="listbox" aria-expanded={open} aria-controls={id} aria-invalid={invalid || undefined} aria-describedby={describedBy}
        aria-activedescendant={open && at >= 0 ? `${id}-${at}` : undefined} data-empty={options.some((o) => o.word === value) ? undefined : ""} onClick={() => (open ? hide(false) : show())} onKeyDown={key}>
        <span className="gsel-cur">{shownLabel(options, value, placeholder)}</span>
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="m6 9 6 6 6-6" /></svg>
      </button>
      {open && <div className="gsel-list" role="listbox" id={id} ref={list} tabIndex={-1}>
        {options.map((o, i) => <div key={o.word} id={`${id}-${i}`} data-i={i} role="option" aria-selected={o.word === value} className={"gsel-opt" + (i === at ? " at" : "")} onPointerEnter={() => setAt(i)} onPointerDown={(e) => e.preventDefault()} onClick={() => pick(i)}>
          <span>{o.label}</span>
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M5 12.5 10 17l9-10" /></svg>
        </div>)}
      </div>}
    </div>
  );
}
